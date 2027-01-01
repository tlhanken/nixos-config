# AGENTS.md

This file provides guidance to AI coding agents (Hermes, Claude, Antigravity, etc.) when working with code in this repository.

## Overview

This is a NixOS configuration repository for multiple home devices using the **Blueprint** framework from numtide. Blueprint provides a flake-based architecture that auto-discovers hosts and modules from directory structure. All Nix configuration lives under the `nix/` directory (set via `prefix = "nix/"` in `flake.nix`).

## Agent Workflow & OpenSpec Standard

**OpenSpec** (`@fission-ai/openspec`) is enabled and set as the **default specification and change management workflow** for Antigravity and all AI coding agents working in this repository.

- **Specs & Configuration**: System specifications live under `openspec/specs/` and configuration lives in `openspec/config.yaml`.
- **Change Proposals**: Multi-step or non-trivial architectural and feature changes should be drafted as change proposals under `openspec/changes/`.
- **Validation**: All changes proposed or applied by agents must pass `just check` (`nix flake check`) cleanly before completion.
- **Package Ledger Maintenance**: Any out-of-flake or custom package requiring fixed hashes MUST be registered in `docs/PACKAGE_LEDGER.md` with an automated update script under `scripts/update-<pkg>.sh` and a corresponding recipe in `justfile`. Agents must NEVER introduce untracked hardpins.


## Common Commands

### Just (Preferred)

A `justfile` at the repo root wraps all common workflows. Run `just` (no args) to list available recipes.

```bash
just check          # Run nix flake check
just show           # Run nix flake show
just metadata       # Display flake metadata

just build          # Build current host config
just test           # Test current host (volatile, no persistence)
just switch         # Switch current host to new config

just update         # Update all flake inputs AND out-of-flake ledger apps
just update-flake   # Update only flake inputs in flake.lock (alias: uf)
just update-apps    # Update only out-of-flake ledger apps (alias: ua)

just remote-switch <host>             # Deploy to remote host via Tailscale
just remote-test <host>               # Test on remote host (volatile, reboot reverts)
just install <ip> <config> <host>     # Install NixOS on new host with nixos-anywhere

just rekey-secrets  # Rekey all agenix secrets (alias: rs)
just edit-secret <SECRET>  # Edit a specific secret file (alias: es)
```

### Manual Commands

```bash
# Build/test/switch specific host
nh os build .#nixosConfigurations.galar
nh os test  .#nixosConfigurations.sleipnir
nh os switch .#nixosConfigurations.sleipnir

# Deploy remotely (nixos-rebuild)
nixos-rebuild switch --flake .#<host> --target-host root@<host>.fenrir-altered.ts.net

# Install NixOS on new machine
nixos-anywhere root@<ip> -f .#<config> --generate-hardware-config nixos-facter ./nix/hosts/<host>/facter.json
```

### Flake Management

```bash
nix flake update                        # Update all inputs
nix flake lock --update-input nixpkgs  # Update a specific input
```

### Development

```bash
nix develop   # Enter dev shell (direnv auto-loads via .envrc)
```

## Architecture

### Blueprint Framework

The `flake.nix` delegates all configuration to Blueprint with a `nix/` prefix:

```nix
outputs = inputs:
  inputs.blueprint {
    inherit inputs;
    prefix = "nix/";
    systems = ["x86_64-linux"];
  };
```

Blueprint **auto-discovers** hosts and modules from the `nix/hosts/` and `nix/modules/` directories. Modules are exposed as `inputs.self.modules.<category>.<name>` and home-manager configs as `inputs.self.homeModules.<name>`.

Prefer `inputs.self.*` in host and user configs (not `flake.*`); both can work in Blueprint eval, but `inputs.self` matches flake input docs and copy-paste from guides.

### Directory Structure

