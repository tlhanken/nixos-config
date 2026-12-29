# Kokoro-82M Local TTS Server (remsky/Kokoro-FastAPI)
#
# Exposes an OpenAI-compatible /v1/audio/speech endpoint on http://127.0.0.1:8880
# (plus Web UI on http://127.0.0.1:8880/web and Swagger docs on /docs).
# Default voice for Hermes: `af_heart` (Heart).
{ ... }:
let
  port = 8880;
in
{
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.kokoro-tts = {
    image = "ghcr.io/remsky/kokoro-fastapi-cpu:v0.11.1";
    autoStart = true;
    ports = [
      "127.0.0.1:${toString port}:${toString port}"
    ];
  };
}
