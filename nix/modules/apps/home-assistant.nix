{ ... }:
let
  port = 8123;
in
{
  # Home Assistant smart home automation server
  # Web UI available at http://<host>:8123
  # Built-in MCP server endpoint available at http://<host>:8123/api/mcp
  services.home-assistant = {
    enable = true;
    configDir = "/mnt/local/appdata/home-assistant";
    configWritable = true;
    openFirewall = true;

    extraComponents = [
      "default_config"
      "met"
      "esphome"
      "mcp_server"
    ];

    config = {
      default_config = { };
      homeassistant = {
        name = "Home";
        unit_system = "us_customary";
      };
      http = {
        server_host = [
          "0.0.0.0"
          "::"
        ];
        server_port = port;
        use_x_forwarded_for = true;
        trusted_proxies = [
          "127.0.0.1"
          "::1"
        ];
      };
    };
  };

  systemd.services.home-assistant = {
    after = [ "zfs-mount.service" ];
  };

  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata                0755 root root -"
    "d /mnt/local/appdata/home-assistant 0750 hass hass -"
  ];
}
