# Remote / Headless-friendly Development Server Profile
#
# Intended for always-on servers (e.g. well-of-mimir-2) to host agent hubs,
# Remote Control (phone pairing), and CLI/repo tooling without workstation GUI
# bloat (Cursor, LM Studio, Unsloth Desktop, full VS Code GUI).
{ pkgs, inputs, config, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};
  openrig = pkgs.callPackage ../../packages/openrig.nix { };
in
{
  home.packages = with pkgs; [
    nodejs
    python3
    uv
    tmux

    llmAgents.openspec
    llmAgents.pi
    llmAgents.herdr
    llmAgents.herdr-app
    llmAgents.herdr-core
    llmAgents.antigravity-cli
    llmAgents.antigravity-hub
    openrig
  ];

  programs.claude-code = {
    enable = true;
    package = llmAgents.claude-code;
  };

  programs.git.lfs.enable = true;

  programs.jujutsu = {
    settings = {
      aliases = {
        l = [ "log" "-r" "(trunk()..@):: | (trunk()..@)-- | trunk()" ];
        lwb = [
          "log"
          "-r"
          "ancestors(roots(trunk()..tracked_remote_bookmarks()),2) | ancestors(tracked_remote_bookmarks(),2) | trunk()"
        ];
        lub = [
          "log"
          "-r"
          "ancestors(roots(trunk()..untracked_remote_bookmarks()),2) | ancestors(untracked_remote_bookmarks(),2) | trunk()"
        ];
      };
      ui.paginate = "never";
    };
  };

  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
    nix-direnv.enable = true;
  };

  # Declaratively manage `agy remote-control` as a Home Manager systemd user unit
  # so `ExecStart` tracks flake updates automatically (no stale /nix/store paths)
  # and always inherits NixOS/HM PATH + CA certs.
  # One-time migration on existing hosts:
  #   rm -f ~/.config/systemd/user/antigravity-cli-daemon.service
  systemd.user.services.antigravity-cli-daemon = {
    Unit = {
      Description = "Antigravity remote-control daemon";
      After = [ "network-online.target" ];
      Wants = [ "network-online.target" ];
      StartLimitIntervalSec = 0;
    };
    Service = {
      Type = "simple";
      ExecStart = "${llmAgents.antigravity-cli}/bin/agy remote-control serve";
      Restart = "on-failure";
      RestartSec = "10s";
      RestartPreventExitStatus = 3;
      TimeoutStopSec = "30s";
      Environment = [
        "PATH=${config.home.homeDirectory}/.local/bin:/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin"
        "NIX_SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt"
      ];
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
