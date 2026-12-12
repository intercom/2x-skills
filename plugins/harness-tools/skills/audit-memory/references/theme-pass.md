# Theme pass — consolidate durable lessons across files

A `merge` row is decided together with the theme draft it feeds. Work one project at a time, from the subagents' `themes`: memory directories are per project, so a theme file in one is never recalled in another.

## What gets consolidated

- Only what survived verification. Never carry a `STALE` line or the losing side of a contradiction, and settle contradictions (Step 4) before drafting. A `NEEDS-<tool>` line is carried with its caveat ("unverified — needs the telemetry MCP"), since absence of evidence is not staleness.
- Nothing per-task — a PR number, a branch, a status. That belongs to the source's compression or to git.
- Guards ("don't re-attempt X because Y") are their own theme: one file of refuted approaches, `type: reference`, each entry keeping its *because*. A guard repeated across files lands there once; a single guard joins it when its source is being archived, or stays in its compressed source otherwise. A guard that records the user's own rejection is a decision (below).
- One file per theme: tool traps, a library's gotchas, refuted review findings, cost and pricing facts. When an existing memory already covers the theme, extend it instead of creating a near-duplicate — an ordinary edit, snapshotted like any other.

## Decisions are preferences

"The user rejected X", "chose Y because Z", "don't do W" inside a `project` file are standing instructions. They go to a `type: feedback` file, quoted closely: keep the user's reason, and never reword a decision into something stronger or weaker than its source. Once there, guarantee 3 applies — the new file is a preference and is never truth-checked.

## The proposal

For each theme, show in full:

- **The file**: its path, following the project's existing naming; frontmatter with `name`, a `description` that says specifically what is inside, and `metadata.type`, plus any other `metadata` keys the project's files carry; then the body, one entry per lesson with its *why*. Feedback entries use **Why:** and **How to apply:** where the sources give them.
- **The pointer**: the exact `MEMORY.md` line, in the index's existing section and shape.
- **The sources**: each file a lesson came from, its verbatim quote, and what happens to it — compressed (show the new body, the lesson replaced by a one-line pointer to the theme file) or archived whole (its verdict is `merge` and nothing else in it survives). A file holding a lesson is never `delete`: extraction is what `merge` means.

Show these with the Step 2b table. Approving a theme's source rows there is the theme's one approval, and it covers the file, its pointer and every source change. An override on one source row changes that source only; a theme left with no approved source is dropped.

## Limits

- A project with no `MEMORY.md` gets no new files — an unindexed memory is never recalled, and this skill does not author an index. List the candidate themes in the report instead.
- A guard source with a `code_site` and no other copy may be suggested in the closing report as "might deserve a code comment at `file:line`"; the memory keeps the guard either way.

## Creating the file

Create each approved theme file exclusive-or-fail: a theme name can collide with a memory written since the draft. Pick a heredoc delimiter that does not occur in the content:

```bash
python3 -c 'import os, sys
fd = os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
with os.fdopen(fd, "wb") as out:
    out.write(sys.stdin.buffer.read())
print("CREATED=" + sys.argv[1])' '<new memory file>' <<'MEMORY_EOF'
<full drafted content>
MEMORY_EOF
```

Log it in the manifest as action `file-created`. A collision or refusal cancels that theme's source changes: never compress or archive a source whose lesson did not land. Without `Bash`, `Glob` the path first, `Write` only if absent, and report that a concurrent write could have raced it.
