# OpenSpec Tasks: 020-hermes-model-and-fallback-chain

## Checkpoint Move

- [x] 1. Set `settings.model.default = "~deepseek/deepseek-flash-latest"` in `nix/modules/apps/hermes.nix` (`well-of-mimir-2`), with a comment recording that `deepseek/deepseek-v4.1-flash` is a frozen `-20260910` snapshot rather than a moving pointer. *Staged, uncommitted.*
- [x] 2. Set `model.default` to `~deepseek/deepseek-flash-latest` in sleipnir's `~/.hermes/config.yaml` and `~/.hermes/profiles/{huginn,lyra,omen,vex}/config.yaml`. *Applied; gateways not yet restarted.*
- [x] 3. Confirm the leading `~` is present in all five sleipnir files. It is part of the OpenRouter model ID — `deepseek/deepseek-flash-latest` without it returns `HTTP 400 "is not a valid model ID"`. *Fixed missing `~` in default `~/.hermes/config.yaml` (quoted `'~deepseek/deepseek-flash-latest'`); verified all five.*

## Fallback Chain

- [x] 4. Add `fallback_providers = [{ provider = "openrouter"; model = "mistralai/mistral-5-flash"; }]` to `services.hermes-agent.settings` in `nix/modules/apps/hermes.nix`. *Applied, uncommitted.*
- [x] 5. Add the equivalent `fallback_providers` list to the five sleipnir `config.yaml` files. *Applied; gateways not yet restarted.*
- [ ] 6. Resolve the open question on sleipnir's default profile: either a manual edit again, or declare `settings` in `nix/modules/home/profile-hermes.nix` and make it a single source of truth. `hermes fallback add` cannot be used there (managed install blocks config writes).
- [ ] 7. Decide on the optional second rung — local Ollama on `well-of-mimir-2` (`qwen4:35b-a3b`), the only rung that survives a total OpenRouter outage. Requires exposing port `11434` over Tailscale plus a firewall rule.

## Verification

- [x] 8. `nix eval --raw .#nixosConfigurations.well-of-mimir-2.config.services.hermes-agent.settings.model.default` returns `~deepseek/deepseek-flash-latest`; the full `settings` attr still evaluates.
- [x] 9. `just check` (`nix flake check`) passes cleanly.
- [x] 10. `hermes fallback check` exits 0 — validates each entry without starting an agent session.
- [ ] 11. Restart the five sleipnir gateways and read each model back through its own wrapper (`<profile> config get model.default`). `HERMES_PROFILE=<name> hermes config …` does not retarget the config.
- [ ] 12. Rebuild/remote-switch `well-of-mimir-2` and confirm the running checkpoint via `GET /api/v1/generation?id=` on a live completion, not by reading the config file.

## Follow-up

- [ ] 13. Decide whether to re-run the persona A/B (`~/workspace/tools/tools/model-compare/persona_ab.py`). Its 8-5 verdicts were measured against the Sep-10 snapshot and do not automatically carry to 1214.
- [ ] 14. Update `openspec/specs/apps-and-services.md` with the Hermes model/fallback contract if task 4 lands.
