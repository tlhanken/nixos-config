# Kokoro-82M Local TTS Server (remsky/Kokoro-FastAPI)
#
# Exposes an OpenAI-compatible /v1/audio/speech endpoint on http://127.0.0.1:8880
# and on the Tailscale IP so sleipnir's Hermes CLI can share it (not exposed on LAN).
# Default voice for Hermes: `af_heart` (Heart).
{ ... }:
let
  net = import ../../lib/network.nix;
  port = 8880;
  tailscaleIp = net.hosts.well-of-mimir-2.ip;
in
{
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.kokoro-tts = {
    image = "ghcr.io/remsky/kokoro-fastapi-cpu:v0.11.1";
    autoStart = true;
    ports = [
      "127.0.0.1:${toString port}:${toString port}"
      "${tailscaleIp}:${toString port}:${toString port}"
    ];
  };

  systemd.services.docker-kokoro-tts = {
    after = [ "tailscaled.service" ];
    wants = [ "tailscaled.service" ];
  };
}
