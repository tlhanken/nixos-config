# OpenSpec Change Proposal: 013-zfs-mount-race-fix

**Status**: `IMPLEMENTED`

## Summary
Eliminate the stage-2 ZFS + Disko mount race condition across all fleet hosts (`sleipnir`, `galar`, `well-of-mimir-2`) by ordering `zfs-mount.service` after stage-2 ZFS systemd `.mount` units in `nixos/host-shared.nix` and setting `canmount = "noauto"` on all mounted Disko ZFS datasets.

## Motivation
### Incident Evidence (`sleipnir`, 2026-12-04)
During boot on `sleipnir`, systemd dropped into the Emergency Shell because `home.mount` (generated from Disko's `/etc/fstab` entry `zroot/home /home zfs defaults,zfsutil`) collided with `zfs-mount.service` (`zfs mount -a`):

```text
Dec 04 20:47:48 sleipnir systemd[1]: Starting Mount ZFS filesystems...
Dec 04 20:47:49 sleipnir systemd[1]: Mounting /home...
Dec 04 20:47:55 sleipnir mount[1335]: zfs_mount_at() failed: mountpoint or dataset is busy
Dec 04 20:47:55 sleipnir systemd[1]: Failed to mount /home.
Dec 04 20:47:55 sleipnir systemd[1]: Dependency failed for Local File Systems.
Dec 04 20:47:55 sleipnir systemd[1]: Started Emergency Shell.
```

Because `/`, `/nix`, and `/var` include `x-initrd.mount`, they mount in stage 1 before stage-2 systemd starts. Stage-2 datasets (such as `/home` on `sleipnir`, and `/home` plus `/mnt/local/*` on `galar` and `well-of-mimir-2`) were left with ZFS's default `canmount = on` while also being declared in Disko's `/etc/fstab` (`zfsutil`). Every boot raced `zfs-mount.service` (`zfs mount -a`) against systemd's `.mount` unit; when `zfs-mount.service` mounted the dataset first, `home.mount` failed with exit code 2 (`mountpoint or dataset is busy`).

### Git Archaeology
1. **Origin (`50e3aab`, `init from template`, 2024-11-30)**: The initial Disko configuration (`machines/hosts/desktops/nixos-thinkpad/devices.nix`) defined `zroot` and datasets (`nix`, `var`, `home`) with native `mountpoint` paths and no `options.canmount = "noauto"` or `options.mountpoint = "legacy"`.
2. **Propagation (`c33246c`, `feat: blueprint_cutover (#4)`, 2026-02-18)**: That template layout was copied into `nix/hosts/sleipnir/disk-config.nix` and `nix/hosts/galar/disk-config.nix`, and subsequently into `nix/hosts/well-of-mimir-2/disk-config.nix` (adding `/mnt/local/*` datasets with the same pattern). Although `nix/guides/DISKO_MIGRATION_GUIDE.md` documented `options.mountpoint = "legacy"`, the host `disk-config.nix` files omitted mount-ownership disambiguation.
3. **Why it surfaced now**: Whenever `home.mount` won the race, `zfs mount -a` silently skipped the already-mounted dataset. Recent changes in `bc34edd` (2026-11-29: re-enabling `hardware.openrazer` with early-boot `razeraccessory`/`razer_mount` udev activity, `nixpkgs`/`disko` updates, and additional ZFS/Docker state) shifted early userspace timing enough for `zfs-mount.service` to beat `home.mount` by ~1 second.

## Proposed Changes
1. **`nix/modules/nixos/host-shared.nix`**:
   - Order `systemd.services.zfs-mount.after` after all stage-2 ZFS `fileSystems` `.mount` units (`fsType == "zfs"`, excluding `/`, `neededForBoot`, `x-initrd.mount`, and `noauto`).
   - Guarantees deterministic ordering (`home.mount` / `mnt-local-*.mount` finish before `zfs mount -a` runs) immediately on rebuild, even on hosts where live ZFS dataset properties still have `canmount=on`.
2. **Host Disko Configurations (`nix/hosts/{sleipnir,galar,well-of-mimir-2}/disk-config.nix`)**:
   - Add `canmount = "noauto"` to `rootFsOptions` and `options.canmount = "noauto"` to all mounted datasets (`nix`, `var`, `home`, and `/mnt/local/*` datasets). Leave `reserved` datasets untouched (`options.mountpoint = "none"`).
   - Choosing `canmount = "noauto"` over `mountpoint = "legacy"` keeps `defaults,zfsutil` in `/etc/fstab` so older GRUB generations remain 100% rollback-compatible, and `canmount` is non-inheritable so child datasets (e.g., Docker ZFS datasets) are unaffected.
3. **OpenSpec Sync (`openspec/specs/networking-and-storage.md`)**:
   - Document the `ZFS Dataset Mount Ownership Contract` requiring `canmount = "noauto"` for Disko-managed datasets and stage-2 `zfs-mount.after` ordering in `host-shared.nix`.

## Live Host Reconciliation
Disko only applies `zfs set` properties during `disko` format/mount runs, not during normal `nixos-rebuild switch`. Once the `host-shared.nix` change is active, reconcile live ZFS dataset properties on each host (safe to run while mounted):

- **`sleipnir`**:
  ```bash
  sudo zfs set canmount=noauto zroot zroot/nix zroot/var zroot/home
  ```
- **`galar`**:
  ```bash
  sudo zfs set canmount=noauto zroot zroot/nix zroot/var zroot/home zvault zvault/vault zvault/media zvault/ai
  ```
- **`well-of-mimir-2`**:
  ```bash
  sudo zfs set canmount=noauto zroot zroot/nix zroot/var zroot/home zroot/vault zroot/ai zroot/appdata
  ```

## Verification Plan
1. Inspect `nix eval --json` on `systemd.services.zfs-mount.after` and `fileSystems."/home".options` across `sleipnir`, `galar`, and `well-of-mimir-2`.
2. Run `just check` (`nix flake check`) and confirm exit code 0.
3. After user applies `just switch` / `just remote-switch` and reconciles live `canmount=noauto` properties, verify `zfs get -H -o name,value canmount` and reboot cleanliness (`journalctl -b -p err..emerg`).

## Rollout Completed
- Switched `sleipnir`, `galar`, and `well-of-mimir-2` onto the updated closures and verified all Disko pools/datasets report `canmount = noauto` (`local`).
