# Tasks: 011-numtide-llm-agents-and-herdr

- [x] 1. Add `inputs.llm-agents` and remove superseded inputs (`claude-desktop-debian`, `openspec`, `qmd`, `pi`) in `flake.nix`
- [x] 2. Configure `https://cache.numtide.com` substituter and trusted key in `nix/modules/nixos/host-shared.nix`
- [x] 3. Cut over `claude-code`, `openspec`, `pi`, `qmd`, and `claude-desktop`, replace `gemini-cli` with `antigravity-cli`, and add `herdr`, `herdr-app`, `herdr-core` in `profile-development.nix`
- [x] 4. Update `docs/PACKAGE_LEDGER.md`, `openspec/specs/core-architecture.md`, and `openspec/specs/home-manager-profiles.md`
- [x] 5. Lock `llm-agents` in `flake.lock` and verify `just check` and host evaluations across `sleipnir`, `well-of-mimir-2`, and `galar`
