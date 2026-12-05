# OpenSpec Tasks: 014-firecrawl-declarative-updates

- [x] 1. Pin all 5 Firecrawl container images by `@sha256:` digest in `nix/modules/apps/firecrawl.nix`.
- [x] 2. Create `scripts/update-firecrawl.sh` using `skopeo inspect` (`linux/amd64`) and verify live digest population and idempotency.
- [x] 3. Wire `update-firecrawl` (`just ufc`) into `justfile` and `scripts/update-apps.sh`.
- [x] 4. Register `firecrawl` in `docs/PACKAGE_LEDGER.md` and update `openspec/specs/apps-and-services.md`.
- [x] 5. Verify `well-of-mimir-2` Firecrawl compose evaluation, `just --list`, and `just check` (`nix flake check`).

