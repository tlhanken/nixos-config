# OpenSpec Tasks: 018-calibre-web-books

- [x] 1. Create `nix/modules/apps/calibre-web.nix` with `services.calibre-web` on port `8083`, `calibre-library-init.service`, tmpfiles rules for `/mnt/local/media/Books/{Calibre,Inbox}`, and `calibre-ingest` CLI helper.
- [x] 2. Import `inputs.self.modules.apps.calibre-web` in `nix/hosts/galar/configuration.nix` and add `calibre-ingest` recipe to `justfile`.
- [x] 3. Register **Calibre-Web** on `nix/modules/apps/homepage.nix` and document the contract in `openspec/specs/apps-and-services.md`.
- [x] 4. Validate with `just check` (`nix flake check`).
