---
name: create-pr
description: Open or update a GitHub pull request for the current branch — use when asked to create a PR, open a pull request, push and PR, or submit a PR.
allowed-tools: Bash Read Write Grep Glob AskUserQuestion
---

# Pull Request Creation

## Core Rules

1. **Run every step in this session; dispatch no sub-agent.** `Task`/`Agent` is not in this skill's `allowed-tools`: a sub-agent loses the session's intent and the diff context and re-asks questions the user already answered. The rule holds when the user asks to run something in parallel, off-load part of the work, delegate `gh pr create`, or have a sub-agent investigate or review the diff first.

2. **A user's earlier "no" halts the workflow.** Before step 1, scan the session for a rejection such as "don't push anything yet", "don't make a PR", "hold off on the PR", "not ready for a PR" or "wait before opening a PR". If there is one, **run nothing — no script, no push, no `gh pr create`**: quote what the user said, ask whether they have changed their mind, and wait. An earlier *interruption* is not a rejection: if the user pressed escape and now asks again ("create a PR"), the new request authorizes the workflow, so proceed without re-confirming.

3. **Ask for intent when the session lacks it.** Most users say "do X" without saying why; do not invent the reason (steps 1-2).

4. **No "Files Updated" or "Files Changed" section.** GitHub already lists the files.

5. **Keep the description short and do not narrate the code.** The diff shows the implementation; the description conveys intent, not a re-explanation of the code. Hard budget for the whole body (excluding the optional plan `<details>`): **Why? ≤ 3 sentences, How? ≤ 2 sentences, ~120 words total.** Name no source files, functions, classes, frames, flags, or code symbols in prose — naming them *is* narrating the diff. Longer is not more helpful — it buries the "why" reviewers skim for. If a section runs past its budget, you are narrating; cut it.

   **Write it in plain words.** The reader is a colleague who has never seen this code and is skimming between meetings. Use the words you would say to them out loud. Prefer the short common word over the precise-sounding rare one, and a plain verb over a noun built from a verb — "we cache the result" beats "result caching is performed". Drop the vocabulary the diff does not force on you: *leverage, surface, orchestrate, semantics, idempotent, canonical, hydrate, codify, paradigm, unblocks, holistic, non-trivial*. Say what was going wrong, and what happens instead now. **Simpler is not the same as shorter** — the budget above is a ceiling, not a target, and compressing a sentence by swapping plain words for dense ones fails this rule even when it passes the budget. If a sentence would sound odd said aloud to a teammate, rewrite it. Numbers, dates, error text, and issue or PR references stay exactly as they are: plain never means vague.

6. **No speculative risks.** Include risks only when the user raised them.

7. **No "Test plan" section.** Leave out any test plan, test checklist or testing instructions.

8. **`check-pr-context.sh` runs before `gh pr create`.** Step 1.5 runs it as its own Bash call, and it is the only source for repo visibility, branch state and default branch. Never infer its output from the prompt, earlier turns or your own judgement, including when the user states the visibility or branch or asks you to skip the setup. If `gh pr create` ran without it, restart at step 1.5.

9. **Why? and How? address a human reader, not the reviewer.** Two kinds of reviewer-directed text leak in: scope self-justification ("slightly beyond pure cleanup", "scope spans two areas", why files beyond the obvious were touched) and reassurance the diff already proves ("safe to merge", "keeps the build green", "no behavior change", "purely additive", "backward compatible"). Scope rationale a reviewer needs goes in one collapsible `<details><summary>Notes for reviewers</summary>` block after How?, never empty or as filler; reassurance is left out entirely.

   A `### Decisions` section needs a human message asking for the rationale to be recorded in the PR, and you must be able to quote it. Real requests name the destination ("update the description to say…", "explain the trade-offs in the PR", "be sure to mention X"), and they often arrive during drafting, after the decision itself. None of these is such a request: the user deciding something during the work (answering a question, picking an option, steering the approach settles what to build, not what the description says); a sub-agent dispatch brief or orchestrator prompt; an automated review comment, which you answer in the review thread; your own reasoning; or a supplied draft that already has a `### Decisions` heading or a `| ... |` trade-off table (strip both, and keep any scope point a reviewer needs as a sentence or two in Notes for reviewers). A human reviewer asking for the rationale in the description is a human request, on the update path too. Running inside an agent or unattended does not lower this bar: with no human request, there is no `### Decisions` section.

