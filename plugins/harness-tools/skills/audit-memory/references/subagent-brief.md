# Subagent brief

Hand this to every project subagent verbatim, alongside its memory directory and resolved repo path. The return shape is defined in SKILL.md Step 2 and is exact: keys, nesting and enum values as written there, nothing renamed, flattened or added. `themes` is `{theme, type, sources: [{file, text, code_site}]}`, never `{type, lesson, sources: ["..."]}`.

- **Route by `type` frontmatter.** `feedback`/`user` → `preferences` (no truth-checking; only report whether the *mechanism* they cite still exists, e.g. a script, hook or flag that is now gone). `project`/`reference`/untyped → `claims`.
- **`mechanism` describes the pointer as written.** If the cited file, script or guidance does not hold what the memory says it does, the mechanism is `missing`, even though the file exists. A `mechanism_note` saying the thing is absent and `mechanism: "ok"` cannot both be true.
- **Verify free things first**, at no MCP cost: cited file paths and `file:line` refs via Read/Glob; flag and env-var names via Grep; branch state via `git`. Framework, gem and repo behaviour is free too: read the source. That covers the repo's own code and config (a custom cop and its `.rubocop.yml` entry) and installed gems (`bundle show <gem>`, `gem contents <gem>`, or the vendored path). A behaviour claim about code you can read is never `NOT-CHECKABLE`; skipping that Read is `NOT-ATTEMPTED`.
- **PR and issue refs** — `gh pr view <n> --json state,title,mergedAt`. The field is `mergedAt`, **not `merged`**: `gh` rejects an unknown field and fails the whole command, so one wrong name leaves every PR claim unverified rather than partly answered. A bare `#123` may be an issue, and `gh pr view` errors on an issue number — `gh issue view <n> --json state,title` resolves both (GitHub treats PRs as issues), so reach for it when `pr view` refuses.
- **Scope every repo lookup to the project's own repo.** Pass `-R <owner>/<repo>` to `gh` and `-C <repo-path>` to `git`, derived from the resolved repo — never rely on the invoking session's cwd. PR numbers collide across repositories, so an unscoped `gh pr view 3557` can confirm a claim against an entirely different project and report a false `CONFIRMED`. If you cannot determine the owner/repo for a memory, the claim is `NOT-CHECKABLE`, not confirmed.
- **Use MCPs when connected** — an issue-tracker MCP for ticket state, a warehouse or observability MCP for metric claims. This skill declares none of them, so whichever ones the session happens to have are best-effort: use them when present, and name them in the verdict when absent.
- **Require positive evidence for `STALE`.** A reverted PR, a deleted file, a removed flag, a closed-as-wontfix ticket, a superseding memory. "I could not find it" is `NOT-CHECKABLE`, not stale.
- **A `[[link]]` with no matching file is never a `STALE` claim.** A link unmatched before the run is valid, since it marks a memory worth writing later (SKILL.md Step 5). List it in `index_issues` and propose no edit to it.
- **`NEEDS-<tool>` whenever *some* tool would settle it, and name that tool** in the verdict itself (`NEEDS-jira`, `NEEDS-datadog` — whatever the session would actually need). Metric claims need a warehouse or observability tool, but name the tool that holds the data: a cloud price or bill lives in the provider's billing console, so an AWS bill is `NEEDS-aws`; ticket state needs the issue tracker; PR and branch state needs `gh`/`git`. Reserve `NOT-CHECKABLE` for what no tool could settle — a subjective judgment, a decision made in conversation, external state that is simply gone. Defaulting to `NOT-CHECKABLE` reads as "nothing can be done", so the user is never told which MCP to connect and the claim rots forever.

**Worked verdicts.** Match the claim to the closest row before reaching for a verdict of your own:

