{ pkgs, lib, config, ... }:
let
  net = import ../../lib/network.nix;
  domain = net.hosts.well-of-mimir-2.magicDns;
  ip = net.hosts.well-of-mimir-2.ip;
  nextcloudDataDir = "/mnt/local/appdata/nextcloud";
in
{
  # Web UI available at https://<host>:8444 (proxied via nginx with Tailscale TLS)
  # HTTP :80 and HTTPS :443 stay reserved for Homepage.
  #
  # Prerequisite secret (in encrypted/nextcloud-admin-pass.age via `just es nextcloud-admin-pass`):
  #   Plaintext password for the initial `admin` user (no KEY= prefix).
  services.nextcloud = {
    enable = true;
    hostName = domain;
    package = pkgs.nextcloud33;
    datadir = nextcloudDataDir;
    https = true;
    # Set HSTS to 1s (module requires > 0) so visiting Nextcloud on :8444 does not
    # lock browsers to HTTPS on plain-HTTP services sharing this hostname (e.g. :8082, :8080).
    nginx.hstsMaxAge = 1;
    maxUploadSize = "10G";
    configureRedis = true;

    database.createLocally = true;

    config = {
      adminuser = "admin";
      adminpassFile =
        if config.age.secrets ? nextcloud-admin-pass
        then config.age.secrets.nextcloud-admin-pass.path
        else "/run/agenix/nextcloud-admin-pass";
      dbtype = "pgsql";
    };

    settings = {
      trusted_domains = [
        domain
        "${domain}:8444"
        "well-of-mimir-2"
        ip
        "localhost"
      ];
      trusted_proxies = [
        "127.0.0.1"
        "::1"
      ];
      overwriteprotocol = "https";
      overwritehost = "${domain}:8444";
      "overwrite.cli.url" = "https://${domain}:8444";
      default_phone_region = "US";
      maintenance_window_start = 9; # ~01:00 PST / 02:00 PDT
    };

    phpOptions = {
      "opcache.interned_strings_buffer" = "32";
    };
  };

  # Bind Nextcloud to HTTPS :8444 only (matching Vaultwarden on :8443) so Homepage
  # keeps root HTTP :80 and HTTPS :443. Reuses Tailscale TLS cert from vaultwarden.nix.
  services.nginx.virtualHosts.${domain} = {
    listen = [
      { addr = "0.0.0.0"; port = 8444; ssl = true; }
    ];
    onlySSL = true;
    forceSSL = lib.mkForce false;
    sslCertificate = "/var/lib/nginx/certs/${domain}.crt";
    sslCertificateKey = "/var/lib/nginx/certs/${domain}.key";
  };

  # Open Nextcloud HTTPS port
  networking.firewall.allowedTCPPorts = [ 8444 ];

  # Ensure the appdata directory exists with correct ownership
  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata              0755 root      root      -"
    "d /mnt/local/appdata/nextcloud    0750 nextcloud nextcloud -"
  ];
}