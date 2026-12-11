# OpenSpec Change Proposal: 017-home-assistant

**Status**: `IMPLEMENTED`

## Summary
Deploy native **Home Assistant** (`services.home-assistant`) on `well-of-mimir-2` with persistent state under `/mnt/local/appdata/home-assistant`, UI-editable configuration (`configWritable = true`), built-in `mcp_server` integration enabled for future Open WebUI / Hermes MCP tool wiring, HTTP port `8123` open over Tailscale, and a Fleet Dashboard entry in `homepage.nix`.

## Motivation
- Centralize smart home automation on `well-of-mimir-2` alongside existing self-hosted services.
- Keep Home Assistant native to NixOS for minimal overhead and direct LAN discovery while keeping `configWritable = true` so UI integrations and dashboards remain editable.
- Pre-enable `mcp_server` so Home Assistant exposes `/api/mcp` once onboarding is completed.

## Implemented Changes
1. **Home Assistant Module (`nix/modules/apps/home-assistant.nix`)**:
   - Enables `services.home-assistant` with `configDir = "/mnt/local/appdata/home-assistant"`, `configWritable = true`, and `openFirewall = true` (`8123`).
   - Enables `extraComponents = [ "default_config" "met" "esphome" "mcp_server" ]`.
   - Configures HTTP listener (`0.0.0.0` / `::`, port `8123`, loopback trusted proxies) and orders startup after `zfs-mount.service`.
2. **Host Integration (`nix/hosts/well-of-mimir-2/configuration.nix`)**:
   - Imports `inputs.self.modules.apps.home-assistant`.
3. **Fleet Dashboard & OpenSpec Sync (`nix/modules/apps/homepage.nix`, `openspec/specs/apps-and-services.md`)**:
   - Registers **Home Assistant** under `"Tools"` in `homepage.nix` pointing to `http://well-of-mimir-2.fenrir-altered.ts.net:8123`.
   - Updates `openspec/specs/apps-and-services.md` with the `home-assistant.nix` contract.

## Verification Plan
1. Run `just check` (`nix flake check`) and verify `nixosConfigurations.well-of-mimir-2` builds cleanly.
2. Verify `services.home-assistant.enable == true`, `configDir == "/mnt/local/appdata/home-assistant"`, and TCP port `8123` in firewall rules.
