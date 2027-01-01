---
name: nixos-fleet-patterns
description: Hard-won NixOS, nginx, agenix, OCI container, and Home Manager pitfalls specific to this fleet (well-of-mimir-2, galar, sleipnir). Read before adding or modifying server apps, secrets, or user daemons.
---

# NixOS Fleet Patterns & Gotchas

Lessons learned deploying services in this repo:

1. **Shared agenix secrets (`nix/modules/secrets/mod.nix`)**
   - `mod.nix` is imported on **every** host. Any secret with a service-specific `owner`/`group` (e.g. `nextcloud`, `tlhanken` for `code-server`) **must** be guarded with `config.services.<svc>.enable && builtins.pathExists ...` or activation fails with `chown: invalid user` on other hosts.
   - `EnvironmentFile` secrets must use `KEY=VALUE` format (never paste a bare password without `KEY=`).

2. **Nginx behind non-default HTTPS ports + `gixy` + HSTS**
   - NixOS appends `include ...nginx-recommended-proxy_set_header-headers.conf` **after** `extraConfig`, overwriting `Host` with portless `$host`. When an app (like `code-server`) checks WebSocket `Origin` against `Host:port`, set `recommendedProxySettings = false;` on that location and explicitly declare `Host <domain>:<port>` (never `$http_host`, which `gixy` rejects as `host_spoofing`).
   - Nextcloud emits `Strict-Transport-Security` with 180-day `max-age` by default, which applies to **all ports** on a hostname and breaks plain-HTTP services (`:8080`, `:8082`, `:2283`, etc.). Always keep `services.nextcloud.nginx.hstsMaxAge = 1;` (minimum valid positive int).

3. **Tailscale-only Docker / `oci-containers`**
   - Never pass `--restart=...` in `extraOptions` (NixOS passes `--rm` and manages restarts via systemd; Docker exits `125`).
   - Docker `0.0.0.0:port` publishing bypasses NixOS `INPUT` firewall rules via `DOCKER-USER`. Bind containers to `127.0.0.1:<port>` and `<tailscaleIp>:<port>` with `after = [ "tailscaled.service" ]; wants = [ "tailscaled.service" ];`.

4. **Declarative Home Manager user daemons & `PATH`**
   - Avoid imperative `*-daemon start` unit files that hardcode `/nix/store/...` paths and omit `PATH`. Declare `systemd.user.services.<name>` in Home Manager referencing `${pkg}/bin/...` with explicit `PATH` (`/etc/profiles/per-user/<user>/bin:/run/current-system/sw/bin:...`) and `NIX_SSL_CERT_FILE`.

5. **Bulk data vs. ZFS snapshots**
   - Store large reproducible/downloadable data (Kiwix ZIMs, PMTiles maps, Kolibri channel content) under non-snapshotted `/mnt/local/bulk/` (`zroot/bulk`). Keep DBs/state under `/mnt/local/appdata/`.
   - Never put automatic update timers on bulk datasets unless explicitly requested — use manual `just <svc>-update` recipes.

6. **Homepage (`nix/modules/apps/homepage.nix`)**
   - Glances GPU metrics are service cards (`services.yaml`), not top-bar `resources` widgets. Use the exact `gpu_id` returned by `/api/4/gpu` (e.g. `gpu:amd0` on `well-of-mimir-2`). Intel `i915` on `galar` returns `[]`.
   - `galar`'s media dataset (`zvault/media`) reports at `/mnt/media` in `df -kPT`, not `/mnt/local/media`.
