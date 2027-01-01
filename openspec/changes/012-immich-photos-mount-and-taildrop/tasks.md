# OpenSpec Tasks: 012-immich-photos-mount-and-taildrop

- [x] 1. Add `my.mounts.photos` and extract shared `mkExportedMountOpt` / `mkSquashedNfsBlocks` helpers in `nix/modules/common/mounts.nix`.
- [x] 2. Enable `my.mounts.photos` export on `well-of-mimir-2` and writable remote mount on `sleipnir`.
- [x] 3. Add `services.tailscale_user.taildrop` option, operator flag, and `tailscale-taildrop` systemd service in `nix/modules/bootstrapinstall/tailscale.nix`.
- [x] 4. Enable `services.tailscale_user.taildrop` on `well-of-mimir-2` and `sleipnir`.
- [x] 5. Document `my.mounts.photos` and Taildrop contract in `openspec/specs/networking-and-storage.md`.
- [x] 6. Validate with `just check` (`nix flake check`) and review/apply on target hosts. *(Verified live: `/mnt/photos` mounted and `tailscale-taildrop.service` active on `sleipnir`.)*