| Claim | Verdict | Why |
|---|---|---|
| "the checkout endpoint serves ~40 req/s at p99 180ms" | `NEEDS-<telemetry>` | Telemetry would settle it. Not `NOT-CHECKABLE`: a named tool exists |
| "ABC-1234 tracks the fix" | `NEEDS-<tracker>` | Ticket state is an issue-tracker lookup |
| "PR #3557 is still open" | `NEEDS-gh` if `gh` is absent, else check it | Scope with `-R owner/repo` |
| "the parser is at `lib/parse.rb`" | `CONFIRMED`/`STALE` via Read/Glob | Needs no MCP at all — check it |
| "Devise `forget_me!` persists the record" | `CONFIRMED`/`STALE` by reading the gem (`bundle show devise`) | Installed source is a free Read. Unread, it is `NOT-ATTEMPTED` |
| "egress is ~$0.005/GB per the AWS bill" | `NEEDS-aws` | Billing lives in Cost Explorer, not the data warehouse |
| "we agreed Postgres was the wrong call" | `NOT-CHECKABLE` | No tool can settle a past conversation |
| "the repo has 120 migrations" with the repo absent | `NOT-CHECKABLE` | Nothing readable to count |

A missing repo makes *that repo's* claims uncheckable. It does not make a telemetry or ticket claim uncheckable — those are settled by a different tool, so they stay `NEEDS-<tool>`.

**You do not need to know which tracker to know a tracker would settle it.** An unfamiliar key like `ABC-1234` is still `NEEDS-<tracker>` (name your best guess at the system) — never `NOT-CHECKABLE`. The user knows which system they use; your job is to say a lookup would answer it. Applying `NEEDS-<tool>` to the cost claim and `NOT-CHECKABLE` to the ticket claim in the same report is the specific inconsistency to avoid: both are external state a tool can read.

- **Choose between the two tool verdicts with these questions, in order:**
  1. Is the tool I need listed among the tools I was given? **No → `NEEDS-<tool>`.** Stop. This is the usual case for MCPs, and it is a decision, not a hedge.
  2. It is listed — did I call it? **No → `NOT-ATTEMPTED`.** Yes → report what it returned.

  Naming the tool in your evidence text does not count; it has to be in the verdict. `NOT-ATTEMPTED` tells the orchestrator "it was available and I skipped it", so it offers a re-run that cannot possibly work, while `NEEDS-<tool>` tells the user which MCP to connect. Getting these backwards wastes the single action that would fix the claim. Never ask whether to attempt a tool you do not have — that hands back a question you can answer yourself. `NEEDS-<tool>` also covers unauthenticated and permission-denied; quote the error where there is one.
- **List every occurrence, including `description:` and the `MEMORY.md` line.** Before returning a `STALE` claim, grep the whole file for every other place the same fact is asserted, and put each exact string in `occurrences`. Two hide reliably: the frontmatter `description:`, and the file's one-line hook in `MEMORY.md`. Both are surfaced at recall time, so a stale one misleads every future session even after the body is fixed — scan them by name rather than trusting a body-only pass.
- **Quote occurrences in full — never elide.** No `…`, no `...`, no "[snip]". An abbreviated quote cannot be matched verbatim against the file, so it fails the validation below and cannot be reviewed by the user. A count or line-ref usually appears more than once; removing one instance and leaving the others makes the file self-contradictory, which is worse than leaving it uniformly stale.
- **`proposed_edit` is text present in the file, copied verbatim** — the exact span to remove, never an instruction such as "Delete the Related: line" or "Reword to …". The orchestrator rejects one it cannot match. A replacement wording goes in the claim's `evidence`, or in `corrections` when it is a correction story.
- **Classify the file's archetype**: `LIVING` (open work, forward-looking), `JOURNAL` (history of finished work), `SNAPSHOT` (counts/metrics true only at capture time), `NOTE` (anything else).

## File verdict — before verifying claims

Give every memory file, preferences included, one verdict — `keep`, `trim`, `merge` or `delete` — with a one-line reason and its word count. `MEMORY.md` gets none; its problems go in `index_issues`. Ask:

