# Browser-based VS Code Server (code-server)
#
# Available at https://<host>:8445 (Tailscale TLS via nginx, restricted to tailscale0,
# beside Vaultwarden :8443 and Nextcloud :8444). Runs as `tlhanken` and opens
# /home/tlhanken/workspace so all cloned repositories are immediately accessible.
#
# Prerequisite secret (in encrypted/code-server-env.age via `just es code-server-env`):
#   PASSWORD=<strong-random-password>
{ lib, config, ... }:
let
  net = import ../../lib/network.nix;
  domain = net.hosts.well-of-mimir-2.magicDns;
  backendPort = 8086;
  httpsPort = 8445;
in
{
  services.code-server = {
    enable = true;
    user = "tlhanken";
    group = "users";
    host = "127.0.0.1";
    port = backendPort;
    auth = "password";
    disableTelemetry = true;
    disableUpdateCheck = true;
    disableWorkspaceTrust = true;
    extraArguments = [ "/home/tlhanken/workspace" ];
  };

  systemd.services.code-server.serviceConfig.EnvironmentFile =
    lib.mkIf (config.age.secrets ? code-server-env) config.age.secrets.code-server-env.path;

  services.nginx.virtualHosts."code-server-ssl" = {
    listen = [
      { addr = "0.0.0.0"; port = httpsPort; ssl = true; }
    ];
    onlySSL = true;
    sslCertificate = "/var/lib/nginx/certs/${domain}.crt";
    sslCertificateKey = "/var/lib/nginx/certs/${domain}.key";
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString backendPort}";
      proxyWebsockets = true;
      # Disable recommendedProxySettings on this location because its included file
      # is appended AFTER extraConfig and overwrites `Host` with portless `$host`,
      # which breaks code-server's WebSocket origin check (error 1006).
      recommendedProxySettings = false;
      extraConfig = ''
        proxy_set_header Host ${domain}:${toString httpsPort};
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Accept-Encoding gzip;
        proxy_read_timeout 86400s;
      '';
    };
  };

  # Restrict to tailscale0 only (not open on LAN)
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ httpsPort ];

  systemd.tmpfiles.rules = [
    "d /home/tlhanken/workspace 0755 tlhanken users -"
  ];
}
