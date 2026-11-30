{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.services.tailscale_user;
  null_path = /dev/null;
  null_str = "";
  taildropDir =
    if cfg.taildrop.dir != null
    then cfg.taildrop.dir
    else "/home/${cfg.taildrop.user}/Taildrop";
in {
  options.services.tailscale_user = {
    auth_key_path = mkOption {
      type = types.path;
      description = "Tailscale auth key file";
      default = null_path;
    };
    auth_key = mkOption {
      type = types.str;
      description = "Tailscale auth key";
      default = null_str;
    };
    taildrop = {
      enable = mkEnableOption "Taildrop automatic file receiver";
      user = mkOption {
        type = types.str;
        default = "tlhanken";
        description = "Local user granted Tailscale operator access and ownership of received Taildrop files.";
      };
      dir = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Directory where incoming Taildrop files are moved automatically (defaults to /home/<user>/Taildrop).";
      };
    };
  };

  config = {
    # make the tailscale command usable to users
    environment.systemPackages = [pkgs.tailscale];

    # enable the tailscale service and keep Taildrop enabled
    services.tailscale = {
      enable = true;
      disableTaildrop = false;
      extraSetFlags = mkIf cfg.taildrop.enable [
        "--operator=${cfg.taildrop.user}"
      ];
    };

    # assert that only one of auth_key_path or auth_key is set
    assertions = [
      {
        assertion = (cfg.auth_key_path != null_path) != (cfg.auth_key != null_str);
        message = "Exactly one of `auth_key_path` or `auth_key` must be set";
      }
    ];

    # create a oneshot job to authenticate to Tailscale
    systemd.services.tailscale-autoconnect = let
      auth_key =
        if cfg.auth_key_path != null_path
        then "$(cat ${cfg.auth_key_path})"
        else cfg.auth_key;
    in {
      description = "Automatic connection to Tailscale";

      # make sure tailscale is running before trying to connect to tailscale
      after = ["network-pre.target" "tailscale.service"];
      wants = ["network-pre.target" "tailscale.service"];
      wantedBy = ["multi-user.target"];

      # set this service as a oneshot job
      serviceConfig.Type = "oneshot";

      # have the job run this shell script
      script = with pkgs; ''
        # wait for tailscaled to settle
        sleep 2

        # check if we are already authenticated to tailscale
        status="$(${tailscale}/bin/tailscale status --json 2>/dev/null | ${jq}/bin/jq -r .BackendState 2>/dev/null || true)"
        if [ "$status" = "Running" ] || [ "$status" = "Starting" ]; then
          exit 0
        fi

        # otherwise authenticate with tailscale
        key="${auth_key}"
        if [ -n "$key" ]; then
          ${tailscale}/bin/tailscale up --authkey "$key" --ssh || true
        fi
      '';
    };

    # setup the firewall to allow traffic through Tailscale's network
    networking.firewall = {
      # enable the firewall
      enable = true;

      # always allow traffic from your Tailscale network
      trustedInterfaces = ["tailscale0"];

      # allow the Tailscale UDP port through the firewall
      allowedUDPPorts = [config.services.tailscale.port];

      # Relax reverse path filtering to allow for Tailscale exit node traffic
      checkReversePath = "loose";
    };

    systemd.tmpfiles.rules = mkIf cfg.taildrop.enable [
      "d ${taildropDir} 0755 ${cfg.taildrop.user} users -"
    ];

    systemd.services.tailscale-taildrop = mkIf cfg.taildrop.enable {
      description = "Tailscale Taildrop Auto-Receiver";
      after = ["tailscaled.service" "tailscaled-set.service" "tailscale-autoconnect.service" "network-online.target"];
      wants = ["tailscaled.service" "tailscaled-set.service" "network-online.target"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Type = "simple";
        User = cfg.taildrop.user;
        ExecStart = "${pkgs.tailscale}/bin/tailscale file get --loop --conflict=rename ${lib.escapeShellArg taildropDir}";
        Restart = "always";
        RestartSec = "5s";
      };
    };
  };
}