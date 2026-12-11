# OpenSpec Tasks: 019-kiwix-offline-wikipedia

- [x] 1. Add non-snapshotted `zroot/bulk` (`/mnt/local/bulk`, `com.sun:auto-snapshot = "false"`, `recordsize = "1M"`) to `nix/hosts/well-of-mimir-2/disk-config.nix` and `openspec/specs/networking-and-storage.md`.
- [x] 2. Create `nix/modules/apps/kiwix.nix` with `kiwix.service` (`kiwix-serve` on port `8084`), `kiwix-rebuild-library`, and `kiwix-update` + monthly `kiwix-update.timer` for `wikipedia_en_all_maxi`.
- [x] 3. Import `inputs.self.modules.apps.kiwix` in `nix/hosts/well-of-mimir-2/configuration.nix`, add `just kiwix-update` to `justfile`, and register **Wikipedia (Kiwix)** on `nix/modules/apps/homepage.nix`.
- [x] 4. Document `kiwix.nix` in `openspec/specs/apps-and-services.md` and validate with `just check`.
