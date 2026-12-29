# Offline OpenStreetMap / PMTiles Vector Tile Server (Martin)
#
# Serves any .pmtiles or .mbtiles archives placed in /mnt/local/bulk/maps
# (non-snapshotted zroot/bulk dataset) on http://<host>:8085.
# Includes `pmtiles` CLI for pulling full or regional extracts from Protomaps, e.g.:
#   pmtiles extract https://build.protomaps.com/20261201.pmtiles /mnt/local/bulk/maps/region.pmtiles --bbox=-125,32,-114,49
{ pkgs, inputs, ... }:
let
  unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  port = 8085;
  mapsDir = "/mnt/local/bulk/maps";

  mapsUpdate = pkgs.writeShellScriptBin "maps-update" ''
    set -euo pipefail

    MAPS_DIR="${mapsDir}"
    STAGING="$MAPS_DIR/.staging"
    REGION="''${1:-us-west}"
    BBOX="''${2:--125,32,-114,49}"
    META_URL="https://build-metadata.protomaps.dev/builds.json"
    BASE_URL="https://build.protomaps.com"
    TARGET="$MAPS_DIR/''${REGION}.pmtiles"

    echo "Checking $META_URL for latest Protomaps build..."
    if ! LATEST=$(${pkgs.curl}/bin/curl -fsSL "$META_URL" | ${pkgs.jq}/bin/jq -r '.[-1].key // empty'); then
      echo "Warning: failed to fetch Protomaps metadata — keeping existing $TARGET." >&2
      exit 0
    fi

    if [ -z "$LATEST" ]; then
      echo "Warning: could not determine latest Protomaps build — keeping existing $TARGET." >&2
      exit 0
    fi

    STAMP="$MAPS_DIR/.''${REGION}.build"
    if [ -f "$TARGET" ] && [ -f "$STAMP" ] && [ "$(${pkgs.coreutils}/bin/cat "$STAMP")" = "$LATEST" ]; then
      echo "Already up to date: $TARGET ($LATEST)"
      exit 0
    fi

    echo "Extracting $REGION (bbox=$BBOX) from $BASE_URL/$LATEST into $STAGING..."
    ${pkgs.coreutils}/bin/mkdir -p "$STAGING"
    TMP_FILE="$STAGING/''${REGION}.pmtiles"
    ${pkgs.coreutils}/bin/rm -f "$TMP_FILE"

    if ! ${unstable.pmtiles}/bin/pmtiles extract "$BASE_URL/$LATEST" "$TMP_FILE" --bbox="$BBOX"; then
      echo "Warning: pmtiles extract failed for $LATEST — keeping existing $TARGET." >&2
      ${pkgs.coreutils}/bin/rm -f "$TMP_FILE"
      exit 0
    fi

    ${pkgs.coreutils}/bin/mv -f "$TMP_FILE" "$TARGET"
    ${pkgs.coreutils}/bin/chown martin:martin "$TARGET"
    ${pkgs.coreutils}/bin/chmod 0644 "$TARGET"
    printf '%s\n' "$LATEST" > "$STAMP"
    ${pkgs.coreutils}/bin/rmdir "$STAGING" 2>/dev/null || true

    echo "Restarting martin.service to serve updated $TARGET ($LATEST)..."
    ${pkgs.systemd}/bin/systemctl restart martin.service
    echo "Maps updated: $TARGET -> $LATEST"
  '';
in
{
  users.users.martin = {
    isSystemUser = true;
    group = "martin";
    description = "Martin offline tile server user";
  };
  users.groups.martin = { };

  systemd.tmpfiles.rules = [
    "d /mnt/local/bulk      0755 root   root   -"
    "d /mnt/local/bulk/maps 0775 martin martin -"
  ];

  systemd.services.martin = {
    description = "Martin Offline OpenStreetMap / PMTiles Server";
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
      User = "martin";
      Group = "martin";
      ExecStart = "${unstable.martin}/bin/martin --listen-addresses 0.0.0.0:${toString port} ${mapsDir}";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  systemd.services.maps-update = {
    description = "Update regional Protomaps PMTiles extract for Martin";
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
      ExecStart = "${mapsUpdate}/bin/maps-update";
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];

  environment.systemPackages = [
    unstable.pmtiles
    mapsUpdate
  ];
}
