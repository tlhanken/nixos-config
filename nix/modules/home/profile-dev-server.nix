# Remote / Headless-friendly Development Server Profile
#
# Intended for always-on servers (e.g. well-of-mimir-2) to host agent hubs,
# Remote Control (phone pairing), and CLI/repo tooling without workstation GUI
# bloat (Cursor, LM Studio, Unsloth Desktop, full VS Code GUI).
{ pkgs, inputs, ... }:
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
}
