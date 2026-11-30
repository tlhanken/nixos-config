# OpenSpec Change Proposal: 011-numtide-llm-agents-and-herdr

## Summary
Consolidate the fleet's AI CLI and desktop agent tooling onto `github:numtide/llm-agents.nix` (`inputs.llm-agents`) backed by Numtide's binary cache (`https://cache.numtide.com`), retire superseded per-tool flake inputs, and install the Herdr terminal/agent workspace suite (`herdr`, `herdr-app`, `herdr-core`) on workstation `sleipnir`.

## Motivation
1. **Single Daily-Updated AI Package Feed**: Previously, AI tools were split across separate per-tool flakes (`claude-desktop-debian`, `openspec`, `qmd`, `pi`) and mixed nixpkgs channels (`unstable.claude-code`, stable `pkgs.gemini-cli`). Consolidating onto `numtide/llm-agents.nix` reduces flake-input sprawl and keeps fast-moving AI tools updated daily via one input.
2. **Prebuilt Binary Substitutes**: Omitting `inputs.nixpkgs.follows` on `inputs.llm-agents` keeps evaluations aligned with Numtide's CI and enables binary substitution from `https://cache.numtide.com`, avoiding local Rust/Zig/Bun/Ghostty source builds.
3. **Herdr Agent Workspace Runtime**: Adding `herdr` (TUI), `herdr-app` (desktop GUI), and `herdr-core` (`hc` headless terminal runtime) to `profile-development.nix` equips `sleipnir` with persistent agent-native terminal multiplexing.

## Proposed Changes

### 1. Flake Input & Binary Cache (`flake.nix`, `nix/modules/nixos/host-shared.nix`)
- Add `inputs.llm-agents.url = "github:numtide/llm-agents.nix";` (without `nixpkgs.follows`).
- Remove superseded inputs: `claude-desktop-debian`, `openspec`, `qmd`, `pi`.
- Configure `https://cache.numtide.com` and `niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=` in `nix.settings` (`substituters` / `trusted-public-keys`) inside `nix/modules/nixos/host-shared.nix`.

### 2. AI Tool Cutover & Herdr Installation

| Tool | Previous Source | New Source (`inputs.llm-agents`) | Target Modules |
| :--- | :--- | :--- | :--- |
| `claude-code` | `unstable.claude-code` | `llmAgents.claude-code` | `profile-development.nix` |
| `antigravity-cli` | *(new; replaces `gemini-cli`)* | `llmAgents.antigravity-cli` | `profile-development.nix` |
| `openspec` | `inputs.openspec` | `llmAgents.openspec` | `profile-development.nix` |
| `pi` | `inputs.pi` | `llmAgents.pi` | `profile-development.nix`, `apps/openrig.nix` |
| `qmd` | `inputs.qmd` | `llmAgents.qmd` | `profile-hermes.nix`, `apps/hermes.nix` |
| `claude-desktop` | `inputs.claude-desktop-debian` | `llmAgents.claude-desktop` | `claude-desktop.nix` |
| `herdr`, `herdr-app`, `herdr-core` | *(new)* | `llmAgents.herdr`, `herdr-app`, `herdr-core` | `profile-development.nix` (`sleipnir`) |

### 3. Intentionally Retained Outside `llm-agents`
- **`hermes-agent` (`inputs.hermes-agent`)**: Kept on `NousResearch/hermes-agent` because both `profile-hermes.nix` and `apps/hermes.nix` import its `homeManagerModules.default` and `nixosModules.default` (not provided by `llm-agents.nix`), and `inputs.muninn` relies on `inputs.hermes-agent.follows = "hermes-agent"` for Python interpreter ABI alignment.
- **`code-cursor-fhs`, `antigravity-ide-fhs`, `lmstudio`**: Kept on `nixpkgs-unstable` via `profile-ai-unstable.nix` (not packaged as GUI FHS apps in `llm-agents.nix`).
- **`openrig`, `hermes-mod`**: Kept in `nix/packages/` under `docs/PACKAGE_LEDGER.md` (not in `llm-agents.nix`).
- **`nix-comfyui`, `ollama`, `open-webui`, `firecrawl`, `muninn`**: Unchanged.

### 4. Documentation & Specifications
- Update `docs/PACKAGE_LEDGER.md`, `openspec/specs/core-architecture.md`, and `openspec/specs/home-manager-profiles.md`.

## Verification Plan
1. `nix flake lock --update-input llm-agents` adds `llm-agents` and removes superseded inputs from `flake.lock`.
2. `just check` (`nix flake check`) passes cleanly.
3. `nix eval` succeeds for `sleipnir`, `well-of-mimir-2`, and `galar` `toplevel.drvPath`, confirms `https://cache.numtide.com` is in `substituters`, and confirms `claude-code`, `antigravity-cli`, `herdr`, `herdr-app`, `herdr-core`, `openspec`, `pi`, `qmd`, and `claude-desktop` resolve cleanly (and `gemini-cli` is disabled).