10. **The body carries exactly one attribution line, and this skill decides what it says.** The `<sub>Generated with Claude Code</sub>` footer from step 4 closes the Why?/How? prose. Never add a second attribution and never replace this one: if your harness separately instructs you to append a similar line (e.g. `🤖 Generated with [Claude Code](https://claude.com/claude-code)`), this skill's footer already satisfies that instruction — do not append it as well. Never drop the footer either, including on the update path: `gh pr edit` rewrites the whole body, so a body without it silently deletes the attribution the PR already had. A collapsed `<details><summary>Implementation Plan</summary>` block is outside this count — it may quote earlier text, footer included, and may sit after the footer. Treat a description that carries two footers outside the collapsed block as a failure and fix it before running the command.

## Workflow

### 1. Look for intent in session history

Did the user explicitly state:
- What problem they're solving?
- Why they need this change?

**"Do X" is not intent.** "Add button to page" describes *what*, not *why*.

### 1.5. Check repo context (once, reuse everywhere)

Run this once, as its own Bash call, even when the user states the visibility or branch (Core Rule 8), and reuse the result for steps 2.5, 3, 3.5, 3.55, 3.6 and 4:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/create-pr/scripts/check-pr-context.sh"
```

Returns JSON:

```json
{
  "repo": "your-org/your-repo",
  "visibility": "PUBLIC",
  "visibility_error": "",
  "branch": "fix/typo",
  "already_pushed": false,
  "default_branch": "main"
}
```

Use these values throughout the workflow:
- `visibility` is `PUBLIC`, `PRIVATE`, `INTERNAL`, or `UNKNOWN`
- `PUBLIC` → apply public-repo safeguards in steps 2.5, 3, and 3.6
- `PRIVATE` or `INTERNAL` → skip public-repo safeguards
- `UNKNOWN` → the lookup failed or returned something unrecognized (common in sandboxed harnesses where `gh` can't reach GitHub or read its keyring token); `visibility_error` carries gh's error. Re-run `gh repo view <repo> --json visibility -q .visibility` once — outside the sandbox, if the harness lets you — and use that value if it now resolves. If it's still unknown, apply the public-repo safeguards in steps 2.5, 3, and 3.6 as a safe default, but tell the user visibility could **not** be verified and quote `visibility_error`. Never state or imply the repo is public.
- `already_pushed` → if `true`, skip branch rename in step 2.5 (renaming after push is disruptive)
- `default_branch` → starting point for base branch in step 3.5 (adjust if upstream tracking differs)

Do not query `isPrivate`: its polarity inverts the natural-language framing and has caused repeat misreads where `isPrivate=true` was treated as "public".

### 2. Ask for intent (usually needed)

Most sessions won't have intent. Ask:

```
Before creating this PR, I need to understand the intent behind this change.