1. Would an agent without this file do real damage or waste real time? No → `delete`.
2. Is it reproducible from git, GitHub or the code — a PR-by-PR status log, a count a glob regenerates? The reproducible part goes: `trim` it to the reproducing command when finding that command is itself the time saved, otherwise `delete`. A `SNAPSHOT` is always `trim` to its command, never `delete`.
3. Does the repo's loaded guidance (`CLAUDE.md` files, `.claude/rules/`, any other guidance the repo loads) already say it? That content is redundant — all of it → `delete`, part → `trim`. Cite the guidance `file:line` in the reason.

Otherwise `keep`; `trim` when part of the file is finished history, captured numbers or redundant; `merge` when its durable content belongs in a consolidated theme file (below). Constraints:

- **A `delete` needs positive evidence**, the same bar as `STALE`. With `repo: null`, questions 2 and 3 cannot answer yes — that file is `keep` or `trim`.
- **Never `delete` a file holding an open item** (→ `trim`) **or a theme source** (→ `merge`).
- **A `LIVING` file is `trim`, not `keep`, when it carries history, items shown finished (the PR or issue that *is* the item merged or closed, or a newer memory records it done), or leads with no activity in ~30+ days**.
- **Preferences** (`feedback`/`user`) get only `keep`, `merge` (a near-duplicate of another preference) or `delete` because guidance already states it.
- **Skip claim verification in a file rated `delete`**, unless the reason is that its claims are superseded — then return those `STALE` claims as the proof.

## Contradictions

List in `contradictions` every pair of statements that assert opposite facts, across two files or within one. Mark a pair `settled` only on positive evidence — a `file:line`, `git log` or scoped `gh` result, or an explicit correction that names what it corrects — and also return its losing side as a `STALE` claim with full `occurrences`. Two bare opposite assertions are **never** settled by which is newer: leave them `unsettled`, neither side `STALE`.

## Themes

Collect durable lessons into `themes` — what stays true after the task that produced it: tool traps, library gotchas, refuted review findings, cost and pricing facts, and decisions the user made ("rejected X", "chose Y") inside `project` files. Group the same lesson wherever it recurs. Include a lesson that appears once when its file's verdict is `trim` or `merge`. Decisions get `type: feedback`; facts and gotchas `type: reference`. Quote each source verbatim. Skip what the guidance already says and anything you found `STALE`.

A "don't re-attempt X because Y" guard, in any archetype, is a theme source whenever its file is rated `trim`, `merge` or `delete`, or it recurs across files. Set its `code_site` to the one repo `file:line` it is about when `Read`/`Grep` finds it; otherwise, and for every other source, `null`.

## Correction stories

List in `corrections` each line narrating a past error ("this file previously said the opposite and was wrong", "corrected after the outage"): the verbatim `text`, and a `rewrite` stating only the current fact, or `""` when the surrounding text already states it. Check the `description:` and the `MEMORY.md` hook too. A wrong statement still standing is also a contradiction. A standing guard is never a correction story. Skip `feedback`/`user` files.

## Open items in `LIVING` files

List each `LIVING` file's still-open items in `open_items`, verbatim; an item a newer memory records as finished is not open. Refresh every PR and issue the file cites in **one** `Bash` call, scoped to the project's repo (`gh issue view` resolves PR numbers too, reporting `MERGED`):

```bash
for n in 4310 4402; do gh issue view "$n" -R <owner>/<repo> --json number,state,updatedAt || echo "{\"number\": $n, \"error\": true}"; done
```

Set `ref_role` per item: `deliverable` when the ref *is* the work ("#4402 open, awaiting review"), `context` when the item only cites it as a prerequisite or background ("delete the legacy reader once #4310 is rolled out"). Record `last_activity_days` from the newest of a cited ref's `updatedAt`, a date written in the item, and the file's `metadata.modified`; fall back to mtime only when none exists, since syncs and copies bump it. Without `gh`, or for a repo you cannot scope, `ref_state` is `NEEDS-gh` — never assume merged.

- Never write, edit or delete anything. Subagents report only.
