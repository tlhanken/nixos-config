# OpenSpec Specification: Home Manager & User Profiles

## Intent & Objectives
Define user environment standards, profile composition rules, and developer toolchain requirements to guarantee reproducible user environments across workstation and server targets.

## Profile Composition Rules
- **Base Environment**: All user configurations **MUST** import `home-shared.nix` for shell baseline settings, version control tools, and prompt defaults.
- **Role Isolation**: Tool sets **MUST** be split into focused profiles (`profile-development`, `profile-dev-server`, `profile-productivity`, `profile-art`, `profile-craft`, `profile-hermes`) rather than bundled into a monolithic configuration.

## Profile Requirements & Contracts

### 1. Shared Baseline (`home-shared.nix`)
- **MUST** configure Git defaults, `direnv` integration with `nix-direnv`, and Starship shell prompt across all hosts.

### 2. Development Profile (`profile-development.nix`)
- **Capability**: Comprehensive multi-language development environment.
- **Contract**:
  - **MUST** provide core runtimes (Node.js, Python 3, `uv`).
  - **MUST** include OpenSpec CLI (`openspec`) for AI agent workflow management.
  - **MUST** configure Jujutsu (`jj`) VCS aliases and VS Code extensions for Nix, Rust, and Python.
  - **MUST** provide AI coding tools (`claude-code`, `antigravity-cli`, `openspec`, `pi`, and Herdr (`herdr`, `herdr-app`, `herdr-core`) from `inputs.llm-agents`, alongside `code-cursor-fhs`, `antigravity-ide-fhs`, `lmstudio`, `unsloth-desktop` from `nixpkgs-unstable`, `openrig` from the Package Ledger, and `tmux`).

### 2b. Remote Dev Server Profile (`profile-dev-server.nix`)
- **Capability**: Headless-friendly server dev environment (used on `well-of-mimir-2`) without workstation GUI bloat.
- **Contract**:
  - **MUST** provide `antigravity-hub` (`2.x` from `inputs.llm-agents`), `antigravity-cli` (`agy`), `claude-code`, `openspec`, `pi`, Herdr, `openrig`, `nodejs`, `python3`, `uv`, `tmux`, `direnv`, `git-lfs`, and `jujutsu`.
  - **MUST** declaratively manage `systemd.user.services.antigravity-cli-daemon` (`agy remote-control serve`) with NixOS/HM `PATH` and `NIX_SSL_CERT_FILE` so updates flow automatically through `just update`.

### 3. Agent Integration Profile (`profile-hermes.nix`)
- **Capability**: Desktop launcher, native Electron GUI application, and runtime environment for the Hermes AI workspace agent with persistent wiki memory.
- **Contract**:
  - **MUST** configure `programs.hermes-agent` (`enable = true`, `desktop.enable = true`) to provide both CLI and native Electron desktop application.
  - **MUST** source `qmd` from `inputs.llm-agents`, while keeping `hermes-agent` on `inputs.hermes-agent` (`NousResearch/hermes-agent`) for module and Muninn Python ABI compatibility.
  - **MUST** import `inputs.muninn.homeManagerModules.default` and `inputs.hermes-agent.homeManagerModules.default` to declaratively select Muninn as the memory provider (`settings.memory.provider = "muninn"`).
  - **MUST** wire Muninn into `extraPythonPackages` for entry-point discovery across interactive shells and desktop sessions.
  - **MUST** keep Telegram polling disabled on workstation `sleipnir` (`settings.gateway.platforms.telegram.enabled = false` + `unset TELEGRAM_BOT_TOKEN TELEGRAM_ALLOWED_USERS`) so it never conflicts with `well-of-mimir-2`'s server gateway.
  - **MUST** point TTS at centralized local Kokoro-82M (`http://well-of-mimir-2.fenrir-altered.ts.net:8880/v1`, `af_heart`).
  - **MUST** provide desktop launchers and declarative configuration state without runtime edits to `~/.hermes/config.yaml`.

### 4. Custom Package & Desktop AI Maintenance
- Custom packages (`openrig.nix`, `hermes-mod.nix`) **MUST** use explicit dependency locking (e.g. `package-lock.json` injection) to ensure deterministic builds.
- `claude-desktop.nix` (imported by `profile-productivity.nix`) **MUST** consume `inputs.llm-agents.packages.<system>.claude-desktop`.
