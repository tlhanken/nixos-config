# OpenSpec Tasks: 016-paperless-ngx

- [x] 1. Create `nix/modules/apps/paperless.nix` enabling `services.paperless` on port `28981` with `/mnt/local/appdata/paperless`, local PostgreSQL, OCR, and Tailscale HTTP `PAPERLESS_URL` / `PAPERLESS_CSRF_TRUSTED_ORIGINS`.
- [x] 2. Import `inputs.self.modules.apps.paperless` in `nix/hosts/well-of-mimir-2/configuration.nix`.
- [x] 3. Register **Paperless-ngx** under `"Tools"` in `nix/modules/apps/homepage.nix`.
- [x] 4. Create OpenSpec change `016-paperless-ngx` (`proposal.md`, `tasks.md`) and update `openspec/specs/apps-and-services.md`.
- [x] 5. Verify `well-of-mimir-2` evaluation and `just check` (`nix flake check`).
