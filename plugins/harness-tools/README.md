# harness-tools

Meta-tools for running Claude Code well: audit your permission allowlist, fix local toolchain gaps, analyze usage costs, and prune stale saved memories.

Part of the [`fin-2x`](../../README.md) marketplace.

## Install

```
/plugin marketplace add intercom/2x-skills
/plugin install harness-tools@fin-2x
```

This plugin used to be called `claude-code-tools`. Claude Code now reserves plugin names that start with `claude-`. If you have the old one installed, remove it and install `harness-tools`:

```
/plugin uninstall claude-code-tools@fin-2x
/plugin install harness-tools@fin-2x
```

## Skills

- **[permissions-analyzer](./skills/permissions-analyzer/)** — Vets a Claude Code permission allowlist against a GREEN/YELLOW/RED safety model and merges the safe entries into `~/.claude/settings.json`. Runs on top of the built-in `/fewer-permission-prompts` scan, adding a RED override that never auto-allows shell interpreters or package-manager executors (`npm`, `uv`, `bundle`, `npx`, …).
- **[tool-misses](./skills/tool-misses/)** — Scans recent Claude Code sessions for `command not found` errors and BSD/GNU incompatibilities on macOS, fixes them via Homebrew, and, where a verified configuration source exists (a Brewfile, a setup script), adds a one-line CLAUDE.md pointer to it rather than an inventory of tools.
- **[cc-cost-analysis](./skills/cc-cost-analysis/)** — A framework, ready-to-use query shapes, and cost-model formulas for analyzing Claude Code usage costs from exported OpenTelemetry data (per-user spend, expensive sessions, context bloat, model/token breakdowns).
- **[audit-memory](./skills/audit-memory/)** — Saved memories are point-in-time observations, and a memory that was true when written becomes a confidently wrong instruction to every future session. `/audit-memory` first decides which files should exist at all (keep, trim, merge or delete, in one table you approve), consolidates lessons repeated across files into new theme files, then verifies each remaining claim against current code, PRs and tickets and archives the stale ones with your approval. It snapshots every file before touching it, never truth-checks a stated preference, and reports a claim it could not check as `NEEDS-<tool>` rather than as stale — absence of evidence never becomes evidence of staleness.

## Hooks

`harness-tools` installs opt-out nudge hooks (all non-blocking — they only inject a context reminder):

- A `PermissionRequest` counter plus a `PostToolUse` hook that suggests `/permissions-analyzer` after you've been prompted for approval several times in a session. Question and plan-approval dialogs, and prompts in auto or bypass-permissions mode, don't count: an allowlist can't remove those.
- A `PostToolUse` hook that suggests `/tool-misses` when a genuine `command not found` or BSD/GNU incompatibility shows up in command output.

Silence either with `/permissions-analyzer disable` / `/tool-misses off` (re-enable with `enable` / `on`).

## License

MIT
