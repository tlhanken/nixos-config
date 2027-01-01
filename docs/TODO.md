# Configuration backlog

Tracked improvements not yet implemented. For per-service initial account creation, onboarding, and API keys, see [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md).

## Security (circle back)

- [ ] Move `hashedPassword` values from host `configuration.nix` into agenix secrets
- [ ] Move SSH `authorizedKeys` from plaintext config into agenix (root and user keys)

## AI stack on `well-of-mimir-2`

- [x] **Ollama (`well-of-mimir-2`)**: Deployed `ollama-vulkan` (`0.40.21` from `nixpkgs-unstable`) with Vulkan iGPU enabled (`OLLAMA_VULKAN=1`, `OLLAMA_IGPU_ENABLE=1`), `66.0 GiB` Radeon 780M VRAM/GTT (`ttm.pages_limit` 64 GiB), `8 GiB` ZFS ARC cap, and `qwen4:35b-a3b`, `gemma4:e2b-it-qat`, `gemma4:e4b-it-qat` preloaded on `/mnt/ai/models/llm`
- [x] **Open WebUI (`well-of-mimir-2`)**: Service deployed on `:8080` and wired to `http://127.0.0.1:11434` (initial admin signup & OpenRouter setup tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md); MCP integrations tracked below)

## AI stack on sleipnir (re-enable locally when ready)

- [ ] `inputs.self.modules.apps.ollama` (optional local workstation runner; currently hosted on `well-of-mimir-2`)
- [ ] `inputs.self.modules.apps.open-webui` (optional local workstation UI; currently hosted on `well-of-mimir-2`)
- [x] `inputs.self.modules.apps.comfyui` on sleipnir (requires `nix-comfyui` input)
- [x] `my.mounts.ai` — `/mnt/ai` shared store (galar local, sleipnir NFS)

## Hermes (sleipnir / `profile-hermes`)

- [ ] Verify Hermes voice mode end-to-end — `extraDependencyGroups = [ "voice" "messaging" "web" "firecrawl" ]`, `portaudio`, and `LD_LIBRARY_PATH` to the HM profile lib dir (workaround for Python 3.13+ `find_library` not using ldconfig)
- [x] **Local / Offline TTS for Hermes (`well-of-mimir-2` & `sleipnir`)**: Deployed `kokoro-fastapi-cpu` (`v0.11.1`) on `127.0.0.1:8880` + Tailscale IP (`nix/modules/apps/kokoro-tts.nix`) with default voice `af_heart` (Heart), shared by Hermes (`well-of-mimir-2` and `sleipnir`) and Open WebUI (tracked in `docs/PACKAGE_LEDGER.md`)
- [x] Re-enable `hermesDesktop` in `profile-hermes.nix` (Electron 43.7.7 node headers resolved upstream)

## Claude Desktop

- [x] Re-enable `claude-desktop.nix` in `profile-productivity.nix` (`claude-desktop-debian` follows `nixpkgs-unstable`)

## Packaging

- [x] Promote `nix/modules/home/hermes-mod.nix` to a flake `packages.*.hermes-mod` output (moved to `nix/packages/hermes-mod.nix`)

## God's Eye View (`well-of-mimir-2`)

- [ ] Add optional API keys for extended intelligence tools (also tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md)):
  - `just edit-secret gods-eye-view-secrets` (alias `just es gods-eye-view-secrets`)
  - Variables to add when keys are acquired:
    - `GOOGLE_MAPS_API_KEY`: Photorealistic 3D Earth globe tiles
    - `CESIUM_ION_TOKEN`: High-resolution terrain, 3D buildings, and imagery
    - `OPENAI_API_KEY`: Real-time voice interaction via microphone button in dock
    - `AISSTREAM_API_KEY`: Live global maritime vessel & ship tracking
    - `OPENSKY_CLIENT_ID` / `OPENSKY_CLIENT_SECRET`: Real-time aircraft ADS-B tracking
  - Rekey secrets: `just rekey-secrets` (alias `just rs`)
  - Deploy update: `just remote-switch well-of-mimir-2`
- [x] Upstream updates: Managed via `just update-gods-eye-view` (alias `just ugev`) or fleetwide `just update` / `just update-apps`.

## Hardware (`sleipnir`)

- [x] Re-enable `hardware.openrazer` in `nix/hosts/sleipnir/configuration.nix` (patched `boot.kernelPackages.openrazer` for Linux 6.12.93+ 6-argument `hid_report_raw_event`)

## Gaming (`sleipnir`)

- [ ] Optional: add per-game Steam launch option `%command%; ludusavi backup --force` for high-priority games (in addition to the daily `ludusavi-backup.timer`) — evaluate whether worth maintaining per-game

## Tailscale / Taildrop (`sleipnir`)

- [x] Re-authenticate `sleipnir` as user-owned (`tlhanken42@`) to drop `tag:nixos-client` so Taildrop works with `Pixel 11 Pro` and `well-of-mimir-2`:
  - Done via `sudo tailscale up --reset --force-reauth --advertise-tags= --ssh --operator=tlhanken`
  - Verified `Tags: None`, `KeyExpiry: None`, IP unchanged (`100.109.178.115`), and `tailscale file cp --targets` lists `galar`, `well-of-mimir-2`, `pixel-11-pro`, etc.

