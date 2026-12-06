# OpenSpec Change Proposal: 015-local-llm-ollama-vulkan

**Status**: `IMPLEMENTED`

## Summary
Enable local GPU-accelerated LLM inference on `well-of-mimir-2` (AMD Ryzen 9 PRO 8945HS / Radeon 780M `gfx1103`, 96 GiB DDR5-5600) using Ollama `v0.40.21` (`ollama-bin`, Vulkan backend) wired to the existing Open WebUI instance (`http://127.0.0.1:11434`), preloading `qwen4:35b-a3b` (Quant 4), `gemma4:e2b-it-qat`, and `gemma4:e4b-it-qat`, with 200K context tuning and host ZFS ARC / AMD TTM memory limits.

## Motivation
- `well-of-mimir-2` previously ran CPU-only `pkgs.ollama` (`0.21.1` from `nixos-25.11`), which lacks `qwen4_moe` and `gemma4` architecture support as well as Radeon 780M Vulkan acceleration.
- `nixpkgs-unstable` (`0.40.18`) and `nixpkgs/master` (`0.40.19`) both lag behind Ollama `v0.40.21` (the minimum release required for `qwen4:35b-a3b` hybrid Gated DeltaNet + Sparse Attention, n-gram engram mapping, vision `mmproj`, thinking traces, and tool calling).
- `well-of-mimir-2` hosts multiple memory-intensive containers and services (Firecrawl stack, Immich, Hermes + Muninn, OpenRig, Forgejo, Open WebUI, ComfyUI) alongside 96 GiB total RAM, requiring an explicit ZFS ARC cap and a bounded dynamic AMD TTM ceiling so model weights and containers do not contend for memory.

## Implemented Changes
1. **Upstream Binary Packaging & Ledger Integration (`nix/packages/ollama-bin.nix`, `scripts/update-ollama.sh`, `docs/PACKAGE_LEDGER.md`, `justfile`, `scripts/update-apps.sh`)**:
   - Package official upstream `ollama-linux-amd64.tar.zst` (`v0.40.21`), stripping unused `cuda_*` libraries (~1.5 GB) and wrapping `bin/ollama` with `vulkan-loader`, `/run/opengl-driver/lib`, and `OLLAMA_VULKAN=1`.
   - Register `ollama-bin` in `docs/PACKAGE_LEDGER.md` and automate updates via `scripts/update-ollama.sh` (`just update-ollama` / `just uol`, chained into `just update-apps` and `just update`).
2. **Ollama Service Configuration (`nix/modules/apps/ollama.nix`)**:
   - Use `ollama-bin` (`0.40.21`), add `"video"` and `"render"` groups to user `ollama`, and order `ollama.service` `after`/`requires` `mnt-ai.mount` so `/mnt/ai/models/llm` (snapshot-exempt `zroot/ai`) is mounted before startup.
   - Configure Vulkan, flash attention, `q8_0` KV cache, `204800` (200K) default context length, `OLLAMA_NUM_PARALLEL = "2"`, and `OLLAMA_KEEP_ALIVE = "15m"`.
   - Declaratively pull `qwen4:35b-a3b`, `gemma4:e2b-it-qat`, and `gemma4:e4b-it-qat` in the background via `services.ollama.loadModels` (`ollama-model-loader.service`) while leaving `syncModels = false`.
3. **Host Memory & Diagnostics (`nix/hosts/well-of-mimir-2/configuration.nix`)**:
   - Cap ZFS ARC at **8 GiB** (`boot.kernelParams = [ "zfs.zfs_arc_max=8589934592" ]`), leaving ~88 GiB for OS, containers, and local AI on the 2× 4 TB NVMe RAID-0 pool.
   - Raise AMD TTM/GTT dynamic memory ceiling to **64 GiB** (`options ttm pages_limit=16777216`, leaving `page_pool_size` default so idle RAM is not pinned).
   - Install `pkgs.amdgpu_top` for live Radeon 780M VRAM/GTT monitoring.
   - Keep `nix/modules/apps/open-webui.nix` unchanged (already connected to `http://127.0.0.1:11434` with `ENABLE_PERSISTENT_CONFIG` left enabled).

## Future Revisit
- **Graduate `ollama-bin` to `nixpkgs-unstable`**: Once `nixpkgs-unstable` carries `ollama-vulkan >= 0.40.21`, revisit switching `nix/modules/apps/ollama.nix` back to `pkgsUnstable.ollama-vulkan` (or keep `ollama-bin` if Day-0 model drops remain important).
- **Option 4 (`services.llama-swap` + `llama.cpp` Vulkan / Hybrid MoE)**: Revisit if we want exact Unsloth dynamic quants (`UD-Q4_K_XL`), custom KV/prompt caching, or CPU+iGPU hybrid MoE layer splitting.
- **Option 8 (`LiteLLM` Unified AI Gateway)**: Revisit if we want a single OpenAI-compatible gateway routing across local models and OpenRouter for Open WebUI, Hermes, and OpenRig.

## Verification Plan
1. Build `nix build .#ollama-bin` and verify `ollama --version` reports `0.40.21` with Vulkan backend files present and `cuda_*` stripped.
2. Run `./scripts/update-ollama.sh` and `just --list` to verify updater idempotency and recipe registration.
3. Run `just check` (`nix flake check`) and inspect evaluated `well-of-mimir-2` options (`services.ollama`, `boot.kernelParams`, `boot.extraModprobeConfig`).
4. Post-deploy on `well-of-mimir-2`: `just remote-switch well-of-mimir-2`, reboot for kernel/TTM parameters, and verify `dmesg | grep -i amdgpu`, `/sys/module/zfs/parameters/zfs_arc_max`, `ollama list`, `amdgpu_top`, and Open WebUI chat/vision/thinking/tool calls.
