# OpenSpec Change Proposal: 016-paperless-ngx

**Status**: `IMPLEMENTED`

## Summary
Deploy **Paperless-ngx** (`2.19.6`, native `nixpkgs` `services.paperless`) on `well-of-mimir-2` with persistent storage under `/mnt/local/appdata/paperless`, local PostgreSQL and dedicated Redis, public document consumption directory with recursive subfolder tagging, Tailscale HTTP origin settings, and a Fleet Dashboard entry in `homepage.nix`.

## Motivation
- Centralize document archiving, full-text indexing, and OCR on `well-of-mimir-2` alongside existing home server tools (Forgejo, Vaultwarden, Immich).
- Keep all application state, media, and drop-in consumption files on the persistent ZFS `/mnt/local/appdata` dataset (`com.sun:auto-snapshot = true`).
- Use the existing native NixOS `services.paperless` module (`2.19.6` in `nixos-25.11`), requiring no out-of-flake pins.

## Implemented Changes
1. **Paperless-ngx Service Module (`nix/modules/apps/paperless.nix`)**:
   - Enables `services.paperless` listening on `0.0.0.0:28981` with TCP port `28981` opened in the firewall.
   - Configures `dataDir = "/mnt/local/appdata/paperless"`, `mediaDir = "/mnt/local/appdata/paperless/media"`, `consumptionDir = "/mnt/local/appdata/paperless/consume"`, and `consumptionDirIsPublic = true`.
   - Enables `database.createLocally = true` (shares the host PostgreSQL instance cleanly alongside Immich) and uses the module's dedicated `redis-paperless` socket.
   - Sets `PAPERLESS_URL` and `PAPERLESS_CSRF_TRUSTED_ORIGINS` for HTTP access via Tailscale MagicDNS/IP and localhost, default English OCR (leaving `PAPERLESS_OCR_LANGUAGE` unset to stay on `cache.nixos.org` prebuilt `tesseract5`/`ocrmypdf`), `continue_on_soft_render_error = true`, and recursive consumption with `PAPERLESS_CONSUMER_SUBDIRS_AS_TAGS = true`.
2. **Host Integration (`nix/hosts/well-of-mimir-2/configuration.nix`)**:
   - Imports `inputs.self.modules.apps.paperless`.
3. **Fleet Dashboard & OpenSpec Sync (`nix/modules/apps/homepage.nix`, `openspec/specs/apps-and-services.md`)**:
   - Registers **Paperless-ngx** under the `"Tools"` group in `homepage.nix` pointing to `http://well-of-mimir-2.fenrir-altered.ts.net:28981`.
   - Updates `openspec/specs/apps-and-services.md` with the `paperless.nix` contract and Homepage dashboard list.

## Verification Plan
1. Evaluate `nixosConfigurations.well-of-mimir-2` and verify `services.paperless` options, PostgreSQL databases (`paperless`, `immich`), Redis servers (`paperless`, `immich`), firewall port `28981`, and `PAPERLESS_URL`.
2. Run `just check` (`nix flake check`) cleanly.
