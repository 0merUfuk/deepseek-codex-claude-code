# Sources and verification date

Last verified: **2026-08-30** (macOS, V4-era models), **2026-08-31** (Windows, V4-era models), **2026-09-12** (macOS, DeepSeek-V4.1-Flash migration — see dated section below).

Provider/tool integrations change quickly. Re-check these sources before installation or publication.

## DeepSeek

- Codex integration: https://api-docs.deepseek.com/quick_start/agent_integrations/codex/
- Claude Code integration: https://api-docs.deepseek.com/quick_start/agent_integrations/claude_code/
- Models & pricing: https://api-docs.deepseek.com/quick_start/pricing/
- Anthropic-compatible API guide: https://api-docs.deepseek.com/guides/anthropic_api/
- Change log: https://api-docs.deepseek.com/updates/
- V4.1-Flash announcement: https://www.deepseek.com/en/news/deepseek-v4-1-flash/ (the changelog entry above is the more current/authoritative of the two where they disagree — see 2026-09-12 section)

**V4 Pro works fine with Codex's Responses API.** DeepSeek's official Codex model catalog (`~/.codex/deepseek.models.json`, fetched via their own setup script — see below) marks `deepseek-v4-pro` `supported_in_api: true` with the same `low`/`high`/`max` reasoning-effort levels as `deepseek-flash`, and it's been used successfully through this kit's Codex profile. This kit's example config defaults to `deepseek-flash` as a choice, not a workaround — swap `model = "deepseek-v4-pro"` in `~/.codex/deepseek.config.toml` if you want the other one.

## 2026-09-12 — DeepSeek-V4.1-Flash migration, verified

DeepSeek released DeepSeek-V4.1-Flash on 2026-09-10. This kit migrated to it and re-verified both harness paths on macOS. Full detail:

**Model lifecycle — cross-checked against three live official sources, not one.** Canonical API model ID: `deepseek-flash`. `deepseek-v4-flash` and `deepseek-v4-flash-vision-exp` are retired; those IDs are documented as "temporarily routed" to V4.1-Flash — treat them as compatibility aliases, not active models, and don't add them back to any current-facing file. Confirmed identically across the official pricing page (`api-docs.deepseek.com/quick_start/pricing/`), the raw changelog (`api-docs.deepseek.com/updates/`, fetched with `curl` and parsed as plain text, not through a summarizer — same discipline this kit already used for the Codex setup script), and the official Claude Code / Codex integration guides.

**V4-Pro status — the original announcement was superseded, caught by re-checking multiple sources instead of trusting one.** DeepSeek's V4.1-Flash announcement blog post (`deepseek.com/en/news/...`) states requests to `deepseek-v4-pro` would route to V4.1-Flash starting 2026-09-14 04:00 UTC. The official, continuously-updated changelog (`api-docs.deepseek.com/updates/`) — dated the same day as the release, 2026-09-10 — contains a reversal of that exact plan: *"In response to user demand, we have decided to continue providing API services for DeepSeek V4 Pro after September 14, 2026, with the billing method remaining unchanged."* The current pricing page independently confirms `deepseek-v4-pro` (version `DeepSeek-V4-Pro-0813`) as a live, independently served model, not a routed alias. Where the static announcement and the live changelog/pricing page disagreed, the live sources were treated as authoritative — this is exactly the kind of provider-decision reversal this kit's docs were told to watch for rather than assume away.

**Codex model catalog — re-fetched as raw bytes, not trusted from a stale local copy.** The locally cached `~/.codex/deepseek.models.json` predated the release (fetched 2026-08-29) and had no `deepseek-flash` entry. Re-fetched DeepSeek's official one-line setup script (`https://cdn.deepseek.com/api-docs/codex-deepseek-setup-en.sh`) via `curl` to a local file, read as plain text (not executed, not summarized), and extracted the `write_models_json()` heredoc directly — the same provenance discipline documented below under "A note on verifying vendor-provided content." The script's own validation logic (`check_models_json`) requires the catalog to contain exactly two models, `deepseek-flash` and `deepseek-v4-pro` — confirming both are the officially intended catalog, not one superseding the other. Extracted metadata:

