# CI Provider: Buildkite

How to fetch the failing job's logs and the error message — the input the HARD GATE in
`SKILL.md` requires before any classification. Buildkite is the log source for repos with a
`.buildkite/` directory.

## Fetching the error

Use your Buildkite tooling of choice (the Buildkite API, a Buildkite MCP server, or the
`buildkite` CLI) to read the failing job's logs directly:

```
- find the failing job's id: take it from the job link in the issue or CI URL. A test that
  passed on an in-process test retry (e.g. rspec-retry) leaves its job `passed`, so a job-state filter cannot find it;
  only a job that failed outright turns up when you list the build's jobs filtered to
  failed / timed_out / expired. With neither, the CI error is not in hand (HARD GATE).
- fetch that job's log output and search it for the error message, seed, and spec/test list
```

On Buildkite's hosted MCP server, `get_build` returns no jobs: list them with `list_jobs`
and pass the job's id as `job_id` to `search_logs`.

Parse out: exception class + message + backtrace, total failed-test count, and which
unique files are affected (the count of distinct files drives the infra fast-exit in
`SKILL.md`).

## Auto-retried jobs (common gotcha)

When a job fails and is auto-retried, Buildkite attaches the logs to the **retry** job (a
new UUID), and searching logs on the original UUID returns "job not found". When that
happens, list the build's jobs with no state filter and with retried jobs included (on the
hosted MCP server: `list_jobs` with `include_retried_jobs: true` and `detail_level: "full"`,
since the summary level omits the retry fields). The original job carries `retried: true`
and a `retried_in_job_id`; fetch logs from that id. Don't match the retry by job name:
parallel and matrix steps repeat names.

## If logs are unavailable

API not connected, timing out, logs expired, or the log search returns nothing useful — the
branch depends on whether a user can answer (see the HARD GATE in `SKILL.md`).

**Interactive caller** — ask the user to paste the error verbatim:

> I couldn't get the CI error from Buildkite (reason: …). Can you paste the exception and
> backtrace from the failing job, or check that Buildkite access is configured so I can
> fetch it?

A user-pasted error is equivalent to a Buildkite-fetched one for the HARD GATE.

**Headless caller** (no interactive user to answer — an automated or scheduled invocation
with nobody to ask; if unsure, assume headless) — do NOT ask a user who will never answer. It
is 100% unsafe to proceed: return the **CI-Logs-Unavailable Abort** from `SKILL.md` and stop
(no diagnosis, no PR, no comment).

Do not retry failing Buildkite calls more than twice in a session. Code-only analysis is
never an acceptable substitute.

## `cancel_running_branch_builds` limitation (affects A/B verification)

Buildkite's `cancel_running_branch_builds` setting kills all but the latest build on a
branch. Consequences for measurement-driven verification (`references/ci-only-flakes.md`):

- A "with fix" and "without fix" build cannot run simultaneously on the **same** branch.
- Pushing a new commit while a build runs kills the previous build.
- Comparing two variants **requires separate branches**, each kept untouched while builds run.

## Listing default-branch builds (for unrelated-failure triage)

To establish whether a failure pre-exists your PR, list recent builds on the default
branch (filtering by that branch name) and check whether the same test is failing there.
See `references/handling-unrelated-ci-failures.md`.
