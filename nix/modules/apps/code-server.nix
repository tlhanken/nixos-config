# Browser-based VS Code Server (code-server)
#
# Available at https://<host>:8445 (Tailscale TLS via nginx, beside Vaultwarden :8443
# and Nextcloud :8444). Runs as `tlhanken` and opens /home/tlhanken/workspace so all
# cloned repositories are immediately accessible with your normal git/SSH identity.
{ ... }:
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
    # Tailscale-only access; switch to "password" + hashedPasswordFile if exposing wider.
    auth = "none";
    disableTelemetry = true;
    disableUpdateCheck = true;
    disableWorkspaceTrust = true;
    extraArguments = [ "/home/tlhanken/workspace" ];
  };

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
    };
  };

  networking.firewall.allowedTCPPorts = [ httpsPort ];

  systemd.tmpfiles.rules = [
    "d /home/tlhanken/workspace 0755 tlhanken users -"
  ];
}
