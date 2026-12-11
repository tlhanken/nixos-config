# OpenSpec Tasks: 017-home-assistant

- [x] 1. Create `nix/modules/apps/home-assistant.nix` enabling native `services.home-assistant` on port `8123` with `/mnt/local/appdata/home-assistant`, `configWritable = true`, and `mcp_server` component.
- [x] 2. Import `inputs.self.modules.apps.home-assistant` in `nix/hosts/well-of-mimir-2/configuration.nix`.
- [x] 3. Register **Home Assistant** on `nix/modules/apps/homepage.nix` and document the contract in `openspec/specs/apps-and-services.md`.
- [x] 4. Validate with `just check` (`nix flake check`).
