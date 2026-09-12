<#
.SYNOPSIS
Launches Claude Code against DeepSeek's Anthropic-compatible endpoint.

.DESCRIPTION
Every DeepSeek-specific variable here is set only in this process's environment
($env:, not [Environment]::SetEnvironmentVariable with a persisted scope).
Claude Code has nevertheless persisted a model alias once; the settings
mitigation below held in repeated tests, but the setup guide requires a
post-run check of normal settings. Mirrors scripts/claude-deepseek (macOS/Linux).
#>
$ErrorActionPreference = 'Stop'

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    [Console]::Error.WriteLine("claude-deepseek: claude CLI not found on PATH")
    exit 127
}

$credentialHelper = Join-Path $PSScriptRoot 'deepseek-credential-token.ps1'
if (-not (Test-Path $credentialHelper)) {
    [Console]::Error.WriteLine("claude-deepseek: deepseek-credential-token.ps1 not found next to this script")
    exit 127
}

# A different DeepSeek key than Codex's deepseek-api-codex — see README
# "Why two distinct DeepSeek API keys".
$token = & $credentialHelper deepseek-api-claudecode
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrEmpty($token)) {
    [Console]::Error.WriteLine("claude-deepseek: no readable credential for target 'deepseek-api-claudecode' — see docs/setup-claude-code.md")
    exit 1
}

$env:ANTHROPIC_AUTH_TOKEN = $token
Remove-Variable token

$env:ANTHROPIC_BASE_URL = "https://api.deepseek.com/anthropic"

# DeepSeek-V4.1-Flash (released 2026-09-10) replaced the old two-model split
# (deepseek-v4-pro primary / deepseek-v4-flash fast tier) with one canonical
# model, deepseek-flash, used at two different context-window settings. The
# retired deepseek-v4-flash / deepseek-v4-flash-vision-exp IDs only alias to
# it temporarily — don't reintroduce them here.
#
# "[1m]" is a real, load-bearing Claude Code convention, not doc noise — it
# unlocks the real context window. Re-verified for deepseek-flash[1m] on
# 2026-09-12 (macOS, mirrored here) the same way as before (wire inspection,
# not doc paraphrase): see docs/sources.md. No "flash[1m]"/"haiku[1m]"
# variant exists, so that tier below correctly has no suffix.
$env:ANTHROPIC_MODEL = "deepseek-flash[1m]"
$env:ANTHROPIC_DEFAULT_OPUS_MODEL = "deepseek-flash[1m]"
$env:ANTHROPIC_DEFAULT_SONNET_MODEL = "deepseek-flash[1m]"
$env:ANTHROPIC_DEFAULT_HAIKU_MODEL = "deepseek-flash"
$env:CLAUDE_CODE_SUBAGENT_MODEL = "deepseek-flash"
$env:CLAUDE_CODE_EFFORT_LEVEL = "max"
$env:CLAUDE_CODE_AUTO_COMPACT_WINDOW = "786432"

# Keep provider credentials out of shell commands, hooks, and MCP subprocesses
# — except Claude Code refuses to combine this hardening with bypass-permissions
# mode. When this launch is asked for --dangerously-skip-permissions, opt out of
# the scrub for that run only (normal runs keep it). Bypass + no scrub means the
# model can run any command with full env visibility — that's the tradeoff of
# choosing bypass mode with a third-party model.
$deepseekEnvScrub = "1"
if ($args -contains "--dangerously-skip-permissions") {
    $deepseekEnvScrub = "0"
}
$env:CLAUDE_CODE_SUBPROCESS_ENV_SCRUB = $deepseekEnvScrub

# modelPicker/replaceBuiltInOptions hides native models so one can't be
# picked while ANTHROPIC_BASE_URL points at DeepSeek (DeepSeek can silently
# remap a native name to a different model instead of failing).
# switchModelsOnFlag:false mitigates an observed DeepSeek model-id write into
# NORMAL settings.json. It held across repeated tests but is not a guarantee;
# verify the file after use. Details: docs/sources.md.
#
# Only deepseek-flash variants are listed — DeepSeek's own current Claude
# Code integration guide no longer documents deepseek-v4-pro for this path
# (it's still an independently served model via the API in general, just not
# part of the official Claude Code setup as of 2026-09-12). Don't add it back
# here without first re-verifying it against current official guidance; a
# smaller, truthful picker beats a misleading one.
$deepseekSettings = '{"switchModelsOnFlag":false,"modelPicker":{"replaceBuiltInOptions":true,"options":[{"model":"deepseek-flash[1m]","label":"DeepSeek V4.1 Flash","description":"Primary DeepSeek model, native multimodal, 1M context"},{"model":"deepseek-flash","label":"DeepSeek V4.1 Flash (fast)","description":"Same model, standard context window — faster/cheaper for short tasks"}]}}'

claude --settings $deepseekSettings @args
