{ pkgs, inputs, ... }:
let
  kiwixTools = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.kiwix-tools;
  port = 8084;
  zimDir = "/mnt/local/bulk/kiwix";
  libraryXml = "${zimDir}/library.xml";

  kiwixRebuildLibrary = pkgs.writeShellScript "kiwix-rebuild-library" ''
    set -euo pipefail
    shopt -s nullglob
    zims=("${zimDir}"/*.zim)
    tmp="${libraryXml}.tmp"
    rm -f "$tmp"

    if [ ''${#zims[@]} -eq 0 ]; then
      printf '<library version="20110515"></library>\n' > "$tmp"
    else
      ${kiwixTools}/bin/kiwix-manage "$tmp" add "''${zims[@]}"
    fi

    mv -f "$tmp" "${libraryXml}"
  '';

  kiwixUpdate = pkgs.writeShellScriptBin "kiwix-update" ''
    set -euo pipefail

    ZIM_DIR="${zimDir}"
    STAGING="$ZIM_DIR/.staging"
    UPDATED=0

    # Format: "<base_url>|<filename_prefix>"
    # Each archive is updated independently and fail-soft: if an upstream source
    # is unreachable or removed, the existing local .zim is ALWAYS preserved.
    ARCHIVES=(
      "https://download.kiwix.org/zim/wikipedia|wikipedia_en_all_maxi"
      "https://download.kiwix.org/zim/wikipedia|wikipedia_en_medicine_maxi"
      "https://download.kiwix.org/zim/ifixit|ifixit_en_all"
      "https://download.kiwix.org/zim/gutenberg|gutenberg_en_all"
    )

    update_archive() {
      local base_url="$1"
      local prefix="$2"
      local listing latest

      echo "Checking $base_url for latest $prefix ZIM..."
      if ! listing=$(${pkgs.curl}/bin/curl -fsSL "$base_url/"); then
        echo "Warning: failed to fetch index $base_url/ — keeping existing $prefix ZIM(s)." >&2
        return 0
      fi

      latest=$(
        printf '%s\n' "$listing" \
          | ${pkgs.gnugrep}/bin/grep -oE "''${prefix}_[0-9-]+\.zim" \
          | ${pkgs.coreutils}/bin/sort -V \
          | ${pkgs.coreutils}/bin/tail -n 1 || true
      )

      if [ -z "$latest" ]; then
        echo "Warning: no matching $prefix ZIM found at $base_url/ — keeping existing file(s)." >&2
        return 0
      fi

      if [ -f "$ZIM_DIR/$latest" ]; then
        echo "Already up to date: $ZIM_DIR/$latest"
        return 0
      fi

      echo "Downloading $latest into $STAGING..."
      ${pkgs.coreutils}/bin/mkdir -p "$STAGING"

      if ! ${pkgs.aria2}/bin/aria2c \
        --continue=true \
        --max-connection-per-server=4 \
        --split=4 \
        --file-allocation=none \
        --dir="$STAGING" \
        "$base_url/$latest.meta4"; then
        echo "Metalink download failed or unavailable; falling back to direct URL..."
        if ! ${pkgs.aria2}/bin/aria2c \
          --continue=true \
          --max-connection-per-server=4 \
          --split=4 \
          --file-allocation=none \
          --dir="$STAGING" \
          --out="$latest" \
          "$base_url/$latest"; then
          echo "Warning: failed to download $latest — keeping existing $prefix ZIM(s)." >&2
          return 0
        fi
      fi

      if [ ! -f "$STAGING/$latest" ]; then
        echo "Warning: expected downloaded file not found: $STAGING/$latest — keeping existing file(s)." >&2
        return 0
      fi

      if ${pkgs.curl}/bin/curl -fsSL "$base_url/$latest.sha256" -o "$STAGING/$latest.sha256"; then
        echo "Verifying SHA-256 checksum for $latest..."
        if ! (cd "$STAGING" && ${pkgs.coreutils}/bin/sha256sum -c "$latest.sha256"); then
          echo "Warning: checksum failed for $latest — keeping existing $prefix ZIM(s)." >&2
          ${pkgs.coreutils}/bin/rm -f "$STAGING/$latest" "$STAGING/$latest.sha256"
          return 0
        fi
        ${pkgs.coreutils}/bin/rm -f "$STAGING/$latest.sha256"
      else
        echo "Warning: $latest.sha256 not available; skipping checksum verification." >&2
      fi

      ${pkgs.coreutils}/bin/mv -f "$STAGING/$latest" "$ZIM_DIR/$latest"
      ${pkgs.coreutils}/bin/chown kiwix:kiwix "$ZIM_DIR/$latest"
      ${pkgs.coreutils}/bin/chmod 0644 "$ZIM_DIR/$latest"

      shopt -s nullglob
      for old in "$ZIM_DIR"/''${prefix}_*.zim; do
        if [ "$(${pkgs.coreutils}/bin/basename "$old")" != "$latest" ]; then
          echo "Removing superseded ZIM: $old"
          ${pkgs.coreutils}/bin/rm -f "$old"
        fi
      done

      UPDATED=1
      echo "Updated $prefix -> $latest"
    }

    for entry in "''${ARCHIVES[@]}"; do
      IFS='|' read -r url prefix <<< "$entry"
      update_archive "$url" "$prefix"
    done

    ${pkgs.coreutils}/bin/rmdir "$STAGING" 2>/dev/null || true

    if [ "$UPDATED" -eq 1 ]; then
      echo "Restarting kiwix.service to index updated ZIM archive(s)..."
      ${pkgs.systemd}/bin/systemctl restart kiwix.service
      echo "Kiwix update complete."
    else
      echo "All Kiwix archives already up to date (or kept existing on upstream error)."
    fi
  '';
in
{
  # Kiwix offline Wikipedia & ZIM knowledge server
  # Web UI available at http://<host>:8084
  users.users.kiwix = {
    isSystemUser = true;
    group = "kiwix";
    description = "Kiwix ZIM server user";
  };
  users.groups.kiwix = { };

  systemd.tmpfiles.rules = [
    "d /mnt/local/bulk       0755 root  root  -"
    "d /mnt/local/bulk/kiwix 0775 kiwix kiwix -"
  ];

  systemd.services.kiwix = {
    description = "Kiwix Offline Wikipedia Server";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "mnt-local-bulk.mount"
      "zfs-mount.service"
    ];
    wants = [
      "network-online.target"
      "mnt-local-bulk.mount"
    ];
    serviceConfig = {
      User = "kiwix";
      Group = "kiwix";
      ExecStartPre = kiwixRebuildLibrary;
      ExecStart = "${kiwixTools}/bin/kiwix-serve --port ${toString port} --address=all --nodatealiases --library ${libraryXml}";
      Restart = "on-failure";
    };
  };

  systemd.services.kiwix-update = {
    description = "Download latest English Wikipedia ZIM for Kiwix";
    after = [
      "network-online.target"
      "mnt-local-bulk.mount"
      "zfs-mount.service"
    ];
    wants = [
      "network-online.target"
      "mnt-local-bulk.mount"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${kiwixUpdate}/bin/kiwix-update";
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];

  environment.systemPackages = [ kiwixUpdate ];
}
