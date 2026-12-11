{config, pkgs, lib, ...}: let
  ai = config.my.mounts.ai;
  # TODO: Once nixpkgs-unstable ships `ollama-vulkan >= 0.40.21` (needed for qwen4:35b-a3b),
  # switch `services.ollama.package` to `inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.ollama-vulkan`
  # (adding `inputs` back to module args) and remove `nix/packages/ollama-bin.nix` + its updater/ledger entry.
  ollamaBin = pkgs.callPackage ../../packages/ollama-bin.nix { };
in {
  users.users.ollama = {
    isSystemUser = true;
    uid = 986;
    description = "Ollama";
    extraGroups = [ "video" "render" ] ++ lib.optionals ai.enable [ "ai" ];
  };

  services.ollama = {
    enable = true;
    package = ollamaBin;
    # App metadata only; weights live on /mnt/ai when enabled.
    home = "/mnt/local/appdata/ollama";
    user = "ollama";
    models = lib.mkIf ai.enable "${ai.mountPoint}/models/llm";
    environmentVariables = {
      OLLAMA_VULKAN = "1";
      OLLAMA_IGPU_ENABLE = "1";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
      OLLAMA_CONTEXT_LENGTH = "204800";
      OLLAMA_NUM_PARALLEL = "2";
      OLLAMA_KEEP_ALIVE = "15m";
    };
    # Declarative background pulls via ollama-model-loader.service (Type=exec, non-blocking).
    # syncModels stays false so manually pulled models are preserved.
    loadModels = [
      "qwen4:35b-a3b"
      "gemma4:e2b-it-qat"
      "gemma4:e4b-it-qat"
    ];
  };

  systemd.services.ollama = lib.mkIf ai.enable {
    after = [ "mnt-ai.mount" ];
    requires = [ "mnt-ai.mount" ];
  };

  environment.variables = lib.mkIf ai.enable {
    OLLAMA_MODELS = "${ai.mountPoint}/models/llm";
  };

  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata       0755 root   root   -"
    "d /mnt/local/appdata/ollama 0770 ollama ollama -"
  ];
}
