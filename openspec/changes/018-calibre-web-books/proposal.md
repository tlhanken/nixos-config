# OpenSpec Change Proposal: 018-calibre-web-books

**Status**: `IMPLEMENTED`

## Summary
Deploy native **Calibre-Web** (`services.calibre-web`) on **`galar`** (`http://galar.fenrir-altered.ts.net:8083`) so the e-book library remains local on `/mnt/local/media/Books` (`zvault/media`) without SQLite-over-NFS locking risks, paired with automatic `metadata.db` initialization, a manual `calibre-ingest` CLI helper (plus `just calibre-ingest`), and a Fleet Dashboard entry in `well-of-mimir-2`'s `homepage.nix`.

## Motivation
- Existing book files reside on `galar` at `/mnt/local/media/Books/Books`, alongside `/mnt/local/media/Books/Audiobooks`.
- Calibre-Web reads and writes a SQLite `metadata.db` inside the Calibre library directory; running Calibre-Web locally on `galar` avoids SQLite-over-NFS hazards while matching Jellyfin's media-host placement.
- Keeping Calibre-Web state (`app.db`) under `/mnt/local/appdata/calibre-web` preserves ZFS snapshots for app metadata while keeping bulk library files under `/mnt/local/media/Books/Calibre`.

## Implemented Changes
1. **Calibre-Web Module (`nix/modules/apps/calibre-web.nix`)**:
   - Enables `services.calibre-web` listening on `0.0.0.0:8083` (`openFirewall = true`) with `dataDir = "/mnt/local/appdata/calibre-web"`.
   - Sets `calibreLibrary = "/mnt/local/media/Books/Calibre"` with `enableBookUploading`, `enableBookConversion` (`calibre`), and `enableKepubify`.
   - Adds `calibre-library-init.service` (`calibredb list` before `calibre-web.service`) so `metadata.db` is initialized automatically on fresh setups.
   - Provides `calibre-ingest` CLI helper to safely stop `calibre-web.service`, import e-books from `/mnt/local/media/Books/Inbox` (or a specified directory) via `calibredb add`, and restart `calibre-web.service`.
2. **Host & Automation Integration (`nix/hosts/galar/configuration.nix`, `justfile`)**:
   - Imports `inputs.self.modules.apps.calibre-web` on `galar`.
   - Adds `just calibre-ingest` recipe to trigger remote ingest over Tailscale.
3. **Fleet Dashboard & OpenSpec Sync (`nix/modules/apps/homepage.nix`, `openspec/specs/apps-and-services.md`)**:
   - Registers **Calibre-Web** under `"Media"` in `homepage.nix` pointing to `http://galar.fenrir-altered.ts.net:8083`.
   - Updates `openspec/specs/apps-and-services.md` with the `calibre-web.nix` contract.

## Verification Plan
1. Run `just check` (`nix flake check`) and verify `nixosConfigurations.galar` builds cleanly.
2. Verify `services.calibre-web.enable == true`, `calibreLibrary == "/mnt/local/media/Books/Calibre"`, `calibre-library-init.service`, and TCP port `8083` in firewall rules.
