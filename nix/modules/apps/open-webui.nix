{ pkgs, lib, config, ... }: {
  users.users.open-webui = {
    isSystemUser = true;
    uid = 983;
    group = "open-webui";
    description = "Open-WebUI service user";
  };
  users.groups.open-webui = {
    gid = 983;
  };

  services.open-webui = {
    enable = true;
    port = 8080;
    host = "0.0.0.0";
    openFirewall = true;
    stateDir = "/mnt/local/appdata/open-webui";
    environment = {
      OLLAMA_BASE_URL = "http://127.0.0.1:11434";
      ENABLE_SIGNUP = "false";
      DEFAULT_USER_ROLE = "pending";
      OPENAI_API_BASE_URL = "https://openrouter.ai/api/v1";
      ENABLE_WEB_SEARCH = "true";
      WEB_SEARCH_ENGINE = "firecrawl";
      WEB_LOADER_ENGINE = "firecrawl";
      FIRECRAWL_API_BASE_URL = "http://127.0.0.1:3002";
      FIRECRAWL_API_KEY = "self-hosted";
      AUDIO_TTS_ENGINE = "openai";
      AUDIO_TTS_OPENAI_API_BASE_URL = "http://127.0.0.1:8880/v1";
      AUDIO_TTS_OPENAI_API_KEY = "not-needed";
      AUDIO_TTS_MODEL = "kokoro";
      AUDIO_TTS_VOICE = "af_heart";
    };
  };

  # Disable DynamicUser and ProtectHome to allow static appdata ownership under /mnt/local/appdata
  systemd.services.open-webui.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = "open-webui";
    Group = "open-webui";
    ProtectHome = lib.mkForce false;
    WorkingDirectory = lib.mkForce "/mnt/local/appdata/open-webui";
    ReadWritePaths = [ "/mnt/local/appdata" ];
    EnvironmentFile = lib.mkIf (config.age.secrets ? ai-api-keys) config.age.secrets.ai-api-keys.path;
  };

  systemd.tmpfiles.rules = [
    "d /mnt/local/appdata 0755 root root -"
    "Z /mnt/local/appdata/open-webui 0770 open-webui open-webui -"
  ];
}