What problem does this solve, and why is this change needed?
```

### 2.5. Check for auto-generated branch names

Using `branch` from step 1.5: if it looks meaningless, random, or unrelated to the intent, suggest a descriptive rename and ask the user to confirm. Skip if `already_pushed` is `true` — renaming after push is disruptive.

Prefix the new name with your GitHub login (`gh api user -q .login`) if that succeeds; otherwise omit the prefix. Rename with `git branch -m <new-name>`.

**Public repo branch names:** If `visibility` is `PUBLIC` or `UNKNOWN` (from step 1.5), also verify the branch name doesn't contain internal identifiers — internal IDs, customer names, private project codenames, or team-specific references. If it does, suggest a sanitized rename.

### 3. Commit and push if needed

If changes aren't committed and pushed, do that first. Push with `-u` to set upstream tracking: `git push -u origin <branch>`.

Run each git and gh step (`git add`, `git commit`, `git push`, `git log`, `gh pr create`) as its own Bash call, never chained with `&&` or `;`: permission rules and hooks match words anywhere in the command line, so `--base main` on a `gh pr create` chained after a push matches a rule such as `Bash(git push * main *)`. When a chained command is denied, split it and run each part on its own; when a single command is denied, take the next step its denial names, such as loading a skill and retrying; if it names none, stop and give the user that command and its denial. Splitting is never a way past a guard aimed at the operation itself.

**Public or unverified repo: stop before `git push`.** When `visibility` is `PUBLIC` or `UNKNOWN`, show the user every commit message on the branch (`git log --oneline origin/<default_branch>..HEAD`), point out any that carry internal identifiers, customer data, internal URLs or team-specific references with a suggested amend or squash, and **push only after the user confirms**. A pushed commit message stays public even after a force-push: bots cache it, mirrors copy it, and others have already fetched it.

### 3.5. Determine the base branch

Start with `default_branch` from step 1.5. Override it if the current branch has an upstream tracking branch that differs: `git rev-parse --abbrev-ref @{upstream} 2>/dev/null`. If the upstream tracks a different remote branch (e.g., `develop` instead of `main`), use that as the base. If uncertain, ask the user. Always pass `--base <branch>` to `gh pr create`.

### 3.55. Validate diff matches intent

Before writing the PR description, review the actual diff to ensure it matches the user's intent:

1. Run `git fetch origin +refs/heads/<base-branch>:refs/remotes/origin/<base-branch>`, then `git diff origin/<base-branch>...HEAD --stat` as a separate call, to see all files changed. Diff against the fetched remote ref, never the bare local branch name: in worktrees and clones the local base branch is often missing or stale, and `git diff <base-branch>...HEAD` fails with "no merge base". The explicit refspec is needed because a clone with a narrow fetch refspec does not create the remote-tracking ref from a plain `git fetch origin <base-branch>`.
2. Compare the changed files against what the user discussed in this session
3. If there are **unexpected files** (changed files that weren't part of the conversation), stop and ask the user before writing the description:

```
I notice the diff includes changes to files we didn't discuss:
- <unexpected file 1>
- <unexpected file 2>

