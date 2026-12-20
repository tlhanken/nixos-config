{ pkgs, inputs, ... }:
let
  # Track nixpkgs-unstable so Immich stays current with mobile clients.
  # Check Immich release notes before deploying after `just update` in case
  # unstable crosses a major version boundary (e.g. v3 -> v4).
  immichPkg = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.immich;
in
{
  # Web UI available at http://<host>:2283
  services.immich = {
    enable = true;
    package = immichPkg;
    host = "0.0.0.0";
    mediaLocation = "/mnt/local/appdata/immich";
    openFirewall = true;
    # Legacy pgvecto.rs (`vectors`) was dropped from the DB; Immich 3+ uses VectorChord only.
    # Remove this line when moving the base nixpkgs channel to 26.05/unstable (option removed there).
    database.enableVectors = false;
  };

  # Ensure the appdata, photos/tlhanken, and library directories exist with correct ownership
  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata                 0755 root    root    -"
    "d /mnt/local/appdata/immich          0755 immich  immich  -"
    "d /mnt/local/appdata/immich/library  0775 immich  users   -"
    "d /mnt/local/photos                  0775 root    users   -"
    "d /mnt/local/photos/tlhanken         0775 immich  users   -"
  ];

  users.users.immich = {
    extraGroups = [ "users" ];
  };
}
