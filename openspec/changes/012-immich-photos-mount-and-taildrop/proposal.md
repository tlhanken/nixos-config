# OpenSpec Change Proposal: 012-immich-photos-mount-and-taildrop

## Summary
Expose `well-of-mimir-2`'s curated Immich external photo folder (`/mnt/local/photos/tlhanken`) over NFS to `sleipnir` at `/mnt/photos`, and configure declarative Taildrop auto-receiving (`tailscale file get --loop`) on both `well-of-mimir-2` and `sleipnir`.

## Motivation
1. **Direct External Library Access from Workstation**: Uploading via Immich's Web UI places files into Immich's managed ingest directory (`/mnt/local/appdata/immich`). Exposing `/mnt/local/photos/tlhanken` at `/mnt/photos` over Tailscale NFS allows moving curated folders (e.g., `From Others/`) directly into Immich's external library tree from `sleipnir`.
2. **Consistent Ownership Across Hosts**: Squashing NFS writes to `anonuid=1000,anongid=100` (`tlhanken:users`) matches `immich`'s `users` group membership (`0775` on `/mnt/local/photos/tlhanken`) while keeping external files owned by `tlhanken`.
3. **Frictionless Mobile-to-Fleet File Transfers**: On Linux, Taildrop queues incoming transfers until `tailscale file get` pulls them. Declaratively enabling Taildrop, setting `--operator=tlhanken`, and running a persistent `tailscale-taildrop` systemd service delivers incoming files into a dedicated `/home/tlhanken/Taildrop` directory on both `sleipnir` and `well-of-mimir-2` (keeping `~/Downloads` separate).

## Proposed Changes
1. **`nix/modules/common/mounts.nix`**:
   - Add `my.mounts.photos` (`localPath = "/mnt/local/photos/tlhanken"`, `mountPoint = "/mnt/photos"`).
   - Extract shared `mkExportedMountOpt` and `mkSquashedNfsBlocks` helpers for `hermes` and `photos` so both share identical bind-mount, NFS automount, and `all_squash` export logic.
2. **`nix/modules/bootstrapinstall/tailscale.nix`**:
   - Explicitly set `services.tailscale.disableTaildrop = false`.
   - Add `services.tailscale_user.taildrop.{enable,user,dir}` options.
   - Configure `services.tailscale.extraSetFlags = [ "--operator=<user>" ]`, ensure target directory ownership via `systemd.tmpfiles.rules`, and run `systemd.services.tailscale-taildrop` (`tailscale file get --loop --conflict=rename`).
3. **Host Configurations**:
   - `nix/hosts/well-of-mimir-2/configuration.nix`: Enable `my.mounts.photos` (`mode = "local"`, `exportNfs = true`, `nfsClientIps = [ net.hosts.sleipnir.ip ]`) and `services.tailscale_user.taildrop`.
   - `nix/hosts/sleipnir/configuration.nix`: Enable `my.mounts.photos` (`mode = "remote"`, `writable = true`) and `services.tailscale_user.taildrop`.
4. **OpenSpec Sync**:
   - Document `my.mounts.photos` and Taildrop contract in `openspec/specs/networking-and-storage.md`.

## Verification Plan
1. Run `just check` (`nix flake check`) and confirm clean evaluation across all hosts (`sleipnir`, `well-of-mimir-2`, `galar`).
2. Verify `my.mounts.photos` mount/export attributes and `tailscale-taildrop` systemd units via `nix eval`.