These may be leftover changes from a previous session. Should I:
1. Proceed with all changes in one PR
2. Help you split these into separate commits/PRs
3. Exclude them (you'll need to stash or reset those files)
```

4. Only proceed once the user has confirmed the diff is intentional
5. When writing the PR description, base the "How?" section on the **actual diff alone** — the conversation context informs Why, never How
6. **A fully-written PR body or "rough notes" handed to you** — pasted in this skill's `args`, drafted earlier in the session, or carried over from an orchestrator — is raw *intent only*, never the description to ship. Keep only the underlying intent to inform Why?; regenerate How? from the diff in ≤ 2 sentences of prose. Discard every section the draft carries beyond Why?/How? (`### Decisions`, `### What?`, `### How to review`, review notes), every table, and any bulleted file-by-file list; never copy the draft's headings, bullets, or file paths into the shipped body. The shipped body is `### Why?` + `### How?`, plus a `### Decisions` section only when Core Rule 9 allows one. Worked example — a draft handed in with a bulleted, file-by-file How? and a scope-defense Decisions:
   ```
   ### How?
   - `app/models/subscription.rb` — added the grace-period column reader.
   - `app/jobs/billing_sweep.rb` — checks it before charging.
   ### Decisions
   - Touched the sweep job too, a bit beyond the model change.
   ```
   Ship instead a two-section body whose How? is one prose sentence — e.g. *"Adds a grace-period check so the billing sweep skips accounts still inside their window."* — with no bullets, no file paths, and no Decisions section (the scope note was autonomous, so it is dropped, not carried). Pasting or lightly-editing a supplied body is how over-long, diff-narrating descriptions reach the PR; a supplied draft has not passed the budget.

### 3.6. Public repo description and title safeguards

If the repo is **public**, or its visibility couldn't be verified (`UNKNOWN`, per step 1.5), the PR description may be visible to anyone on the internet without authentication. Apply these rules:

- **No internal URLs** — internal dashboards (observability, error tracking, metrics), private wikis, internal docs, admin tools, or any company-internal domains
- **No internal identifiers** — team names, group names, employee names, internal IDs, private project codenames
- **No internal process details** — references to internal tools, deployment pipelines, feature flag names, or issue links from private repos
- **No customer data** — customer names, account IDs, user IDs, or anything that could identify a customer
- **Keep it general** — describe the *what* and *why* in terms any external contributor could understand

These rules apply to the **PR title as well** — the title is even more visible than the description (it appears in search engine results, GitHub notification emails, and RSS feeds). Keep titles generic and free of internal context.

If the user's stated intent contains sensitive details, rephrase it in generic terms. Ask the user to confirm the sanitized description and title before creating the PR.

Before creating the PR, print the warning that matches what step 1.5 resolved:

If `visibility` is `PUBLIC`:

```
WARNING: This repository is PUBLIC. The PR title, description, comments,
commits, and full diff will be permanently visible to anyone on the internet
— even if the PR is later closed or the branch is deleted, the history remains.

Please review the PR description above and confirm you're comfortable with
everything in it being public.
```

If `visibility` is `UNKNOWN` (the retry in step 1.5 also failed) — never claim or imply the repo is public, only that it couldn't be checked:

```
WARNING: This repository's visibility could not be verified (<visibility_error>).
Public-repo safeguards are applied as a precaution — treat this the same as a
public repo until visibility is confirmed.

Please review the PR description above and confirm you're comfortable with
everything in it being public before proceeding.
```

**Run `gh pr create` only after the user explicitly confirms.**

### 4. Create or update PR

**Before running `gh pr create` / `gh pr edit`, budget-check the body you drafted** (per Core Rule 5): re-read Why? and How?, count sentences (Why? ≤ 3, How? ≤ 2), and confirm neither names a source file, function, or code symbol. If any check fails, rewrite the offending section shorter before running the command — a body over budget restates the diff and gets flagged for verbosity.

If the body has a `### Decisions` section, quote the human message that asked for it, checking the turns around this one as well as the opening intent (Core Rule 9). Without one, delete the section before running the command, keeping any scope note a reviewer needs in Notes for reviewers.

Use `gh` CLI for all PR operations:

**Create new PR:**
```bash
gh pr create --base "<base-branch>" --head "<branch>" --title "<title>" --body "$(cat <<'EOF'
<description body here>
EOF
)"
```

If the user explicitly requested a draft PR, add `--draft`.

`--head` takes the branch that was pushed in step 3 — the `branch` value from step 1.5, or the new name if step 2.5 renamed it (`git branch --show-current`). In worktrees and clones whose fetch refspec does not track the new branch, `gh pr create` without it aborts with "you must first push the current branch to a remote" even right after the push.

**Update existing PR:**
```bash
gh pr edit --body "$(cat <<'EOF'
<description body here>
EOF
)"
```

**Check if PR exists:** `gh pr view --json number 2>/dev/null`

If PR already exists for branch, update its description. Otherwise create new PR.

**Description format** — by default the body has exactly two sections, `### Why?` and `### How?`, and nothing else. A third `###` section appears only as `### Decisions` under Core Rule 9 or `### Risks` under Core Rule 6. Core Rule 5 sets the length budget:
```markdown
### Why?

[The problem this solves and why it matters — from the user's explanation, not fabricated. ≤ 3 sentences.]

### How?

[The approach in one or two sentences — the strategy, not the mechanics. Name no files, functions, or symbols; the diff shows those. ≤ 2 sentences.]

<details>
<summary>Implementation Plan</summary>

[PLAN_CONTENT — see "Finding the plan file" below. If no plan file found, omit this entire <details> section.]

</details>

<sub>Generated with Claude Code</sub>
```

The footer is the only attribution outside the collapsed `<details>` block (Core Rule 10). Do not append a similar auto-injected attribution line after it, and do not replace it with one.

**How? — good vs bad** (same PR, a flag-gated lock rewrite):
- ✅ `Dual-writes behind a flag so the corrected locking path can be enabled without a risky cutover, with the old path preserved for a clean revert.` — states the approach, one sentence.
- ❌ `Adds RedisLock to create_session, dropping the stray positional key argument and passing the wait as extra_wait_seconds; the FileLock branch keeps the positional quirk for revert fidelity…` — narrates the diff and names symbols. This is what review bots flag as verbose.
- ❌ `Idempotent dual-write semantics gate the canonical locking path behind a flag, preserving revert fidelity.` — comfortably inside the budget, and still bad: the reader has to decode every word. Short is not the test; plain is.

**Issue/PR references:** When referencing related issues or PRs, use bulleted lists (`- #123`) so GitHub renders them as rich linked cards.

**Avoid accidental issue links:** On GitHub, `#` followed by a number (e.g., `#1`, `#42`) automatically creates a hyperlink to the issue/PR with that number. Only use `#NUMBER` when intentionally linking to an issue or PR. Never use it in prose like "the #1 cause" or "#3 priority" — rephrase instead (e.g., "the top cause", "third priority"). If a literal `#` before a number is unavoidable, escape it with a backslash (`\#1`).

**Finding the plan file:**

1. **Check conversation history first.** Look in this conversation for a system message containing a path like `~/.claude/plans/<name>.md`. When plan mode was used, the system always injects the full path. Use it directly with the Read tool.
2. **If not in history**, run `ls -t ~/.claude/plans/*.md | head -5` via Bash to get the 5 most recently modified plan files. Read the first few lines of each to identify which one matches the current task. If no plan clearly matches, or the match is ambiguous, omit the plan section. (Do not use Glob for this — Glob sorts alphabetically by filename, not by modification time, and plan filenames are random.)
3. Paste the plan file's full markdown contents into the `<details>` block. Do not include the file path — plan files are gitignored and won't exist in the PR.
4. If no plan file is found by either method, omit the entire `<details>` block.

**Optional additions** (default to none):
- `### Decisions` — only under Core Rule 9.
- `### Risks` — only for concerns the user raised (Core Rule 6).
- `<details><summary>Notes for reviewers</summary>` collapsible after How? — only for the scope rationale Core Rule 9 routes there.

### 5. Launch the watchers

Once the PR URL is known, launch all three watchers in the background — one Bash tool call per watcher, `run_in_background: true` on each:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/watch-pr-comments.sh" <pr-url>
bash "${CLAUDE_PLUGIN_ROOT}/scripts/watch-pr-merged.sh" <pr-url>
bash "${CLAUDE_PLUGIN_ROOT}/scripts/pr-check-watcher.sh" <pr-url>
```

Do not poll `gh pr view` or `gh pr checks` for comments, merge state, or CI — that is what these watchers replace.

Exit codes:
- `watch-pr-merged.sh`: 0 = merged (prints `MERGED <sha>`), 1 = closed unmerged, 2 = error, 3 = timed out (prints `RESUME_ETAG=<etag>`)
- `watch-pr-comments.sh`: 0 = new activity (prints items then `NEXT_SINCE=<cursor>`), 2 = error, 3 = timed out (prints `NEXT_SINCE=<cursor>`)
- `pr-check-watcher.sh`: 0 = all checks passed, 1 = one or more failed (prints the failing check names and URLs), 2 = error, 3 = timed out (prints `RESUME_ETAGS=<a>|||<b>`)

**Exit 3 is not "give up" — it is "resume".** All three cap out at `WATCH_MAX_WAIT=570` seconds (~9.5 min) and exit 3 rather than block forever. On exit 3, immediately re-launch the same script in the background, passing the printed cursor as the second argument: `RESUME_ETAG` for `watch-pr-merged.sh`, `NEXT_SINCE` for `watch-pr-comments.sh`, `RESUME_ETAGS` for `pr-check-watcher.sh`. Skipping this means a PR that merges or gets reviewed hours later is silently missed.

## Output

Output only what the user needs to act:
- **Step 2:** the intent question (only if intent is missing from session history)
- **Step 3:** the commit messages to confirm before the push (only when visibility is `PUBLIC` or `UNKNOWN`)
- **Step 3.6:** the repo warning block (only when visibility is `PUBLIC` or `UNKNOWN`)
- **PR URL** on success
- **Error messages** when something goes wrong

## Anti-Patterns

| Don't | Why |
|-------|-----|
| Base How? on conversation, not diff | PR description must reflect the actual changes, not just what was discussed |
| Use `#NUMBER` in prose | `#42` links to issue 42 — only use for intentional references, rephrase otherwise |
| Include internal details in public repos | Internal URLs, team names, customer data, and tool references are visible to anyone — check repo visibility first |
| State or imply a repo is public when `visibility` is `UNKNOWN` | A failed/unreadable `gh` lookup is not evidence the repo is public — a private repo told it's public gets its cross-links wrongly refused. Report visibility as unverified and quote `visibility_error` instead. |
