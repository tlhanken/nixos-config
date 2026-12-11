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

    BASE_URL="https://download.kiwix.org/zim/wikipedia"
    ZIM_DIR="${zimDir}"
    STAGING="$ZIM_DIR/.staging"

    echo "Checking $BASE_URL for latest wikipedia_en_all_maxi ZIM..."
    LATEST=$(
      ${pkgs.curl}/bin/curl -fsSL "$BASE_URL/" \
        | ${pkgs.gnugrep}/bin/grep -oE 'wikipedia_en_all_maxi_[0-9-]+\.zim' \
        | ${pkgs.coreutils}/bin/sort -V \
        | ${pkgs.coreutils}/bin/tail -n 1
    )

    if [ -z "$LATEST" ]; then
      echo "Failed to determine latest wikipedia_en_all_maxi filename from $BASE_URL/" >&2
      exit 1
    fi

    if [ -f "$ZIM_DIR/$LATEST" ]; then
      echo "Already up to date: $ZIM_DIR/$LATEST"
      exit 0
    fi

    echo "Downloading $LATEST into $STAGING..."
    ${pkgs.coreutils}/bin/mkdir -p "$STAGING"

    if ! ${pkgs.aria2}/bin/aria2c \
      --continue=true \
      --max-connection-per-server=4 \
      --split=4 \
      --file-allocation=none \
      --dir="$STAGING" \
      "$BASE_URL/$LATEST.meta4"; then
      echo "Metalink download failed or unavailable; falling back to direct URL..."
      ${pkgs.aria2}/bin/aria2c \
        --continue=true \
        --max-connection-per-server=4 \
        --split=4 \
        --file-allocation=none \
        --dir="$STAGING" \
        --out="$LATEST" \
        "$BASE_URL/$LATEST"
    fi

    if [ ! -f "$STAGING/$LATEST" ]; then
      echo "Expected downloaded file not found: $STAGING/$LATEST" >&2
      exit 1
    fi

    if ${pkgs.curl}/bin/curl -fsSL "$BASE_URL/$LATEST.sha256" -o "$STAGING/$LATEST.sha256"; then
      echo "Verifying SHA-256 checksum..."
      (cd "$STAGING" && ${pkgs.coreutils}/bin/sha256sum -c "$LATEST.sha256")
    else
      echo "Warning: $LATEST.sha256 not available; skipping checksum verification." >&2
    fi

    ${pkgs.coreutils}/bin/mv -f "$STAGING/$LATEST" "$ZIM_DIR/$LATEST"
    ${pkgs.coreutils}/bin/chown kiwix:kiwix "$ZIM_DIR/$LATEST"
    ${pkgs.coreutils}/bin/chmod 0644 "$ZIM_DIR/$LATEST"
    ${pkgs.coreutils}/bin/rm -rf "$STAGING"

    shopt -s nullglob
    for old in "$ZIM_DIR"/wikipedia_en_all_maxi_*.zim; do
      if [ "$(${pkgs.coreutils}/bin/basename "$old")" != "$LATEST" ]; then
        echo "Removing superseded ZIM: $old"
        ${pkgs.coreutils}/bin/rm -f "$old"
      fi
    done

    echo "Restarting kiwix.service to index $LATEST..."
    ${pkgs.systemd}/bin/systemctl restart kiwix.service
    echo "Kiwix updated to $LATEST"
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

  systemd.timers.kiwix-update = {
    description = "Monthly English Wikipedia ZIM update for Kiwix";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "monthly";
      Persistent = true;
      RandomizedDelaySec = "6h";
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];

  environment.systemPackages = [ kiwixUpdate ];
}
