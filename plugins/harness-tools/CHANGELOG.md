# Changelog

All notable changes to the `harness-tools` plugin, formerly `claude-code-tools`, are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.4.0] - 2026-12-12

### Changed

- Renamed the plugin from `claude-code-tools` to `harness-tools`. Claude Code reserves plugin names that start with `claude-`, so the old name failed `claude plugin validate`. Existing installs need `/plugin uninstall claude-code-tools@fin-2x` then `/plugin install harness-tools@fin-2x`. The skills and hooks are unchanged.

## [0.3.0] - 2026-12-10

### Added

- `audit-memory` — before checking any claim, every memory file now gets a keep, trim, merge or delete verdict in one table you approve at once, shown with the corpus size before and after. Lessons repeated across files are merged into new theme files (created so they can never overwrite an existing memory), files of open work are cut down to their open items, contradicting statements are settled from evidence or put to you, and story-style corrections are rewritten to the current fact. After a large run it offers to regroup `MEMORY.md` and redirects links to files it merged. New references: `theme-pass.md` and `index-and-links.md`.

### Changed

- `tool-misses` — no longer writes an inventory of installed tools into CLAUDE.md. Where a verified configuration source exists (a Brewfile, a setup script), it proposes a one-line pointer to it; otherwise it leaves CLAUDE.md alone.
- `cc-cost-analysis` — the cost model now says to split a model with prompt-size pricing (such as Claude Haiku 5.5 past 100K prompt tokens) into two bands before weighting, to compare models across tokenizer generations on dollars rather than token counts, and that the newest models price a cache read below the usual 0.10x of input. Example queries use current model IDs.
- The permissions nudge no longer counts question or plan-approval dialogs, or prompts in auto or bypass-permissions mode, since an allowlist can't remove any of them.
- Shorter descriptions for `permissions-analyzer` and `cc-cost-analysis`, and shorter text from both nudge hooks.
- Removed the Response Style sections from `audit-memory` and `tool-misses`. How much Claude narrates comes from the harness and your own settings.

### Fixed

- `audit-memory` — a file it could only stub (no shell to remove it) is now logged and reported as pending removal, never as archived. A run on an unconfirmed memory root writes nothing, whatever the invocation pre-approved.

## [0.2.1] - 2026-09-17

### Changed

- `cc-cost-analysis` — new `references/command-attribution.md` for separating genuine command-level waste from wasteful commands that ride along with real work, plus caveats on weighting tokens per model, treating self-reported cost fields as estimates, cache TTL after an idle gap, excluding automated eval traffic, and estimating compaction cost from a call's token signature.

## [0.2.0] - 2026-09-17

### Added

- `audit-memory` skill — verifies saved memories against current code, PRs and tickets, then archives the stale ones with your approval. Never auto-fires; snapshots every file before any write, and treats an unverifiable claim as `NEEDS-<tool>` rather than stale.

## [0.1.0] - 2026-07-09

### Added

- Initial release of the `claude-code-tools` plugin.
- `permissions-analyzer` skill — vets a Claude Code permission allowlist against a GREEN/YELLOW/RED safety model and merges the safe entries into `~/.claude/settings.json`.
- `tool-misses` skill — scans recent sessions for `command not found` and BSD/GNU incompatibilities, installs missing tools via Homebrew, and records availability in CLAUDE.md.
- `cc-cost-analysis` skill — a framework and query shapes for analyzing Claude Code usage costs from OpenTelemetry data.
- Hooks: proactive nudges toward `permissions-analyzer` (after repeated permission prompts) and `tool-misses` (on a detected toolchain failure), both opt-out.