## New Services (`well-of-mimir-2` & `galar`)

- [x] **Home Assistant**: Deployed native `services.home-assistant` (`nix/modules/apps/home-assistant.nix`) on `well-of-mimir-2` (`:8123`, `/mnt/local/appdata/home-assistant`, `configWritable = true`, `mcp_server` enabled) and registered on Homepage (initial onboarding tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md))
- [x] **Book / Library Server**: Deployed native `services.calibre-web` (`nix/modules/apps/calibre-web.nix`) on `galar` (`:8083`, `/mnt/local/media/Books/Calibre`, `/mnt/local/appdata/calibre-web`, `calibre-ingest` CLI + `just calibre-ingest`) and registered on Homepage (initial import & password change tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md))
- [x] **Localhost Wikipedia & Knowledge (Kiwix)**: Deployed `kiwix-serve` (`nix/modules/apps/kiwix.nix`, `nixpkgs-unstable` `kiwix-tools` `3.8.2`) on `well-of-mimir-2` (`:8084`) serving English Wikipedia (`122G`), WikiMed (`1.8G`), iFixit (`4.0G`), and Project Gutenberg (`207G`) from non-snapshotted `zroot/bulk` (`/mnt/local/bulk/kiwix`) with fail-soft manual `just kiwix-update` (no timer), and registered on Homepage
- [x] **Offline OpenStreetMap / Local Map Caching (`well-of-mimir-2`)**: Deployed native `martin` (`1.16.1`, `nixpkgs-unstable`) tile server (`nix/modules/apps/maps.nix`) on `:8085` serving `.pmtiles`/`.mbtiles` from non-snapshotted `/mnt/local/bulk/maps` (`zroot/bulk`), with `pmtiles` CLI and fail-soft manual `just maps-update` (no timer)
- [x] **Offline Education (Kolibri)**: Deployed `learningequality/kolibri` (`0.19.5`, `nix/modules/apps/kolibri.nix`) on `well-of-mimir-2` (`:8087`, loopback + Tailscale IP), metadata in `/mnt/local/appdata/kolibri`, channels in `/mnt/local/bulk/kolibri/content` (tracked in `docs/PACKAGE_LEDGER.md`); account created & channels downloaded
- [ ] **Unsloth Server**: Deploy Unsloth server on `well-of-mimir-2` and register on Homepage

## New Desktop Apps (`sleipnir`)

- [x] **Unsloth Desktop**: Install/package Unsloth Desktop on `sleipnir` (added to `nix/modules/home/profile-development.nix` from `nixpkgs-unstable`)
- [ ] **ArtCraft Apps**: Install/package ArtCraft apps (e.g., via `profile-art.nix`)

## Open WebUI & MCP Context Integrations (`well-of-mimir-2`)

- [x] **Initial Admin Account & OpenRouter Backend**: Tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md) — admin account created, local Vulkan `qwen4:35b-a3b` / `gemma4` & OpenRouter confirmed, `ENABLE_SIGNUP = "false"` live
- [ ] **MCP / Tool Server Integration (`mcpo` + Streamable HTTP)**: Deploy a declarative `mcpo` systemd service on `well-of-mimir-2` (plus native Streamable HTTP MCP where supported) and register it in Open WebUI (`Admin Panel → Settings → External Tools`) so local (`qwen4:35b-a3b`) and OpenRouter models can query:
  - Paperless-ngx documents (`well-of-mimir-2:28981`)
  - Hermes / Muninn notes (`/mnt/local/appdata/hermes/workspace/wiki`)
  - Jellyfin media server (`galar:8096`)
  - Book server (Calibre / Kavita)
  - Localhost Wikipedia (Kiwix)
  - Home Assistant (built-in MCP server)
  - Nextcloud (`nextcloud-mcp-server` via WebDAV/API + dedicated App Password at `https://well-of-mimir-2.fenrir-altered.ts.net:8444`)

## Maintenance & Insecure Packages

- [x] Retire `ollama-bin` bridge package once `nixpkgs-unstable` ships `ollama-vulkan >= 0.40.21` (switch `nix/modules/apps/ollama.nix` back to `nixpkgs-unstable`'s `ollama-vulkan` and remove `nix/packages/ollama-bin.nix`, `scripts/update-ollama.sh`, `update-ollama`/`uol` in `justfile`, call in `scripts/update-apps.sh`, and `docs/PACKAGE_LEDGER.md` entry; see `openspec/changes/015-local-llm-ollama-vulkan/tasks.md`)
- [x] Audit and remove `nixpkgs.config.permittedInsecurePackages` (`docker-28.5.2`, `electron-39.8.10`) in `nix/modules/nixos/host-shared.nix` and `profile-ai-unstable.nix` (resolved with Docker 29 and Electron 41)
