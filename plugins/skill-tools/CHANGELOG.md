# Changelog

All notable changes to the `skill-tools` plugin are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.0] - 2026-12-10

### Added

- `skill-review` — the Test Coverage reference now judges whether an eval suite is any good, not just whether one exists. Each case should pin one contract point (routing, tool contract, decision rule, or guardrail), name the edit that would break it, and assert something observable. It also covers how many contract points a skill should have, when to strengthen an existing case instead of adding one, and when to prune. A case that protects nothing is a new `dead-weight-eval-case` finding.
- `in-context-poll-loop` (Cost): a skill that waits on an external change by spending model turns ("sleep 30, then check again") instead of a blocking flag, a shell-side wait, or the Monitor tool.
- `unjustified-subagent-handoff` (Content Quality): a skill that hands sequential work to a subagent when the main loop needs the result, losing session intent at the handoff.
- Hooks checks for `async: true` on a hook whose output or side effect something reads, Claude and Codex hook configs that have drifted apart, output JSON built by string interpolation, an early exit that leaves stdin unread, raw-payload prefilters that miss JSON-escaped whitespace, and dedup markers keyed too broadly for subagents.
- Every finding type now has a fixed `finding_type` name in its reference file, so the reviewer no longer has to make names up.

### Changed

- Test Coverage no longer asks for an eval for every rule. On a modified skill it only looks at guardrails in files the change touches, files one finding listing them, and marks it Major only when a guardrail protects something destructive or irreversible. The separate "add a pressure variant" finding and the eval-ID-sequence and structural-mirror nits are gone.
- A tool missing from `allowed-tools` is no longer a finding. `allowed-tools` pre-approves tools; it doesn't restrict which ones a skill can call.
- The description is shorter, and the category-boundary notes in `SKILL.md` point at the reference files instead of repeating them.

### Fixed

- The hook configuration example in the Convention reference now uses the nested `hooks.json` format Claude Code reads.

## [0.2.0] - 2026-09-17

### Added

- `skill-review` — a Hooks category (`references/hooks.md`) that judges whether a hook shipped with a skill is justified at all, using a deterministic-gate test, and whether it is well built: narrow matcher, cheap short-circuit, correct block convention, no heavy synchronous work, no duplication. The rubric is now eight categories.
- New finding types: a discipline rule written in a form too soft to hold, a description that inlines workflow steps, a guardrail eval that only exercises the compliant path, trigger evals on a skill that cannot auto-fire, `disable-model-invocation` breaking a scheduled skill, a retired model ID or superseded API parameter, and four instruction anti-patterns that cost tokens on a frontier model without changing behaviour.

### Changed

- A missing Response Style section is no longer a Cost finding — output style comes from the harness and user settings, not from each skill restating it.
- `no-op-instruction`'s fix now points at a checkable bar instead of suggesting a stronger-sounding word, which was itself one of the anti-patterns above.

### Fixed

- `procedure-smell-with-consequence` is now declared in the Content Quality reference, which the output contract had been citing without it existing there.

## [0.1.0] - 2026-07-02

### Added

- Initial release of the `skill-tools` plugin.
- `skill-review` skill — reviews Claude Code skills against a closed 7-category quality rubric with structured JSON output and a determinism contract.
