# Kolibri Offline Education Platform (Learning Equality)
#
# Web UI available at http://<host>:8087 (bound to loopback + Tailscale IP only).
# Metadata & DB live on snapshotted /mnt/local/appdata/kolibri; large downloadable
# course/video channels live on non-snapshotted /mnt/local/bulk/kolibri/content.
{ ... }:
let
  net = import ../../lib/network.nix;
  port = 8087;
  tailscaleIp = net.hosts.well-of-mimir-2.ip;
in
{
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.kolibri = {
    image = "learningequality/kolibri:0.19.5";
    autoStart = true;
    ports = [
      "127.0.0.1:${toString port}:8080"
      "${tailscaleIp}:${toString port}:8080"
    ];
    volumes = [
      "/mnt/local/appdata/kolibri:/kolibri"
      "/mnt/local/bulk/kolibri/content:/kolibri/content"
    ];
  };

  systemd.services.docker-kolibri = {
    after = [
      "tailscaled.service"
      "mnt-local-bulk.mount"
      "zfs-mount.service"
    ];
    wants = [
      "tailscaled.service"
      "mnt-local-bulk.mount"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata         0755 root root -"
    "d /mnt/local/appdata/kolibri 0750 root root -"
    "d /mnt/local/bulk            0755 root root -"
    "d /mnt/local/bulk/kolibri    0755 root root -"
    "d /mnt/local/bulk/kolibri/content 0755 root root -"
  ];
}
