# Service Account & Onboarding Setup Checklist

Operational checklist tracking which deployed services still need initial account creation, onboarding, or API keys across `well-of-mimir-2` and `galar` (separate from code/infra tasks in [TODO.md](./TODO.md)).

---

## Needs Account / Initial Configuration

1. [ ] **Forgejo** (`http://well-of-mimir-2.fenrir-altered.ts.net:3000`) — *0 users (`DISABLE_REGISTRATION = true`)*
   - Create admin user via CLI on `well-of-mimir-2`:
     ```bash
     ssh root@well-of-mimir-2.fenrir-altered.ts.net '
       FORGEJO_BIN=$(systemctl cat forgejo.service | sed -n "s/^ExecStart=\([^ ]*\).*/\1/p")
       sudo -u forgejo FORGEJO_WORK_DIR=/mnt/local/appdata/forgejo FORGEJO_CUSTOM=/mnt/local/appdata/forgejo/custom \
         "$FORGEJO_BIN" admin user create --admin --username tlhanken --email trevor.hanken@gmail.com --random-password --must-change-password
     '
     ```
     *(Alternative: temporarily set `DISABLE_REGISTRATION = false` in `nix/modules/apps/forgejo.nix`, sign up at `:3000`, then revert to `true`.)*
   - Add SSH public key in Forgejo UI (Git SSH listens on port `2222`).

2. [ ] **Vaultwarden** (`https://well-of-mimir-2.fenrir-altered.ts.net:8443`) — *0 users (`SIGNUPS_ALLOWED = false`)*
   - Temporarily set `SIGNUPS_ALLOWED = true` in `nix/modules/apps/vaultwarden.nix` (or configure `ADMIN_TOKEN` via agenix), run `just remote-switch well-of-mimir-2`, create your account at `https://well-of-mimir-2.fenrir-altered.ts.net:8443`, then revert `SIGNUPS_ALLOWED = false` and redeploy.
   - Point Bitwarden desktop/browser/mobile clients at `https://well-of-mimir-2.fenrir-altered.ts.net:8443`.

3. [ ] **Home Assistant** (`http://well-of-mimir-2.fenrir-altered.ts.net:8123`) — *deployed & running on `:8123`; onboarding pending*
   - Complete the initial onboarding wizard in the Web UI (`http://well-of-mimir-2.fenrir-altered.ts.net:8123`).
   - Enable the built-in **Model Context Protocol Server** integration (`Settings → Devices & services → Add Integration → Model Context Protocol Server`) and generate a Long-Lived Access Token (`Profile → Security → Long-lived access tokens`) for Open WebUI / Hermes MCP wiring.

4. [ ] **God's Eye View** (`http://well-of-mimir-2.fenrir-altered.ts.net:4173`) — *works keyless; optional API keys pending*
   - Edit secrets with `just edit-secret gods-eye-view-secrets` (alias `just es gods-eye-view-secrets`) to add:
     - `GOOGLE_MAPS_API_KEY`: Photorealistic 3D Earth globe tiles
     - `CESIUM_ION_TOKEN`: High-resolution terrain, 3D buildings, and imagery
     - `OPENAI_API_KEY`: Real-time voice interaction via microphone button in dock
     - `AISSTREAM_API_KEY`: Live global maritime vessel & ship tracking
     - `OPENSKY_CLIENT_ID` / `OPENSKY_CLIENT_SECRET`: Real-time aircraft ADS-B tracking
   - Rekey (`just rekey-secrets` / `just rs`) and deploy (`just remote-switch well-of-mimir-2`).

5. [ ] **Kolibri** (`http://well-of-mimir-2.fenrir-altered.ts.net:8087`) — *deployed & running on `:8087`; initial setup wizard & channel imports pending*
   - Complete the setup wizard and import English/US channels (PhET, OpenStax, CK-12, Khan Academy) into `/mnt/local/bulk/kolibri/content`.

---

## Already Set Up & Verified

- [x] **Nextcloud** (`https://well-of-mimir-2.fenrir-altered.ts.net:8444`) — *account created, `nextcloud33` (`33.0.6`), `/mnt/local/appdata/nextcloud`, mimetype repair done, `hstsMaxAge = 1`, Homepage stays on root `:80` / `:443`*
- [x] **VS Code Server** (`https://well-of-mimir-2.fenrir-altered.ts.net:8445`) — *`tailscale0`-only, password auth via `code-server-env.age`, WebSocket origin fix live*
- [x] **Open WebUI** (`http://well-of-mimir-2.fenrir-altered.ts.net:8080`) — *admin account created, local Vulkan Ollama & OpenRouter confirmed, `ENABLE_SIGNUP = "false"` live, Kokoro-82M TTS (`af_heart`) wired*
- [x] **Paperless-ngx** (`http://well-of-mimir-2.fenrir-altered.ts.net:28981`) — *verified working*
- [x] **Calibre-Web** (`http://galar.fenrir-altered.ts.net:8083`) — *admin profile updated, 74 books (10 Fiction + 64 Survival Codex Non-Fiction), `Classics` & `Preparedness` shelves populated*
- [x] **Jellyfin** (`http://galar.fenrir-altered.ts.net:8096`) — `StartupWizardCompleted: true`
- [x] **Immich** (`http://well-of-mimir-2.fenrir-altered.ts.net:2283`) — `isInitialized: true`, `isOnboarded: true`
- [x] **Hermes** (`http://well-of-mimir-2.fenrir-altered.ts.net:8642`) — active workspace/memories (`auth_required: false`), Kokoro-82M TTS (`af_heart`) wired; `sleipnir` CLI-only Telegram guard live
- [x] **Ollama** (`well-of-mimir-2:11434`, internal) — `ollama-vulkan` (`0.40.21` from `nixpkgs-unstable`, Vulkan iGPU enabled, `66.0 GiB` Radeon 780M), models preloaded (`qwen4:35b-a3b`, `gemma4:e2b-it-qat`, `gemma4:e4b-it-qat`) + official Unsloth `qwen4-unsloth:ud-iq3_s` (`29 GB`)
- [x] **Kiwix** (`http://well-of-mimir-2.fenrir-altered.ts.net:8084`) — `zroot/bulk` mounted at `/mnt/local/bulk`, serving English Wikipedia (`122G`), WikiMed (`1.8G`), iFixit (`4.0G`), and Project Gutenberg (`207G`); manual updates via `just kiwix-update`

---

## No Account Required (Stateless / Local Tooling)

- **Homepage** (`http://well-of-mimir-2.fenrir-altered.ts.net/` & `:443`, `http://galar.fenrir-altered.ts.net/`)
- **IT-Tools** (`http://well-of-mimir-2.fenrir-altered.ts.net:8400`)
- **ComfyUI** (`http://well-of-mimir-2.fenrir-altered.ts.net:8188`)
- **OpenRig** (`http://well-of-mimir-2.fenrir-altered.ts.net:3030`)
- **Firecrawl** (`http://well-of-mimir-2.fenrir-altered.ts.net:3002`, internal headless backend)
- **Kokoro-82M TTS** (`http://well-of-mimir-2.fenrir-altered.ts.net:8880/v1`, Tailscale + loopback only)
- **Offline Maps (Martin)** (`http://well-of-mimir-2.fenrir-altered.ts.net:8085/catalog`, manual updates via `just maps-update`)

