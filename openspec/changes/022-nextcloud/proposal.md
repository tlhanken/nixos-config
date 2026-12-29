# OpenSpec Change Proposal: 022-nextcloud

**Status**: `CONFIGURED` (awaiting user creation of `nextcloud-admin-pass.age` secret and deploy)

## Summary
Enable Nextcloud (`pkgs.nextcloud33`) on `well-of-mimir-2` at `https://well-of-mimir-2.fenrir-altered.ts.net` (port `443` only, reusing Tailscale TLS certificates managed by `tailscale-cert-renew`), backed by local PostgreSQL and Redis, with admin password managed via agenix (`nextcloud-admin-pass.age`).

## Motivation
- The previous `nix/modules/apps/nextcloud.nix` was disabled and stale: it pinned `pkgs.nextcloud30` (unavailable in current `nixos-25.11`), referenced a nonexistent `/run/secrets/nextcloud-admin-pass`, used `nextcloud.local`, and would have conflicted with Homepage on HTTP port `80` via nginx `forceSSL`.

## Implemented Changes
1. **Nextcloud Module (`nix/modules/apps/nextcloud.nix`)**:
   - Upgraded package from `pkgs.nextcloud30` to `pkgs.nextcloud33` (`33.0.6`).
   - Configured `hostName` and `trusted_domains` for `well-of-mimir-2.fenrir-altered.ts.net`, `well-of-mimir-2`, Tailscale IP, and `localhost`, with `trusted_proxies = [ "127.0.0.1" "::1" ]` and `overwriteprotocol = "https"`.
   - Enabled `database.createLocally = true` (PostgreSQL), `configureRedis = true`, and `maxUploadSize = "10G"`.
   - Wired `adminpassFile` to agenix secret `nextcloud-admin-pass` (falling back to `/run/agenix/nextcloud-admin-pass` before the `.age` file exists so flake evaluation stays green).
   - Overrode `services.nginx.virtualHosts."well-of-mimir-2.fenrir-altered.ts.net"` to bind HTTPS `:443` only (`onlySSL = true`, `forceSSL = lib.mkForce false`) using `/var/lib/nginx/certs/well-of-mimir-2.fenrir-altered.ts.net.{crt,key}` so HTTP `:80` remains dedicated to Homepage.
2. **Host, Dashboard & Secrets (`nix/hosts/well-of-mimir-2/configuration.nix`, `nix/modules/apps/homepage.nix`, `nix/modules/secrets/`)**:
   - Enabled `inputs.self.modules.apps.nextcloud` on `well-of-mimir-2`.
   - Updated Homepage Nextcloud link from `https://nextcloud.local` to `https://well-of-mimir-2.fenrir-altered.ts.net`.
   - Registered `encrypted/nextcloud-admin-pass.age` in `secrets.nix` and conditionally exposed it in `mod.nix` with owner `nextcloud` and mode `0400`.
3. **Specs & Checklist (`openspec/specs/apps-and-services.md`, `docs/SERVICE_SETUP_TODO.md`)**:
   - Added Nextcloud contract to `openspec/specs/apps-and-services.md`.
   - Updated `docs/SERVICE_SETUP_TODO.md` with exact user-led secret creation and deploy steps.

## Verification Plan
1. Run `just check` (`nix flake check`) to verify clean evaluation.
2. User creates `nextcloud-admin-pass.age` via `just edit-secret nextcloud-admin-pass` and runs `just rekey-secrets`.
3. Deploy via `just remote-switch well-of-mimir-2` and verify `https://well-of-mimir-2.fenrir-altered.ts.net` serves Nextcloud while `http://well-of-mimir-2.fenrir-altered.ts.net/` continues serving Homepage.
