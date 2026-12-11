# OpenSpec Change Proposal: 019-kiwix-offline-wikipedia

**Status**: `IMPLEMENTED`

## Summary
Add a non-snapshotted `zroot/bulk` ZFS dataset (`/mnt/local/bulk`, `com.sun:auto-snapshot = false`, `recordsize = 1M`) on `well-of-mimir-2` and deploy a native **`kiwix-serve`** service (`kiwix-tools` `3.8.2` from `nixpkgs-unstable`) on port `8084` serving offline English Wikipedia (`wikipedia_en_all_maxi_*.zim`) from `/mnt/local/bulk/kiwix`, paired with a monthly `kiwix-update` timer, `just kiwix-update` trigger, and Homepage entry.

## Motivation
- Full English Wikipedia ZIM archives (`wikipedia_en_all_maxi`) are ~110 GB and replaced roughly monthly; storing them on a snapshotted dataset (`/mnt/local/appdata`) would retain ~110 GB per snapshot cycle until expiration.
- Creating a reusable `zroot/bulk` dataset (`com.sun:auto-snapshot = false`, `recordsize = 1M`) establishes a clean home for large reproducible archives on `well-of-mimir-2`.
- `kiwix-serve` does not download ZIM archives on its own; a dedicated `kiwix-update` script + monthly systemd timer automates resumable `aria2c` downloads, SHA-256 verification, library XML regeneration, and cleanup of superseded ZIM files.

## Implemented Changes
1. **Non-Snapshotted Bulk Dataset (`nix/hosts/well-of-mimir-2/disk-config.nix`, `openspec/specs/networking-and-storage.md`)**:
   - Declares `zroot/bulk` mounted at `/mnt/local/bulk` with `canmount = "noauto"`, `com.sun:auto-snapshot = "false"`, and `recordsize = "1M"`.
2. **Kiwix Service & Updater (`nix/modules/apps/kiwix.nix`, `justfile`)**:
   - Configures `kiwix.service` running `kiwix-serve` (`nixpkgs-unstable` `kiwix-tools`) on port `8084` with `--nodatealiases` and automatic `library.xml` generation (`kiwix-rebuild-library`, graceful empty-library startup).
   - Provides `kiwix-update` CLI + `kiwix-update.service` + monthly `kiwix-update.timer` using `aria2c` and SHA-256 verification to pull the latest `wikipedia_en_all_maxi_*.zim` from `https://download.kiwix.org/zim/wikipedia/`.
   - Adds `just kiwix-update` recipe to trigger non-blocking initial/manual pulls.
3. **Host, Dashboard & OpenSpec Sync (`nix/hosts/well-of-mimir-2/configuration.nix`, `nix/modules/apps/homepage.nix`, `openspec/specs/apps-and-services.md`)**:
   - Imports `inputs.self.modules.apps.kiwix` on `well-of-mimir-2`.
   - Registers **Wikipedia (Kiwix)** under `"Tools"` in `homepage.nix` pointing to `http://well-of-mimir-2.fenrir-altered.ts.net:8084`.

## Verification Plan
1. Run `just check` (`nix flake check`) and verify `nixosConfigurations.well-of-mimir-2` builds cleanly.
2. Verify `disko.devices.zpool.zroot.datasets ? bulk`, `systemd.services ? kiwix`, `systemd.timers ? kiwix-update`, and TCP port `8084` in firewall rules.
