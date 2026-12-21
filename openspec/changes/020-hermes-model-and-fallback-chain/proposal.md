# OpenSpec Change Proposal: 020-hermes-model-and-fallback-chain

**Status**: `PROPOSED`

## Summary
Move every Hermes Agent instance off the frozen `deepseek/deepseek-v4.1-flash` snapshot and onto the OpenRouter auto-following alias `~deepseek/deepseek-flash-latest` (currently resolving to `deepseek-v4.1-flash-1214`), then add a validated fallback chain so a primary-model failure fails over instead of aborting the session.

Primary target is `nix/modules/apps/hermes.nix` (`well-of-mimir-2`, declarative). `sleipnir` carries the same value in five host-local `config.yaml` files (default + `huginn`/`lyra`/`omen`/`vex`) which this repo does not manage.

## Motivation

- **The unversioned slug is not a moving pointer.** `deepseek/deepseek-v4.1-flash` reports `canonical_slug: deepseek/deepseek-v4.1-flash-20260910`. Confirmed at runtime, not from metadata alone: a live completion through the configured slug was resolved back through `GET /api/v1/generation?id=`, returning `deepseek-v4.1-flash-20260910`. The reason this matters is that the string *reads* like a floating default, so nothing surfaced that it had frozen while the `1017` and `1214` checkpoints shipped behind it.
- **`fallback_providers` is `[]` on every profile**, so any primary failure is terminal — there is nothing behind the primary to catch it.
- **The failure mode is not hypothetical.** A `config.yaml` model value missing its leading `~` yields `HTTP 400 "is not a valid model ID"`. `agent/error_classifier.py` matches that exact wording in `_MODEL_NOT_FOUND_PATTERNS` and classifies it under `_ABORT_FALLBACK` (`retryable: False, should_fallback: True`) — i.e. a populated chain would have failed over rather than leaving the profile unable to start.
- **Reported checkpoint gains are concentrated in agentic work**, which is what this fleet does. DeepSeek's model card (all vendor-self-reported, no independent reproduction) reports `1017` → `1214`: Terminal-Bench 4.1 `39.2 → 61.1`, Terminal-Bench Science 0.1 `11.3 → 46.5`, SWE-sweep `4.9 → 13.1`, OSWorld V2.1 `74.9 → 83.3`, THU-ResearchMath `42.7 → 65.7`. Same architecture and MIT licence. Live OpenRouter pricing differs from the frozen Sep-10 snapshot: `deepseek/deepseek-v4.1-flash` (`-20260910`) is `$0.050 / $0.480` per M (`$0.0180` cache read), while `~deepseek/deepseek-flash-latest` (`-1214`) is `$0.034 / $0.600` per M (`$0.0165` cache read) — cheaper prompt/cache, +25% completion.
- **Provider choice is constrained.** OpenRouter is the only live provider: the `lmstudio` auth entry exists but nothing serves port `1234`, there is no Anthropic key, and `well-of-mimir-2`'s Ollama (holding `qwen4:35b-a3b`, `gemma4:e2b-it-qat`, `gemma4:e4b-it-qat`) does not expose port `11434` beyond localhost.

## Proposed Changes

1. **Checkpoint move — `well-of-mimir-2` (`nix/modules/apps/hermes.nix`)**:
   - Set `settings.model.default = "~deepseek/deepseek-flash-latest"`, with a comment recording that the unversioned slug is frozen and that a dated slug should be pinned instead when reproducibility across rebuilds is required.

2. **Checkpoint move — `sleipnir` (host-local, outside this repo)**:
   - Set `model.default` to `~deepseek/deepseek-flash-latest` in the default profile's `~/.hermes/config.yaml` and in `~/.hermes/profiles/{huginn,lyra,omen,vex}/config.yaml`.
   - Note: the leading `~` is part of the OpenRouter model ID. `deepseek/deepseek-flash-latest` without it is rejected.

3. **Fallback chain — all hosts and profiles**:
   - Add `fallback_providers = [{ provider = "openrouter"; model = "mistralai/mistral-5-flash"; }]` to `nix/modules/apps/hermes.nix` (`well-of-mimir-2`), and the equivalent YAML to the five sleipnir `config.yaml` files.
   - Design rule: the primary is now a *floating* alias, so the fallback must be its opposite — a version-pinned slug from a different lab. Explicitly rejected: another floating alias (e.g. `~z-ai/glm-flash-latest`), which reinstates the same drift bug on the rung whose entire job is catching drift; and any second DeepSeek model, which shares a failure domain with the primary.
   - `mistralai/mistral-5-flash` verified live (`canonical_slug: mistralai/mistral-5-flash-20261217`, non-alias / pinned): 1M context, tool calling enabled, `$0.084` / `$0.240` per M (`$0.010` cache read). Different lab (Mistral / EU) for failure-domain diversity. *(Previously considered `z-ai/glm-5.3-flash` at `$0.042`/`$0.184` per M, `$0.041` cache read.)*
   - For any future non-OpenRouter entry, use `key_env` rather than an inline `api_key`, so the credential stays in agenix and never lands in git-tracked config.

4. **Optional second rung — local Ollama (`well-of-mimir-2`)**:
   - The only rung that survives a total OpenRouter outage. Requires exposing port `11434` over Tailscale plus a firewall rule, and it is a Radeon 780M iGPU, so throughput is low. Deferred pending a decision on whether an OpenRouter-wide outage is in scope.

## Open Question
`sleipnir`'s model and fallback are not nix-managed at all. `hermes config set` is unusable on that host (home-manager-managed install → `is_managed()` hard-blocks `set`/`unset`/`edit`/`save_config`), and the file tools refuse to write the *active* profile's `config.yaml`. The default profile therefore needs either a manual edit or a `settings` block in `nix/modules/home/profile-hermes.nix`. That default profile has now required manual intervention twice; declaring its settings in nix would make it a single source of truth.

## Verification Plan
1. `nix eval --raw .#nixosConfigurations.well-of-mimir-2.config.services.hermes-agent.settings.model.default` returns `~deepseek/deepseek-flash-latest`, and the full `settings` attr still evaluates.
2. `nix flake check` (`just check`) passes.
3. `hermes fallback check` returns exit 0 — it validates each fallback entry without starting an agent session.
4. After switching `well-of-mimir-2`, confirm the running config resolves to the new checkpoint via `GET /api/v1/generation?id=` on a live completion.
5. Each sleipnir profile's value read back through its own wrapper (`<profile> config get model.default`); `HERMES_PROFILE=<name> hermes config …` does **not** retarget the config.
6. Decide whether to re-run the persona A/B: it was measured against the Sep-10 snapshot, so the 8-5 verdicts do not automatically carry to 1214.

## Current State
- `nix/modules/apps/hermes.nix` model + fallback change (`~deepseek/deepseek-flash-latest` → `mistralai/mistral-5-flash`): **staged/modified, uncommitted**. `well-of-mimir-2` not yet rebuilt for this change.
- `sleipnir` default + four persona profiles model + fallback change: **applied** and leading `~` verified in all five files (default profile's missing `~` fixed and YAML-quoted). Gateways not yet restarted.
