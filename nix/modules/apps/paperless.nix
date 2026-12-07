{ ... }:
let
  net = import ../../lib/network.nix;
  domain = net.hosts.well-of-mimir-2.magicDns;
  ip = net.hosts.well-of-mimir-2.ip;
  port = 28981;
in
{
  # Paperless-ngx document management & OCR server
  # Web UI available at http://<host>:28981
  # Create initial admin account after deploy via: `paperless-manage createsuperuser`
  services.paperless = {
    enable = true;
    address = "0.0.0.0";
    inherit port;

    dataDir = "/mnt/local/appdata/paperless";
    mediaDir = "/mnt/local/appdata/paperless/media";
    consumptionDir = "/mnt/local/appdata/paperless/consume";
    consumptionDirIsPublic = true;

    database.createLocally = true;

    settings = {
      PAPERLESS_URL = "http://${domain}:${toString port}";
      PAPERLESS_CSRF_TRUSTED_ORIGINS = "http://${domain}:${toString port},http://${ip}:${toString port},http://well-of-mimir-2:${toString port},http://localhost:${toString port},http://127.0.0.1:${toString port}";
      # Leave PAPERLESS_OCR_LANGUAGE unset (defaults to "eng") so NixOS keeps prebuilt tesseract5/ocrmypdf/paperless-ngx from cache.nixos.org.
      PAPERLESS_OCR_USER_ARGS = {
        continue_on_soft_render_error = true;
      };
      PAPERLESS_CONSUMER_RECURSIVE = true;
      PAPERLESS_CONSUMER_SUBDIRS_AS_TAGS = true;
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];

  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata 0755 root root -"
  ];
}
