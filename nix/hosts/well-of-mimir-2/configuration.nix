{ pkgs, inputs, ... }:
let
  net = import ../../lib/network.nix;
in
{
  imports = [
    # Standard nixos-anywhere modules
    inputs.disko.nixosModules.disko
    inputs.nixos-facter-modules.nixosModules.facter
    {
      config.facter.reportPath =
        if builtins.pathExists ./facter.json
        then ./facter.json
        else throw "Have you forgotten to run nixos-anywhere with `--generate-hardware-config nixos-facter ./facter.json`?";
    }

    # Additional NixOS modules from this flake (see CLAUDE.md)
    inputs.self.modules.nixos.host-shared
    inputs.self.modules.bootstrap.bootstrap
    inputs.self.modules.bootstrapinstall.install
    inputs.self.modules.desktop.desktop
    inputs.self.modules.common.common

    # Server applications
    inputs.self.modules.apps.nginx
    inputs.self.modules.apps.homepage
    inputs.self.modules.apps.it-tools
    inputs.self.modules.apps.forgejo
    inputs.self.modules.apps.immich
    inputs.self.modules.apps.nextcloud
    inputs.self.modules.apps.comfyui
    inputs.self.modules.apps.ollama
    inputs.self.modules.apps.open-webui
    inputs.self.modules.apps.kokoro-tts
    inputs.self.modules.apps.hermes
    inputs.self.modules.apps.vaultwarden
    inputs.self.modules.apps.gods-eye-view
    inputs.self.modules.apps.firecrawl
    inputs.self.modules.apps.openrig
    inputs.self.modules.apps.paperless
    inputs.self.modules.apps.home-assistant
    inputs.self.modules.apps.kiwix
    inputs.self.modules.apps.maps
    inputs.self.modules.apps.kolibri
    inputs.self.modules.apps.code-server
  ];

  # ============================================================================
  # Host Identity & Networking
  # ============================================================================
  networking.hostName = "well-of-mimir-2"; # Matches Tailscale DNS in mounts.nix
  networking.hostId = "c76cad63"; # Generated using `openssl rand -hex 4`

  # ============================================================================
  # System Basics
  # ============================================================================
  system.stateVersion = "25.05";
  nixpkgs.hostPlatform = "x86_64-linux";

  disko.devices = import ./disk-config.nix;

  # ============================================================================
  # Boot & Filesystems
  # ============================================================================
  boot.kernelModules = [ "kvm-amd" ];

  # Cap ZFS ARC at 8 GiB (96 GiB total RAM, striped NVMe RAID-0) so local LLM
  # weights/KV cache and Docker/AI containers retain ~88 GiB without ARC contention.
  boot.kernelParams = [ "zfs.zfs_arc_max=8589934592" ];

  # Allow Radeon 780M (gfx1103) to dynamically allocate up to 64 GiB of unified RAM via TTM/GTT
  # (64 GiB = 64 * 262144 4KiB pages; page_pool_size left default to avoid pinning idle RAM).
  boot.extraModprobeConfig = ''
    options ttm pages_limit=16777216
  '';

  # ============================================================================
  # Storage — NAS for the fleet
  # ============================================================================
  # Media stays local on galar (its own drive). Vault and AI live here.

  my.mounts.legacyPaths = {
    enable = true;
  };

  my.mounts.vault = {
    enable = true;
    mode = "local";
    localPath = "/mnt/local/vault";
  };

  my.mounts.ai = {
    enable = true;
    mode = "local";
    localPath = "/mnt/local/ai";
    exportNfs = true;
    nfsClientIps = [
      net.hosts.sleipnir.ip
      net.hosts.galar.ip
    ];
  };

  my.mounts.hermes = {
    enable = true;
    mode = "local";
    localPath = "/mnt/local/appdata/hermes";
    exportNfs = true;
    nfsClientIps = [ net.hosts.sleipnir.ip ];
  };

  my.mounts.photos = {
    enable = true;
    mode = "local";
    localPath = "/mnt/local/photos/tlhanken";
    exportNfs = true;
    nfsClientIps = [ net.hosts.sleipnir.ip ];
  };

  systemd.tmpfiles.rules = [
    "d /mnt/local      0755 root root -"
    "d /mnt/local/vault 0755 root root -"
  ];

  # NFS server — export vault and AI to the Tailscale network
  services.nfs.server.enable = true;
  services.nfs.server.exports = ''
    /mnt/vault 100.64.0.0/255.192.0.0(rw,no_subtree_check)
  '';

  # ============================================================================
  # AI Services
  # ============================================================================
  # ComfyUI: runs on NAS; models on /mnt/ai, state in /mnt/local/appdata.
  my.comfyui = {
    enable = true;
    cpuOnly = true;
    sharedModels = true;
    expose = "tailscale";
    dataDir = "/mnt/local/appdata/comfyui";
    useStateDirectory = false;
  };

  # OpenRig: Multi-Agent Coordination Daemon
  services.openrig = {
    enable = true;
    port = 3030;
  };

  environment.systemPackages = [ pkgs.amdgpu_top ];

  # ============================================================================
  # Desktop
  # ============================================================================
  my.desktop.session = "cinnamon";

  # ============================================================================
  # Taildrop
  # ============================================================================
  services.tailscale_user.taildrop = {
    enable = true;
    user = "tlhanken";
  };

  # ============================================================================
  # SSH
  # ============================================================================
  services.openssh = {
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
  };

  # ============================================================================
  # Users
  # ============================================================================
  users.users.tlhanken = {
    isNormalUser = true;
    description = "Trevor Hanken";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
    ];
    hashedPassword = "$6$61Y4qra.nxzyVg.9$50lhU3Ni7k9bpv7lAmvsWlwQZUfRtvk9KAqrlHXyAX8AlPfD.LTc1pR635HhvOHks6/hDwoSiaYff6hyBPZNb."; # Copied from galar
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIND8Y+AKToEbNI9gyaC9yi6Y5OfZ38cP3wHYqbi2tmTu trevor.hanken@gmail.com"
    ];
  };
}
