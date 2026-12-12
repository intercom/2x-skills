# Tool Availability Notes

A Tool Availability note is one line pointing at where tools are configured, never an
inventory of binaries, formulae, flags or usage examples. Verify the configuration path
before proposing it; do not invent a Brewfile or shell configuration file to justify a note.

## Shape

When a verified configuration source exists, show a preview such as:

```markdown
## Tool Availability (macOS)

For local CLI tool configuration, read `~/.config/homebrew/Brewfile`.
```

The path above is an example, not an assumed file. Use the actual source: a managed
Brewfile, shell configuration or repo-owned setup script. If none exists, skip the
CLAUDE.md edit and report that tools are discoverable with `command -v` and Homebrew.

## Placement and updates

System-wide configuration gets a pointer in `~/.claude/CLAUDE.md`; a repo-specific
configuration source gets a pointer in that repo's `CLAUDE.md`. Read the existing file,
reuse an accurate pointer, or replace an obsolete tool inventory with the one-line note.
Show the proposed diff and get confirmation before writing; never append per-tool entries.
