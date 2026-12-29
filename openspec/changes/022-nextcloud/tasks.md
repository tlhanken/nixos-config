# Tasks: 022-nextcloud

- [x] Upgrade `nix/modules/apps/nextcloud.nix` to `pkgs.nextcloud33` with local PostgreSQL, Redis, and `maxUploadSize = "10G"`
- [x] Configure HTTPS `:443`-only nginx vhost reusing Tailscale TLS certs so Homepage keeps HTTP `:80`
- [x] Wire `adminpassFile` to agenix secret `nextcloud-admin-pass` (`secrets.nix` + `mod.nix`)
- [x] Enable `inputs.self.modules.apps.nextcloud` in `nix/hosts/well-of-mimir-2/configuration.nix`
- [x] Update Homepage link in `nix/modules/apps/homepage.nix`
- [x] Update `openspec/specs/apps-and-services.md` and `docs/SERVICE_SETUP_TODO.md`
- [ ] Run `just check` to verify flake evaluation
- [ ] User creates `encrypted/nextcloud-admin-pass.age` (`just edit-secret nextcloud-admin-pass` + `just rekey-secrets`)
- [ ] Deploy to `well-of-mimir-2` (`just remote-switch well-of-mimir-2`) and verify web UI + Homepage
