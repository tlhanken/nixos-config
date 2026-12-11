# OpenSpec Specification: Fleet Networking & Storage Contracts

## Intent & Objectives
Establish centralized network resolution and declarative cross-device dataset sharing, ensuring seamless file access between hosts without hardcoded IP addresses or ad-hoc mount scripts.

## Networking Invariants
- **Single Source of Truth**: All host IP addresses and network topology parameters **MUST** be defined in `nix/lib/network.nix`.
- **No Hardcoded IPs**: Modules and configuration files **MUST NOT** contain hardcoded Tailscale or LAN IP addresses; all references MUST import from `lib/network.nix`.
- **Mesh Transport**: Fleet devices **MUST** interconnect via Tailscale Mesh VPN (`100.64.0.0/10` subnet) under the `fenrir-altered.ts.net` domain.
- **Taildrop Transfers**: Taildrop (`services.tailscale.disableTaildrop = false`) **MUST** remain enabled, and hosts opting into `services.tailscale_user.taildrop` **MUST** grant `--operator` access to the configured user and run `tailscale-taildrop` (`tailscale file get --loop --conflict=rename`) to deliver incoming files into a dedicated target directory (`/home/<user>/Taildrop` by default).

## Storage & Mount Contract (`my.mounts.*`)

### Option Interface Contract
The `my.mounts` framework provides a unified option schema for cross-host dataset management:
- `enable` (bool): Master toggle to mount the dataset on the local machine.
- `mode` ("local" | "remote"):
  - `"local"`: Designates the host as the physical storage owner.
  - `"remote"`: Mounts the dataset from the physical owner via NFS over Tailscale.
- `localPath` (string): Absolute local directory path when `mode = "local"`.
- `writable` (bool): Determines if remote NFS clients receive read-write or read-only access (default: read-only).
- `exportNfs` (bool): Toggles NFS server export rules for the dataset on the host owner.

### Standard Datasets & Ownership Invariants
1. **Media Dataset (`my.mounts.media`)**:
   - Physical Owner: `galar` (`/mnt/local/media`).
   - Consumer Hosts: `sleipnir`, `well-of-mimir-2`.
2. **Vault Dataset (`my.mounts.vault`)**:
   - Physical Owner: `well-of-mimir-2` (`/mnt/local/vault`).
   - Consumer Hosts: `sleipnir`, `galar`.
3. **AI Dataset (`my.mounts.ai`)**:
   - Physical Owner: `well-of-mimir-2` (`/mnt/local/ai`).
   - Purpose: Stores shared model weights and training datasets.
4. **Hermes Workspace (`my.mounts.hermes`)**:
   - Physical Owner: `well-of-mimir-2` (`/mnt/local/appdata/hermes`).
   - Consumer Host: `sleipnir` (exported via NFS for live remote editing).
5. **Immich External Photos (`my.mounts.photos`)**:
   - Physical Owner: `well-of-mimir-2` (`/mnt/local/photos/tlhanken`, exposed at `/mnt/photos`).
   - Consumer Host: `sleipnir` (exported via NFS with `all_squash` to `1000:100` for writable external library management).

### NFS Security & Access Rules
- NFS exports **MUST** restrict client access strictly to designated Tailscale IPs specified in `lib/network.nix`.
- Mount operations **MUST NOT** block system boot if a remote storage server is temporarily unreachable.

## ZFS Dataset Snapshot Contracts

Fleet hosts running ZFS enable automated snapshots via `services.zfs.autoSnapshot` in `nixos/host-shared.nix`. To avoid disk exhaustion from high-churn binary files while guaranteeing point-in-time recovery for critical state, datasets **MUST** adhere to the following snapshot policies:

### 1. Opt-Out Datasets (`com.sun:auto-snapshot = false`)
- **Deterministic Stores (`/nix`)**: Nix derivations are reproducible from source flakes. Auto-snapshots **MUST NOT** be enabled to prevent defeating `nix-collect-garbage`.
- **Media Libraries (`my.mounts.media` on `galar`)**: Bulk video and music assets **MUST NOT** be automatically snapshotted to avoid churn and lockup of storage during high-volume downloads or transcoding.
- **AI Model Weights (`my.mounts.ai` on `well-of-mimir-2`)**: Multi-gigabyte LLM and diffusion model weights **MUST NOT** be automatically snapshotted so deleted models can immediately reclaim NVMe disk space.
- **Bulk Reproducible Archives (`/mnt/local/bulk` / `zroot/bulk` on `well-of-mimir-2`)**: Large reproducible archives such as offline Wikipedia `.zim` dumps (`/mnt/local/bulk/kiwix`) **MUST NOT** be automatically snapshotted (`com.sun:auto-snapshot = false`, `recordsize = 1M`) so monthly archive replacements reclaim space immediately.

### 2. Opt-In & Inherited Datasets (`com.sun:auto-snapshot = true`)
- **System Configuration (`/`)**: Root filesystem snapshots provide fast rollback against failed updates or breaking system changes.
- **User Home Directories (`/home`)**: User dotfiles, desktop configurations, and local files **MUST** maintain active auto-snapshots.
- **Vault Data (`my.mounts.vault` on `galar` and `well-of-mimir-2`)**: Persistent documents, long-term archives, and personal files **MUST** maintain active auto-snapshots.
- **Application State (`/mnt/local/appdata/*` on `well-of-mimir-2`)**: Databases, personal photo uploads (Immich), git repositories (Forgejo), agent memories (Hermes), and password stores (Vaultwarden) **MUST** maintain active automated snapshots.

## ZFS Dataset Mount Ownership Contract

To prevent systemd `.mount` units (generated from Disko `/etc/fstab` entries) from racing with `zfs-mount.service` (`zfs mount -a`) during stage-2 boot:

- **Disko-Managed Datasets (`canmount = "noauto"`)**: All mounted pools and datasets declared in host `disk-config.nix` files **MUST** set `canmount = "noauto"` (via `rootFsOptions.canmount = "noauto"` and per-dataset `options.canmount = "noauto"`), preserving native `mountpoint` paths and `zfsutil` in `/etc/fstab` so older NixOS generations remain rollback-compatible and non-inheritable `canmount` does not affect child datasets.
- **Stage-2 Ordering Defense-in-Depth**: `nix/modules/nixos/host-shared.nix` **MUST** order `systemd.services.zfs-mount.after` after all stage-2 ZFS `fileSystems` `.mount` units so hosts whose live ZFS properties have not yet been reconciled cannot fail `local-fs.target` on boot.

