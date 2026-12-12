# Index rebuild and link redirects

Read this before Step 5 whenever the approved changes remove, merge, create or compress files. Both edits below are memory-root writes: snapshot first, show them in the Step 5 diff, count them as corpus changes.

## Redirect links this run broke

A `[[link]]` resolves to a memory by file stem or frontmatter `name`. After the theme and usefulness changes are settled, `Grep` the project's memory files and `MEMORY.md` for `[[<stem>]]` and `[[<name>]]` of every file this run removes, stubs or merges.

- **The target's content moved to another file** (a `merge` source, an extended theme file): rewrite the link to the file that absorbed it. The approval that moved the content covers the redirect, since leaving it would create a dangling link the run itself made.
- **Nothing absorbed it** (deleted as superseded or useless): leave the link and report it as dangling because this run archived its target, with the snapshot path.
- **A link that was already unmatched before this run** is valid: it marks something worth writing later. Report it; never repair it.

## Offer to rebuild `MEMORY.md`

When a run changes three or more memory files in a project, offer the rebuild as one item in the Step 5 confirmation: group pointers into how to work (`feedback`/`user`), reference and projects, keeping a still-fitting heading and every non-pointer line; rewrite each hook to match its file's current `description`; one pointer per remaining file. Show the whole new index; the user accepts or declines it separately. A pre-approval covers it only when it names the index ("tidy MEMORY.md") — otherwise do only Step 5 item 4's sync and list the rebuild as a proposal. Never create an index.