```
├── flake.nix                       # Minimal flake delegating to Blueprint
├── justfile                        # Common task recipes
├── docs/                           # Documentation
└── nix/
    ├── devshell.nix / devshells/   # Dev shell definitions
    ├── formatter.nix               # Code formatter config
    ├── guides/                     # Setup and migration guides
    ├── lib/                        # Shared Nix library helpers
    ├── local/                      # Local-only (gitignored) overrides
    ├── hosts/                      # Per-machine configurations
    │   ├── sleipnir/               # Primary workstation
    │   │   ├── configuration.nix
    │   │   ├── disk-config.nix     # Disko disk layout
    │   │   ├── facter.json         # nixos-facter hardware report
    │   │   └── users/              # Per-user home-manager configs
    │   └── galar/                  # Media/server host
    │       ├── configuration.nix
    │       ├── disk-config.nix
    │       ├── facter.json
    │       └── users/
    └── modules/                    # Reusable NixOS/HM modules
        ├── apps/                   # Optional apps (Jellyfin, Minecraft, Ollama, Rust, Steam)
        ├── bootstrap/              # Base system setup
        ├── bootstrapinstall/       # Bootloader, locale, tailscale, ZFS options
        ├── common/                 # Shared system config + mounts + utilities
        ├── desktop/                # Cinnamon, X11, networking, sound
        ├── home/                   # Home-manager modules and user profiles
        ├── nixos/                  # Shared NixOS host config (host-shared.nix)
        └── secrets/                # agenix secret definitions and encrypted files
```

### Module Import Pattern

Hosts import modules using Blueprint's auto-generated namespaces:

```nix
imports = [
  inputs.self.modules.bootstrap.bootstrap
  inputs.self.modules.bootstrapinstall.install
  inputs.self.modules.desktop.desktop
  inputs.self.modules.common.common
  inputs.self.modules.nixos.host-shared  # shared baseline; bootstrap is install-only
  ./hardware-configuration.nix
];
```

User configurations import home-manager modules:

```nix
imports = [
  inputs.self.homeModules.home-shared
  inputs.self.homeModules.profile-development
];
```

### Key Module Details

| Module | Path | Purpose |
|--------|------|---------|
| `bootstrap` | `modules/bootstrap/` | Install-time essentials only (curl, git, flakes) |
| `nixos/host-shared` | `modules/nixos/host-shared.nix` | Shared host baseline: Nix caches, nh, SSH, GRUB/ZFS |
| `bootstrapinstall` | `modules/bootstrapinstall/` | ZFS boot, locale, tailscale, bootloader |
| `common` | `modules/common/` | Docker, auto-upgrade, mounts, ZFS services |
| `common/mounts` | `modules/common/mounts.nix` | Cross-host NFS and bind mount configuration |
| `desktop` | `modules/desktop/` | Cinnamon, X11, sound |
| `apps/*` | `modules/apps/` | Optional per-host applications |
| `home/home-shared` | `modules/home/home-shared.nix` | Shared HM baseline (git, direnv, starship) |
| `home/profile-*` | `modules/home/` | User profiles: art, craft, dev-server, development, hermes, productivity |
| `secrets` | `modules/secrets/` | agenix secret files and key definitions |

### Secrets Management (agenix)

Secrets are encrypted with agenix and stored in `nix/modules/secrets/secret_files/encrypted/`. Keys are defined in `nix/modules/secrets/keys.nix`.

```bash
# Edit a secret
just edit-secret <name>   # e.g. just edit-secret tailscale-key

# After adding/changing keys, rekey all secrets
just rekey-secrets
```

#### Secret Key Inventory (Variable Names Only)

