# Configuration backlog

Tracked improvements not yet implemented. For per-service initial account creation, onboarding, and API keys, see [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md).

## Security (circle back)

- [ ] Move `hashedPassword` values from host `configuration.nix` into agenix secrets
- [ ] Move SSH `authorizedKeys` from plaintext config into agenix (root and user keys)

## AI stack on `well-of-mimir-2`

- [x] **Ollama (`well-of-mimir-2`)**: Deployed `ollama-bin` `v0.40.21` with Vulkan iGPU enabled (`OLLAMA_VULKAN=1`, `OLLAMA_IGPU_ENABLE=1`), `66.0 GiB` Radeon 780M VRAM/GTT (`ttm.pages_limit` 64 GiB), `8 GiB` ZFS ARC cap, and `qwen4:35b-a3b`, `gemma4:e2b-it-qat`, `gemma4:e4b-it-qat` preloaded on `/mnt/ai/models/llm`
- [x] **Open WebUI (`well-of-mimir-2`)**: Service deployed on `:8080` and wired to `http://127.0.0.1:11434` (initial admin signup & OpenRouter setup tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md); MCP integrations tracked below)

## AI stack on sleipnir (re-enable locally when ready)

- [ ] `inputs.self.modules.apps.ollama` (optional local workstation runner; currently hosted on `well-of-mimir-2`)
- [ ] `inputs.self.modules.apps.open-webui` (optional local workstation UI; currently hosted on `well-of-mimir-2`)
- [x] `inputs.self.modules.apps.comfyui` on sleipnir (requires `nix-comfyui` input)
- [x] `my.mounts.ai` — `/mnt/ai` shared store (galar local, sleipnir NFS)

## Hermes (sleipnir / `profile-hermes`)

- [ ] Verify Hermes voice mode end-to-end — `extraDependencyGroups = [ "edge-tts" "voice" ]`, `portaudio`, and `LD_LIBRARY_PATH` to the HM profile lib dir (workaround for Python 3.13+ `find_library` not using ldconfig)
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

## Tailscale / Taildrop (`sleipnir`)

- [ ] Re-authenticate `sleipnir` as user-owned (`tlhanken42@`) to drop `tag:nixos-client` so Taildrop works with `Pixel 11 Pro` and `well-of-mimir-2`:
  - `sudo tailscale up --force-reauth --advertise-tags= --ssh` (or remove `sleipnir` in Admin Console → Machines, `sudo tailscale logout`, then `sudo tailscale up --ssh`)
  - Verify `tailscale file cp --targets` lists `Pixel 11 Pro` / `well-of-mimir-2` and verify `tailscale ip -4` matches `nix/lib/network.nix` (`100.109.178.115`)

## New Services (`well-of-mimir-2`)

- [ ] **Home Assistant**: Deploy native `services.home-assistant` using `pkgsUnstable.home-assistant` (`2026.10.4` in `nixpkgs-unstable`, vs `2025.11.3` in `nixos-25.11`; both include the built-in `mcp_server` component at `/api/mcp`) on port `8123` with `/mnt/local/appdata/home-assistant` and `configWritable = true` (only switch to OCI container if unpackaged HACS/add-ons are needed), and register on Homepage
- [ ] **Book / Library Server**: Choose and deploy one native `nixos-25.11` NixOS service on `well-of-mimir-2` and register on Homepage:
  - `services.calibre-web` (`0.6.25`, port `8083`, supports Kindle/Kobo sync, upload, and `calibre` `8.14.0` ebook conversion; requires bootstrapping `metadata.db`)
  - `services.kavita` (`0.8.7`, port `5000`, folder-based scanner for EPUB/PDF/manga/comics; requires 512-bit `tokenKeyFile` via agenix)
  - `services.audiobookshelf` (`2.34.0`, best if primary focus is audiobooks/podcasts)
- [ ] **Localhost Wikipedia (Kiwix)**: Create custom systemd service (`nix/modules/apps/kiwix.nix`) using `kiwix-tools` (`3.7.0` stable / `3.8.2` unstable; no upstream NixOS module exists) serving offline `.zim` dumps from `/mnt/local/kiwix` (e.g. `wikipedia_en_all_maxi` ~110 GB with images or `nopic` ~55–60 GB; exclude from ZFS snapshots) on port `8084`, and register on Homepage
- [ ] **Unsloth Server**: Deploy Unsloth server on `well-of-mimir-2` and register on Homepage

## New Desktop Apps (`sleipnir`)

- [x] **Unsloth Desktop**: Install/package Unsloth Desktop on `sleipnir` (added to `nix/modules/home/profile-development.nix` from `nixpkgs-unstable`)
- [ ] **ArtCraft Apps**: Install/package ArtCraft apps (e.g., via `profile-art.nix`)

## Open WebUI & MCP Context Integrations (`well-of-mimir-2`)

- [ ] **Initial Admin Account & OpenRouter Backend**: Tracked in [SERVICE_SETUP_TODO.md](./SERVICE_SETUP_TODO.md) — sign up as first user at `http://well-of-mimir-2.fenrir-altered.ts.net:8080` (auto-Admin), verify Vulkan `qwen4:35b-a3b` / `gemma4`, and configure OpenRouter (`https://openrouter.ai/api/v1`) alongside local Ollama models
- [ ] **MCP / Tool Server Integration (`mcpo` + Streamable HTTP)**: Deploy a declarative `mcpo` systemd service on `well-of-mimir-2` (plus native Streamable HTTP MCP where supported) and register it in Open WebUI (`Admin Panel → Settings → External Tools`) so local (`qwen4:35b-a3b`) and OpenRouter models can query:
  - Paperless-ngx documents (`well-of-mimir-2:28981`)
  - Hermes / Muninn notes (`/mnt/local/appdata/hermes/workspace/wiki`)
  - Jellyfin media server (`galar:8096`)
  - Book server (Calibre / Kavita)
  - Localhost Wikipedia (Kiwix)
  - Home Assistant (built-in MCP server)

## Maintenance & Insecure Packages

- [ ] Retire `ollama-bin` bridge package once `nixpkgs-unstable` ships `ollama-vulkan >= 0.40.21` (switch `nix/modules/apps/ollama.nix` back to `nixpkgs-unstable`'s `ollama-vulkan` and remove `nix/packages/ollama-bin.nix`, `scripts/update-ollama.sh`, `update-ollama`/`uol` in `justfile`, call in `scripts/update-apps.sh`, and `docs/PACKAGE_LEDGER.md` entry; see `openspec/changes/015-local-llm-ollama-vulkan/tasks.md`)
- [x] Audit and remove `nixpkgs.config.permittedInsecurePackages` (`docker-28.5.2`, `electron-39.8.10`) in `nix/modules/nixos/host-shared.nix` and `profile-ai-unstable.nix` (resolved with Docker 29 and Electron 41)
