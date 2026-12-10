# Changelog

All notable changes to the `test-tools` plugin are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.0] - 2026-12-10

### Changed

- `fix-flaky-tests` — a fix now needs a closed mechanism: the failing assertion traced to the source or test line that produces it. Matching a category ("looks like state poisoning") is no longer enough to open a PR.
- A longer timeout, a bigger sleep, a looser wall-clock bound, or asserting on the best of several attempts is never accepted as the whole fix. For a cache-TTL flake that means an in-memory cache on a frozen clock, not a longer TTL.
- The infrastructure fast-exit counts only connection- and resource-level errors. Assertion failures spread across many files point to a shared code or fixture break, not infrastructure.
- History and skip checks read from the fetched remote default branch instead of the local checkout, so a stale clone can no longer make a test look missing or a skip look absent.
- The recurrence search is scoped to the issue tracker's repo and matched on the file path, instead of searching all of GitHub by file name.
- Buildkite: find the failing job from its link or a failed-state job listing, and follow `retried_in_job_id` to an auto-retried job's logs instead of matching by job name. CircleCI examples use the hosted MCP server's tool names.
- Shorter skill description, which now also covers advisory questions about a flaky test.

### Removed

- The `UserPromptSubmit` hook that keyword-matched every prompt to nudge the model toward the skill. It started several processes on every prompt, including prompts that had nothing to do with tests, and the skill description now covers the phrasings it existed to catch.

## [0.2.0] - 2026-09-17

### Changed

- `fix-flaky-tests` — no longer asks for a local test run. A local pass says nothing about a flake that only happens on CI, so ordering and state-poisoning flakes are diagnosed from the failing shard's test list in the CI log instead.
- An invocation with no user to ask for the CI error now aborts with a fixed message rather than producing a diagnosis, a PR, or an issue comment from code reading alone.
- Wrong-value flakes are attributed to shared state, ordering, and wall-clock timing rather than to load or parallelism, which only ever produce timeouts and out-of-memory kills.

## [0.1.0] - 2026-07-09

### Added

- Initial release of the `test-tools` plugin.
- `fix-flaky-tests` skill — investigates and fixes flaky or intermittently-failing tests across frameworks (RSpec, Jest, pytest, Go test, …) and CI systems (Buildkite, CircleCI, GitHub Actions, …), with progressive discovery, a framework-agnostic classification model, and CI-as-the-only-verification discipline.
- A `UserPromptSubmit` hook that auto-loads the skill on flaky-test phrasing the description alone would miss (advisory questions, disputed issue closures).
