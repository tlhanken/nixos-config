{ pkgs, lib, config, ... }:
let
  net = import ../../lib/network.nix;
  domain = net.hosts.well-of-mimir-2.magicDns;
  ip = net.hosts.well-of-mimir-2.ip;
  nextcloudDataDir = "/mnt/local/appdata/nextcloud";
in
{
  # Web UI available at https://<host> (port 443, proxied via nginx with Tailscale TLS)
  # HTTP port 80 stays reserved for Homepage (default vhost).
  #
  # Prerequisite secret (in encrypted/nextcloud-admin-pass.age via `just es nextcloud-admin-pass`):
  #   Plaintext password for the initial `admin` user (no KEY= prefix).
  services.nextcloud = {
    enable = true;
    hostName = domain;
    package = pkgs.nextcloud33;
    datadir = nextcloudDataDir;
    https = true;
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
        "well-of-mimir-2"
        ip
        "localhost"
      ];
      trusted_proxies = [
        "127.0.0.1"
        "::1"
      ];
      overwriteprotocol = "https";
      default_phone_region = "US";
    };
  };

  # Bind Nextcloud to HTTPS :443 only so HTTP :80 continues serving Homepage.
  # Reuses the Tailscale TLS cert managed by `tailscale-cert-renew` in vaultwarden.nix.
  services.nginx.virtualHosts.${domain} = {
    listen = [
      { addr = "0.0.0.0"; port = 443; ssl = true; }
    ];
    onlySSL = true;
    forceSSL = lib.mkForce false;
    sslCertificate = "/var/lib/nginx/certs/${domain}.crt";
    sslCertificateKey = "/var/lib/nginx/certs/${domain}.key";
  };

  # Open HTTPS port (HTTP 80 is already used by Homepage)
  networking.firewall.allowedTCPPorts = [ 443 ];

  # Ensure the appdata directory exists with correct ownership
  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata              0755 root      root      -"
    "d /mnt/local/appdata/nextcloud    0750 nextcloud nextcloud -"
  ];
}