# OpenSpec Tasks: 015-local-llm-ollama-vulkan

- [x] 1. Package `ollama-bin` (`v0.40.21`, Vulkan-ready, CUDA stripped) in `nix/packages/ollama-bin.nix` and verify build + `--version`.
- [x] 2. Create `scripts/update-ollama.sh`, wire `update-ollama` (`just uol`) into `justfile` and `scripts/update-apps.sh`, and register `ollama-bin` in `docs/PACKAGE_LEDGER.md`.
- [x] 3. Update `nix/modules/apps/ollama.nix` with `ollama-bin`, `video`/`render` groups, `mnt-ai.mount` ordering, Vulkan + 200K context + `q8_0` KV cache env vars, and `loadModels` (`qwen4:35b-a3b`, `gemma4:e2b-it-qat`, `gemma4:e4b-it-qat`).
- [x] 4. Configure `well-of-mimir-2` with `8 GiB` ZFS ARC cap, `64 GiB` `ttm.pages_limit`, and `amdgpu_top` in `nix/hosts/well-of-mimir-2/configuration.nix`.
- [x] 5. Update `openspec/specs/apps-and-services.md` (`ollama.nix` contract) and document Option 4 / Option 8 revisit notes in `proposal.md`.
- [x] 6. Verify `just --list`, `just check` (`nix flake check`), and evaluated `well-of-mimir-2` configuration.

## Follow-up Cleanup TODO

- [ ] **Migrate `ollama-bin` back to native `nixpkgs-unstable` (`ollama-vulkan`)**: Once `nixpkgs-unstable` ships `ollama-vulkan >= 0.40.21`, update `nix/modules/apps/ollama.nix` to use `inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.ollama-vulkan`, update `openspec/specs/apps-and-services.md`, and remove `nix/packages/ollama-bin.nix`, `scripts/update-ollama.sh`, `update-ollama` / `uol` from `justfile`, the call in `scripts/update-apps.sh`, and the `ollama-bin` entry in `docs/PACKAGE_LEDGER.md`.
