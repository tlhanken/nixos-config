{ pkgs, ... }:
let
  port = 8083;
  dataDir = "/mnt/local/appdata/calibre-web";
  libraryDir = "/mnt/local/media/Books/Calibre";
  inboxDir = "/mnt/local/media/Books/Inbox";

  calibreIngest = pkgs.writeShellScriptBin "calibre-ingest" ''
    set -euo pipefail

    LIBRARY="${libraryDir}"
    DEFAULT_INBOX="${inboxDir}"
    KEEP=0
    SOURCE_DIR=""

    for arg in "$@"; do
      case "$arg" in
        --keep)
          KEEP=1
          ;;
        -h|--help)
          echo "Usage: calibre-ingest [--keep] [SOURCE_DIR]"
          echo "Imports e-books into $LIBRARY (defaults to $DEFAULT_INBOX)."
          echo "Files imported from $DEFAULT_INBOX are moved to $DEFAULT_INBOX/.imported unless --keep is passed."
          exit 0
          ;;
        *)
          SOURCE_DIR="$arg"
          ;;
      esac
    done

    if [ -z "$SOURCE_DIR" ]; then
      SOURCE_DIR="$DEFAULT_INBOX"
    elif [ "$SOURCE_DIR" != "$DEFAULT_INBOX" ]; then
      # Preserve originals when importing from an external directory (e.g. initial Books migration)
      KEEP=1
    fi

    if [ ! -d "$SOURCE_DIR" ]; then
      echo "Source directory does not exist: $SOURCE_DIR" >&2
      exit 1
    fi

    mapfile -d "" FILES < <(
      ${pkgs.findutils}/bin/find "$SOURCE_DIR" -maxdepth 2 \
        -not -path "$DEFAULT_INBOX/.imported/*" \
        -type f \( \
          -iname '*.epub' -o -iname '*.pdf' -o -iname '*.mobi' -o -iname '*.azw3' \
          -o -iname '*.cbz' -o -iname '*.cbr' -o -iname '*.fb2' -o -iname '*.djvu' \
          -o -iname '*.txt' -o -iname '*.rtf' -o -iname '*.docx' -o -iname '*.lit' \
          -o -iname '*.kfx' \
        \) -print0 | ${pkgs.coreutils}/bin/sort -z
    )

    if [ ''${#FILES[@]} -eq 0 ]; then
      echo "No supported book files found in $SOURCE_DIR"
      exit 0
    fi

    echo "Found ''${#FILES[@]} book(s) in $SOURCE_DIR"

    WAS_ACTIVE=0
    if ${pkgs.systemd}/bin/systemctl is-active --quiet calibre-web.service; then
      WAS_ACTIVE=1
      echo "Stopping calibre-web.service briefly so metadata.db can be updated safely..."
      ${pkgs.systemd}/bin/systemctl stop calibre-web.service
    fi

    cleanup() {
      if [ "$WAS_ACTIVE" -eq 1 ]; then
        echo "Restarting calibre-web.service..."
        ${pkgs.systemd}/bin/systemctl start calibre-web.service
      fi
    }
    trap cleanup EXIT

    if [ ! -f "$LIBRARY/metadata.db" ]; then
      ${pkgs.util-linux}/bin/runuser -u calibre-web -g users -- \
        env HOME=/tmp ${pkgs.calibre}/bin/calibredb list --with-library "$LIBRARY" >/dev/null
    fi

    IMPORTED_DIR="$DEFAULT_INBOX/.imported"
    if [ "$KEEP" -eq 0 ]; then
      ${pkgs.coreutils}/bin/mkdir -p "$IMPORTED_DIR"
    fi

    for file in "''${FILES[@]}"; do
      echo "Importing: $file"
      ${pkgs.util-linux}/bin/runuser -u calibre-web -g users -- \
        env HOME=/tmp ${pkgs.calibre}/bin/calibredb add --with-library "$LIBRARY" "$file"
      if [ "$KEEP" -eq 0 ]; then
        ${pkgs.coreutils}/bin/mv -n "$file" "$IMPORTED_DIR/"
      fi
    done

    echo "Ingest complete."
  '';
in
{
  # Calibre-Web e-book library server (runs locally on galar alongside /mnt/local/media/Books)
  # Web UI available at http://<host>:8083
  services.calibre-web = {
    enable = true;
    listen = {
      ip = "0.0.0.0";
      inherit port;
    };
    openFirewall = true;
    inherit dataDir;

    options = {
      calibreLibrary = libraryDir;
      enableBookUploading = true;
      enableBookConversion = true;
      enableKepubify = true;
    };
  };

  users.users.calibre-web.extraGroups = [ "users" ];

  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata             0755 root        root        -"
    "d /mnt/local/appdata/calibre-web 0750 calibre-web calibre-web -"
    "d /mnt/local/media/Books         0775 root        users       -"
    "d /mnt/local/media/Books/Calibre 0775 calibre-web users       -"
    "d /mnt/local/media/Books/Inbox   0775 root        users       -"
  ];

  # Upstream calibre-web ExecStartPre fails if metadata.db does not exist yet.
  systemd.services.calibre-library-init = {
    description = "Initialize Calibre metadata.db if missing";
    wantedBy = [ "multi-user.target" ];
    after = [
      "mnt-media.mount"
      "mnt-local.mount"
      "zfs-mount.service"
    ];
    before = [ "calibre-web.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "calibre-web";
      Group = "users";
    };
    script = ''
      if [ ! -f "${libraryDir}/metadata.db" ]; then
        HOME=/tmp ${pkgs.calibre}/bin/calibredb list --with-library "${libraryDir}" >/dev/null
      fi
    '';
  };

  systemd.services.calibre-web = {
    after = [
      "calibre-library-init.service"
      "mnt-media.mount"
      "mnt-local.mount"
      "zfs-mount.service"
    ];
    requires = [ "calibre-library-init.service" ];
    wants = [
      "mnt-media.mount"
      "mnt-local.mount"
    ];
  };

  environment.systemPackages = [ calibreIngest ];
}