| slug | display_name | context_window | input_modalities | reasoning levels | minimal_client_version |
|---|---|---|---|---|---|
| `deepseek-flash` | DeepSeek-Flash | 1,048,576 | text, image | low / high / max | 0.144.0 |
| `deepseek-v4-pro` | DeepSeek-V4-Pro | 1,048,576 | text only | low / high / max | 0.144.0 |

Installed Codex version at verification time: `codex-cli 0.154.0` — above the stated minimum.

**Codex live test.** `codex exec -p deepseek -m deepseek-flash "..."` against the refreshed catalog: status line showed `model: deepseek-flash`, `provider: deepseek`; the model returned the exact requested string; real usage appeared on the DeepSeek dashboard (16,912 tokens for the text test). Normal `codex` (base `~/.codex/config.toml`) was not touched — only the DeepSeek-profile-scoped catalog file was refreshed, and the model was selected via `-m` override rather than editing the profile TOML during the test.

**Claude Code live test — wire-level, same methodology as the original `[1m]` verification.** `ANTHROPIC_LOG=debug` on a real request with `ANTHROPIC_MODEL=deepseek-flash[1m]` showed the request body carrying plain `model: "deepseek-flash"` (suffix stripped before the wire, as before) and the response headers gained `"anthropic-beta": "...,context-1m-2025-08-07,..."` as a direct result of the suffix being present — functionally identical behavior to the old `deepseek-v4-pro[1m]` suffix. Response was a real 200 with the exact requested text returned, using an isolated `CLAUDE_CONFIG_DIR` (normal `~/.claude/settings.json`'s `model` field, `opus[1m]`, was unaffected).

**New, minor finding: a cosmetic `unrecognized_model` log line.** The same live request also logged `[claude-code:unrecognized_model] {"model":"deepseek-flash[1m]","query_source":"sdk"}`. Claude Code's built-in alias list only recognizes its own native families (`sonnet[1m]`/`opus[1m]`/`fable[1m]`), so any third-party `[1m]`-suffixed model string triggers this log line — it is **not** evidence the context-window handling failed; the beta-header evidence above confirms the suffix is still functionally honored. Recorded here so a future maintainer doesn't mistake a log line for a functional regression, and doesn't need to re-derive this the hard way.

**Multimodal — tested per harness, not assumed from the model's own capability claim.** Generated a tiny local solid-red PNG and tested each harness separately, per the distinction between "model capability" and "harness-integration verified capability":
- **Claude Code: cleanly verified.** `claude -p "Read the image file at ... using your Read tool, then reply with ... the solid color"` under the DeepSeek path returned `Red` — Claude Code's Read tool hands image bytes to the model directly as a multimodal content block (it does not write an inspection script for images), so this is a clean signal the image actually reached DeepSeek.
- **Codex: inconclusive by this test, documented honestly rather than overclaimed.** `codex exec -p deepseek -m deepseek-flash --image ... "..."` also returned the correct color, but the agent's own transcript showed it solved the task by writing and running a Python/PIL script to inspect the image file, not necessarily by using native vision. Codex's official catalog declares `input_modalities: ["text","image"]` for `deepseek-flash`, and the CLI does have an `--image` flag, but this specific test does not cleanly isolate whether raw image bytes were forwarded to the model as opposed to the agent solving the task through its own tool loop. Treat Codex + DeepSeek multimodal as model-capability-confirmed but not harness-integration-verified by this kit; a cleaner test would need to constrain the agent's tool access, which wasn't done here.

**Claude Code model picker — deliberately shrunk, not just relabeled.** DeepSeek's own current Claude Code integration guide only documents `deepseek-flash[1m]` / `deepseek-flash` — it no longer lists `deepseek-v4-pro` for this harness at all, even though `deepseek-v4-pro` remains independently served via the API in general (confirmed above). The launcher's `modelPicker` now offers only the two `deepseek-flash` rows. This is a deliberate "smaller, truthful picker" choice, not an oversight — re-add `deepseek-v4-pro` only after confirming current official guidance documents it for Claude Code again.

**What this migration did NOT verify.** Windows and Linux were not re-tested for `deepseek-flash` — the launcher scripts were updated in parity with the macOS/bash version (same structure, same logic, mirrored strings) but that is a code-parity claim, not an execution claim. Their prior V4-era verification (2026-08-31, Windows; never run, Linux) does not carry forward to the new model automatically. Pricing was not independently re-verified in detail (out of scope for this kit, which does not embed a live price table); the general order-of-magnitude reduction mentioned in third-party coverage was not treated as load-bearing for anything in this repository.

## OpenAI Codex

- Codex docs: https://developers.openai.com/codex/
- Codex config reference: https://developers.openai.com/codex/config-reference/
- Current source verification used for this kit: https://github.com/openai/codex

Specific current-source behaviors verified while preparing this package:

- CLI `--profile <name>` layers `$CODEX_HOME/<name>.config.toml` over the base user config.
- custom model providers support the Responses wire API.
- custom providers support command-backed bearer-token authentication; the command's trimmed stdout is used as the token and cached in memory. **Verified two ways, not just from docs**: the installed `codex` binary (0.150.1) was inspected directly (`strings` over the executable) and its config schema does define a `ModelProviderAuthInfo { command, args, timeout }` struct, confirming the feature exists in the actual shipped binary, not only in documentation.
- `model_catalog_json` path values ARE tilde-expanded by the config loader; `auth.command` values are NOT (it's invoked via `execvp`, no shell in between). Verified empirically by deliberately pointing each field at a broken path and observing the failure mode, not assumed from either vendor's docs.

## Claude Code

- Settings: https://code.claude.com/docs/en/settings
- Environment variables: https://code.claude.com/docs/en/env-vars
- CLI reference: https://code.claude.com/docs/en/cli-reference

The Claude launcher uses `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` when supported so provider credentials are stripped from Bash commands, hooks, and MCP subprocesses.

The `modelPicker` / `replaceBuiltInOptions` setting used to hide native models from `/model` while under DeepSeek was found by inspecting the installed Claude Code binary's embedded settings-schema strings, not from published docs at the time of writing — re-check current official settings documentation, since this may since have been documented or changed shape.

The reason to hide native models isn't that DeepSeek necessarily rejects a native model name outright: DeepSeek's Anthropic-compatible layer currently maps Claude-style model names onto DeepSeek models, so an accidental native-model selection could be silently served by a different DeepSeek model rather than failing loudly. Hiding the picker keeps the user-facing model choice and the model actually served by the provider from silently diverging — re-verify this mapping behavior against current DeepSeek docs before relying on either outcome (clean failure vs. silent remap).

**The `[1m]` model-name suffix is real, verified by inspecting an actual outgoing request — an earlier version of this kit got this wrong.** A previous pass assumed `deepseek-v4-pro[1m]` (as shown in DeepSeek's docs) was doc-page formatting bleeding into a code block, and stripped it in the launcher. That was based on an AI web-fetch tool's paraphrase of the doc page, not on checking what Claude Code actually does with the string — and it was wrong. Re-verified two ways: (1) the installed Claude Code binary's own code defines an alias list including `sonnet[1m]`, `opus[1m]`, `fable[1m]` (no `haiku[1m]`), plus explicit suffix-strip functions; (2) `ANTHROPIC_LOG=debug` on a live request showed the literal env var value `deepseek-v4-pro[1m]` reduced to `model: "deepseek-v4-pro"` on the wire, with `"anthropic-beta": "...,context-1m-2025-08-07,..."` added to the request headers as a direct result of the suffix being present. Removing the suffix (the earlier, wrong fix) makes Claude Code assume a 200,000-token context window for the model instead of its real ~1,048,576 — confirmed by the exact text of Claude Code's own "unrecognized model" warning, which states the assumed window explicitly. Lesson: an AI web-fetch tool's summary of what a doc page says is not evidence for what a client actually does with a value copied from that page — check the wire, not the paraphrase, and check it a second way independent of a summarizing pass.

**A model-alias resolution was observed persisting into normal `~/.claude/settings.json`, unprompted.** During testing, a `claude-deepseek` run left `deepseek-v4-flash` (the launcher's Haiku/subagent-tier alias, not the primary model) written into the *normal*, non-DeepSeek `~/.claude/settings.json`'s `"model"` field — so a subsequent plain `claude` invocation tried to use it against the real Anthropic API and failed outright. It did not reproduce on every run (three clean runs afterward showed no recurrence), which points to an internal/background alias resolution as the trigger rather than the interactive model selection itself. The pre-existing `switchModelsOnFlag: true` setting (found in `~/.claude/settings.json`, not something this kit set) is the most likely mechanism — it's documented in the binary's own settings schema as governing whether a model change persists as the new default. Forcing `"switchModelsOnFlag":false` in the launcher's session-scoped `--settings` payload stopped it across repeated test runs. Treat this as: fixed as far as it's been tested, not proven impossible — check `settings.json`'s `model` field after any real use, not just once during setup.

## A note on verifying vendor-provided content, not just vendor claims

While preparing this kit, a DeepSeek Codex model-catalog fetch (via an AI agent's web-fetch tool) returned a `models.json` where each model entry contained a large embedded free-text block resembling a full assistant system prompt. That looked, at first pass, like it could be a hallucination introduced by the fetch tool's own summarization step, or a prompt-injection risk if installed as-is. It turned out to be genuine — confirmed by fetching DeepSeek's official setup script directly with `curl` and reading it as plain, un-summarized text, where the identical content appeared in a `write_models_json()` heredoc. The lesson generalizes: when a fetch tool paraphrases or summarizes a large vendor artifact instead of returning it byte-exact, verify surprising content against a second, rawer source before trusting or discarding it — don't do either on a single pass through a summarizer.

## Cross-platform status (Linux, Windows)

Originally, everything under "OpenAI Codex" and "Claude Code" above was verified against macOS behavior specifically. Linux and Windows were then added as a reasoned port from well-documented, standard OS APIs (Secret Service; Windows Credential Manager via `advapi32.dll`), without a machine available to test either at the time.

**Windows is now verified end to end (2026-08-31)**, independently, by someone other than the author — both the Codex and Claude Code paths, with real DeepSeek dashboard usage confirming requests actually reached the provider, not just that the launchers ran without erroring. That resolves what was previously unverified there: `model_catalog_json` tilde-expansion, whether Codex's `auth.command` + `args` array actually invokes `powershell.exe` with a script path the way the config example assumes, and whether the `[1m]` suffix behaves the same on the wire — all confirmed working as documented.

**Linux remains unverified.** The Secret Service path (`secret-tool`) is still a reasoned port from documented APIs, not run on a Linux machine while preparing this kit. Run the verification steps in `docs/setup-codex.md` and `docs/setup-claude-code.md` yourself the first time on Linux, the same way macOS and Windows were verified rather than assumed from docs.

## Evidence boundary

The workload numbers in this repository come from the author's own DeepSeek dashboard screenshots, not from the documentation above — see the README's "Evidence boundary" for the figures and what they don't cover.

**Anecdotal note, not a benchmark.** During this hands-on use, DeepSeek's prompt caching subjectively felt unusually effective — repeat-request cost noticeably lower than the author's usual experience with other providers. This is an unverified impression, not a measurement: no cache-hit ratio was captured, and no other provider's numbers are attached for comparison. Don't cite it as a pricing or caching-efficiency claim; if that comparison is ever run properly, it belongs with real numbers, not here.
