# OpenSpec Change Proposal: 014-firecrawl-declarative-updates

**Status**: `IMPLEMENTED`

## Summary
Pin all 5 Firecrawl Docker Compose container images by immutable `@sha256:` OCI digest in `nix/modules/apps/firecrawl.nix` and automate digest refreshes via `scripts/update-firecrawl.sh`, wired into `just update-firecrawl` (`just ufc`), `just update-apps` (`just ua`), `just update`, and `docs/PACKAGE_LEDGER.md`.

## Motivation
Previously, `nix/modules/apps/firecrawl.nix` used mutable floating tags (`ghcr.io/firecrawl/firecrawl:latest`, `ghcr.io/firecrawl/playwright-service:latest`, `ghcr.io/firecrawl/nuq-postgres:latest`, `redis:alpine`, `rabbitmq:3-management`) and ran `docker-compose up` without pulling. As a result, Firecrawl bypassed `just update` completely: once images were pulled on `well-of-mimir-2`, they remained frozen across `just update` and `just remote-switch well-of-mimir-2`.

## Proposed Changes
1. **`nix/modules/apps/firecrawl.nix`**:
   - Define a canonical `images` attrset using explicit registry prefixes (`ghcr.io/...`, `docker.io/library/...`) and `@sha256:<digest>` pins for `linux/amd64`.
   - Reference `images.*` inside `composeConfig.services.<name>.image` so any digest bump updates `firecrawl-compose.json` in `/nix/store` and triggers systemd + `docker-compose` to pull and recreate changed containers on `just remote-switch well-of-mimir-2`.
2. **`scripts/update-firecrawl.sh`**:
   - Inspect upstream `linux/amd64` digests for all 5 images via `skopeo inspect --no-creds --override-os linux --override-arch amd64 --format '{{.Digest}}'` (automatically entering `nix shell nixpkgs#skopeo` if `skopeo` is not on `PATH`).
   - Update changed digests in place inside `nix/modules/apps/firecrawl.nix`.
3. **`justfile` & `scripts/update-apps.sh`**:
   - Expose `just update-firecrawl` (alias `just ufc`) and invoke `update-firecrawl.sh` from `scripts/update-apps.sh` so `just update` covers Firecrawl alongside flake inputs and other ledger apps.
4. **Ledger & OpenSpec Sync**:
   - Register `firecrawl` in `docs/PACKAGE_LEDGER.md`.
   - Add the immutable OCI digest & automated update contract to `openspec/specs/apps-and-services.md`.

## Verification Plan
1. Run `./scripts/update-firecrawl.sh` twice to verify live digest resolution and idempotency.
2. Evaluate `well-of-mimir-2` (`firecrawl.service`) and confirm all 5 `@sha256:` image pins appear in the generated `firecrawl-compose.json`.
3. Run `just --list` and `just check` (`nix flake check`) cleanly.

