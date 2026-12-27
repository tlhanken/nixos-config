# Service Account & Onboarding Setup Checklist

Operational checklist tracking which deployed services still need initial account creation, onboarding, or API keys across `well-of-mimir-2` and `galar` (separate from code/infra tasks in [TODO.md](./TODO.md)).

---

## Needs Account / Initial Configuration

1. [ ] **Nextcloud** (`nix/modules/apps/nextcloud.nix` — *currently disabled/commented out on `well-of-mimir-2`*)
   - Fix module before enabling:
     - Replace `adminpassFile = "/run/secrets/nextcloud-admin-pass"` with an agenix secret (no `nextcloud-admin-pass` secret exists in `nix/modules/secrets/` yet).
     - Update `hostName` / `trusted_domains` from `nextcloud.local` to `well-of-mimir-2.fenrir-altered.ts.net` (and avoid conflicting with Homepage on `:80` / Vaultwarden on `:8443`).
     - Verify `package = pkgs.nextcloud30` vs current supported Nextcloud version in `nixos-25.11`.
   - Uncomment `inputs.self.modules.apps.nextcloud` in `nix/hosts/well-of-mimir-2/configuration.nix`, deploy, and update the Homepage link (`https://nextcloud.local`).

2. [ ] **Forgejo** (`http://well-of-mimir-2.fenrir-altered.ts.net:3000`) — *0 users (`DISABLE_REGISTRATION = true`)*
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

3. [ ] **Vaultwarden** (`https://well-of-mimir-2.fenrir-altered.ts.net:8443`) — *0 users (`SIGNUPS_ALLOWED = false`)*
   - Temporarily set `SIGNUPS_ALLOWED = true` in `nix/modules/apps/vaultwarden.nix` (or configure `ADMIN_TOKEN` via agenix), run `just remote-switch well-of-mimir-2`, create your account at `https://well-of-mimir-2.fenrir-altered.ts.net:8443`, then revert `SIGNUPS_ALLOWED = false` and redeploy.
   - Point Bitwarden desktop/browser/mobile clients at `https://well-of-mimir-2.fenrir-altered.ts.net:8443`.

4. [ ] **Home Assistant** (`http://well-of-mimir-2.fenrir-altered.ts.net:8123`) — *deployed & running on `:8123`; onboarding pending*
   - Complete the initial onboarding wizard in the Web UI (`http://well-of-mimir-2.fenrir-altered.ts.net:8123`).
   - Enable the built-in **Model Context Protocol Server** integration (`Settings → Devices & services → Add Integration → Model Context Protocol Server`) and generate a Long-Lived Access Token (`Profile → Security → Long-lived access tokens`) for Open WebUI / Hermes MCP wiring.

5. [ ] **God's Eye View** (`http://well-of-mimir-2.fenrir-altered.ts.net:4173`) — *works keyless; optional API keys pending*
   - Edit secrets with `just edit-secret gods-eye-view-secrets` (alias `just es gods-eye-view-secrets`) to add:
     - `GOOGLE_MAPS_API_KEY`: Photorealistic 3D Earth globe tiles
     - `CESIUM_ION_TOKEN`: High-resolution terrain, 3D buildings, and imagery
     - `OPENAI_API_KEY`: Real-time voice interaction via microphone button in dock
     - `AISSTREAM_API_KEY`: Live global maritime vessel & ship tracking
     - `OPENSKY_CLIENT_ID` / `OPENSKY_CLIENT_SECRET`: Real-time aircraft ADS-B tracking
   - Rekey (`just rekey-secrets` / `just rs`) and deploy (`just remote-switch well-of-mimir-2`).

---

## Already Set Up & Verified

- [x] **Open WebUI** (`http://well-of-mimir-2.fenrir-altered.ts.net:8080`) — *admin account created, local Vulkan Ollama & OpenRouter confirmed, `ENABLE_SIGNUP = "false"` live*
- [x] **Paperless-ngx** (`http://well-of-mimir-2.fenrir-altered.ts.net:28981`) — *verified working*
- [x] **Calibre-Web** (`http://galar.fenrir-altered.ts.net:8083`) — *admin profile updated, 74 books (10 Fiction + 64 Survival Codex Non-Fiction), `Classics` & `Preparedness` shelves populated*
- [x] **Jellyfin** (`http://galar.fenrir-altered.ts.net:8096`) — `StartupWizardCompleted: true`
- [x] **Immich** (`http://well-of-mimir-2.fenrir-altered.ts.net:2283`) — `isInitialized: true`, `isOnboarded: true`
- [x] **Hermes** (`http://well-of-mimir-2.fenrir-altered.ts.net:8642`) — active workspace/memories (`auth_required: false`)
- [x] **Ollama** (`well-of-mimir-2:11434`, internal) — `ollama-vulkan` (`0.40.21` from `nixpkgs-unstable`, Vulkan iGPU enabled, `66.0 GiB` Radeon 780M), models preloaded (`qwen4:35b-a3b`, `gemma4:e2b-it-qat`, `gemma4:e4b-it-qat`)
- [x] **Wikipedia (Kiwix)** (`http://well-of-mimir-2.fenrir-altered.ts.net:8084`) — `zroot/bulk` mounted at `/mnt/local/bulk`, `wikipedia_en_all_maxi_2026-08.zim` (~119 GB) downloaded and serving via `kiwix.service` (monthly `kiwix-update.timer` active)

---

## No Account Required (Stateless / Local Tooling)

- **Homepage** (`http://well-of-mimir-2.fenrir-altered.ts.net/` & `:8082`)
- **IT-Tools** (`http://well-of-mimir-2.fenrir-altered.ts.net:8400`)
- **ComfyUI** (`http://well-of-mimir-2.fenrir-altered.ts.net:8188`)
- **OpenRig** (`http://well-of-mimir-2.fenrir-altered.ts.net:3030`)
- **Firecrawl** (`http://well-of-mimir-2.fenrir-altered.ts.net:3002`, internal headless backend)

