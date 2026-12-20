{
  description = "Trevor's NixOS devices";

  # Add all your dependencies here
  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-lib.url = "github:nix-community/nixpkgs.lib";
    systems.url = "github:nix-systems/default";

    # Flake utilities
    blueprint = {
      url = "github:numtide/blueprint";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    devshell = {
      url = "github:numtide/devshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs-lib";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixOs Inputs
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Numtide AI coding agents & tools — intentionally omits `nixpkgs.follows`
    # so builds stay aligned with upstream CI and hit https://cache.numtide.com
    # (this repo's default `nixpkgs` tracks stable nixos-25.11).
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    nix-comfyui = {
      url = "github:dyscorv/nix-comfyui";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Intentionally omits `nixpkgs.follows` so hermes-agent uses its own tested
    # nixpkgs lock (nix/pm-packages.nix patches patchelf 0.19.2, whereas
    # nixpkgs-unstable reverted patchelf to 0.15.2).
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
    };
    # Muninn — the Hermes memory provider (formerly the hermes-plugins/qmd-wiki copy in
    # tools, reached through a symlink). The follows edge is what keeps exactly one
    # hermes-agent in the graph: without it, Muninn's own pin could name a different
    # revision than the one running, and the interpreter it builds against would stop
    # matching the venv the package is loaded into. Muninn already follows
    # `hermes-agent/nixpkgs`, keeping it on Hermes' exact Python/nixpkgs closure.
    muninn = {
      url = "github:tlhanken/muninn";
      inputs.hermes-agent.follows = "hermes-agent";
    };
    nixos-anywhere = {
      url = "github:nix-community/nixos-anywhere";
      inputs.disko.follows = "disko";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.nixos-stable.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
    nixos-facter-modules = {
      url = "github:numtide/nixos-facter-modules";
    };
    nixos-generators = {
      url = "github:nix-community/nixos-generators";
      inputs.nixlib.follows = "nixpkgs-lib";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
    };

    # ArtCraft Crafting Apps (prebuilt Linux binaries via autoPatchelfHook;
    # includes solidcraft, mailcraft, craft-anything, craft-anything-full, etc.)
    artcraft = {
      url = "github:Hy4ri/artcraft-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Nix Utilities
    nix-fast-build = {
      url = "github:Mic92/nix-fast-build";
      inputs.flake-parts.follows = "flake-parts";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Load the blueprint
  outputs = inputs:
    inputs.blueprint {
      inherit inputs;
      prefix = "nix/";
      # Only support systems that have at least one host
      systems = ["x86_64-linux"];
    };
}

