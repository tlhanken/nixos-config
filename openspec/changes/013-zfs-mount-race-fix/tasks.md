# OpenSpec Tasks: 013-zfs-mount-race-fix

- [x] 1. Order `systemd.services.zfs-mount` after stage-2 ZFS `.mount` units in `nix/modules/nixos/host-shared.nix`.
- [x] 2. Set `canmount = "noauto"` on mounted Disko ZFS pools and datasets in `nix/hosts/{sleipnir,galar,well-of-mimir-2}/disk-config.nix`.
- [x] 3. Document the ZFS Dataset Mount Ownership Contract in `openspec/specs/networking-and-storage.md`.
- [x] 4. Validate `zfs-mount.after` and `fileSystems` via `nix eval` and run `just check` (`nix flake check`).
- [x] 5. Apply configuration (`just switch` / `just remote-switch`) and run `sudo zfs set canmount=noauto ...` on `sleipnir`, `galar`, and `well-of-mimir-2`.
- [x] 6. Reboot `sleipnir` and confirm clean boot without `home.mount` / `local-fs.target` errors. *(Verified live: `0` failed units, `home.mount` and `local-fs.target` active.)*