| Secret File (`encrypted/*.age`) | Managed Keys (Environment Variables) |
|---|---|
| `ai-api-keys.age` | `OPENROUTER_API_KEY`, `OPENAI_API_KEY`, `WEBUI_SECRET_KEY`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_ALLOWED_USERS` |
| `github-token.age` | `GITHUB_TOKEN` |
| `code-server-env.age` | `PASSWORD` (for `code-server` on `well-of-mimir-2:8445`) |
| `gods-eye-view-secrets.age` | `GOOGLE_MAPS_API_KEY`, `CESIUM_ION_TOKEN`, `OPENAI_API_KEY`, `AISSTREAM_API_KEY`, `OPENSKY_CLIENT_ID`, `OPENSKY_CLIENT_SECRET` |
| `nextcloud-admin-pass.age` | *(plaintext password, no `KEY=` prefix — for Nextcloud `admin` user)* |
| `tailscale_key.age` | `TAILSCALE_AUTH_KEY` |

#### AI Agent Secret Handling Policy (Mandatory)
1. **No Direct Secret Editing**: AI agents must **NEVER** attempt to decrypt or edit `.age` secret files directly. Decryption and editing of encrypted secret files is strictly reserved for the user.
2. **Zero Secret Exposure**: AI agents must **NEVER** ask for, accept, print, or log real secret values in the response window or command output.
3. **User-Led Workflow**: When a new secret is required:
   - The AI configures the `.nix` code to reference the environment variable or `EnvironmentFile`.
   - The AI provides the user with the exact variable name and a terminal command to generate any random keys (e.g. `openssl rand -hex 32`).
   - The user runs `just edit-secret <name>` in their own terminal to insert the secret and runs `just rekey-secrets` when ready.

### Adding New Hosts

1. Create `nix/hosts/<hostname>/configuration.nix`:
   - Set `networking.hostName` and `networking.hostId`
   - Import desired modules via `inputs.self.modules.*`
2. Generate hardware report: `nixos-anywhere ... --generate-hardware-config nixos-facter ./nix/hosts/<hostname>/facter.json`
3. Create disk layout: `nix/hosts/<hostname>/disk-config.nix` (Disko)
4. Create user configs in `nix/hosts/<hostname>/users/` if using home-manager
5. Blueprint auto-discovers the new host — no `flake.nix` changes needed
6. Install: `just install <ip> <config> <hostname>`
7. Test: `just test .#nixosConfigurations.<hostname>`

### Creating New Modules

1. Create module file in appropriate `nix/modules/<category>/` directory
2. Use standard NixOS module structure: `{ pkgs, lib, config, ... }: { ... }`
3. Import in host config via `inputs.self.modules.<category>.<filename-without-.nix>`
4. For custom options, use `options` + `config` pattern (see `bootstrapinstall/bootloader.nix`)

### Documentation and Guides

All setup guides, migration guides, and other documentation go in `nix/guides/`.

**AI-Generated Content**: All AI-generated guides MUST include the following disclaimer at the very top:

```markdown
> **⚠️ AI-Generated Content Disclaimer**
>
> This guide was generated with the assistance of artificial intelligence. While efforts have been made to ensure accuracy, please review all commands and configurations carefully before applying them to your system. Always maintain proper backups and verify information against official documentation.
```

## Configuration Details

### Nix Settings

- Flakes and nix-command enabled by default
- Binary caches: `nix-community.cachix.org`
- Auto-optimise store enabled
- `nh` (NixOS Helper) configured with 7-day cleanup keeping last 5 generations
- Nixpkgs channel: `nixos-25.11` (stable), with `nixos-unstable` available as overlay source

### System Features

- **ZFS**: Configured with custom `customBoot.enable` option for ZFS root support
- **Disko**: Declarative disk partitioning used for all hosts
- **nixos-facter**: Hardware detection via `facter.json` (replaces `hardware-configuration.nix`)
- **Home-manager**: Integrated for per-user package management and dotfiles, with profile system
- **Desktop**: Cinnamon desktop environment with X11 (sleipnir only)
- **Tailscale**: Configured via `bootstrapinstall/tailscale.nix`, used for remote access
- **Auto-updates**: System auto-upgrade enabled (see `modules/common/`)
- **Development tools**: Git, direnv, starship prompt via home-manager (`profile-development`)
- **Secrets**: agenix for encrypted secrets at rest

### Password Management

User passwords are stored as hashed strings. Generate a hash from a password with:

```bash
mkpasswd -m sha-512
```

### Host ID Generation

Required for ZFS. Generate with:

```bash
head -c 8 /etc/machine-id
```
