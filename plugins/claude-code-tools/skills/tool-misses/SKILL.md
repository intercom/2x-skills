---
name: tool-misses
description: >
  Resolve local missing CLI tools and BSD/GNU incompatibilities on macOS when the
  user invokes /tool-misses (scan | on | off | status).
disable-model-invocation: true
metadata:
  keywords:
    - gsed
    - ggrep
    - gnu-sed
  user-invocable: true
allowed-tools: Bash Read Edit Write AskUserQuestion
---

# Tool Misses

Scan recent Claude Code sessions for tool failures — missing commands and BSD/GNU
incompatibilities — then fix them with Homebrew and, where useful, point CLAUDE.md at their configuration.

## Workflow

### Step 0: Handle enable/disable arguments

This skill accepts an optional argument that controls its companion PostToolUse
hook (`suggest-tool-misses.sh`), which nudges the user toward this skill when a
tool failure is detected in Bash output. The hook reads a persistent marker file
at `~/.claude/.disable-tool-misses-hook` and stays silent whenever it exists.

Dispatch on the argument before doing anything else:

- `off`, `disable`, `stop`, `mute`, or `silence` → silence the hook:
  ```bash
  touch ~/.claude/.disable-tool-misses-hook
  ```
  Confirm suggestions are off until re-enabled with `/tool-misses on`, then STOP
  (do not run a scan).
- `on`, `enable`, `start`, or `unmute` → re-enable the hook:
  ```bash
  rm -f ~/.claude/.disable-tool-misses-hook
  ```
  Confirm suggestions are back on, then STOP (do not run a scan).
- `status` → report whether the hook is on or off:
  ```bash
  test -f ~/.claude/.disable-tool-misses-hook && echo "off" || echo "on"
  ```
  Report the result, then STOP.
- No argument, `scan`, or anything else → proceed to Step 1.

### Step 1: Detect tool misses

Run the scanner script against recent session transcripts:

```bash
python3 ${CLAUDE_PLUGIN_ROOT}/skills/tool-misses/scripts/detect-tool-misses.py
```

This scans `~/.claude/projects/*/*.jsonl` files from the last 14 days. It looks at
Bash `tool_use` + `tool_result` pairs and matches error output against two pattern sets:

- **Missing tools**: `command not found` errors
- **Wrong version / incompatibility**: BSD vs GNU errors (e.g., `grep -P` failing,
  `sed -i` syntax differences, `find -printf` not supported)

Output is JSON with `missing_tools[]`, `wrong_version_tools[]`, and `scan_summary{}`.

If the script finds no misses, report that and stop.

### Step 2: Check current state

For each detected tool, check whether it has already been resolved:

```bash
command -v <tool>        # Is it installed now?
command -v g<tool>       # Is the GNU version available?
brew --prefix 2>/dev/null # Is Homebrew installed?
```

Categorize each tool as: still missing, installed with an unlinked configuration source, or fully resolved.
No configuration source means no guidance edit is needed; installed tools need no inventory.

### Step 3: Look up fixes

Consult `references/tool-database.md` for each detected tool to find:
- The correct Homebrew formula
- The g-prefix command name (for GNU tools)
- Tool-specific fix guidance (not an inventory to copy into CLAUDE.md)

For tools not in the database, note them as "unknown — manual resolution needed".

### Step 4: Present report

Show the findings in tables grouped by status:

```
## Missing Tools (not currently installed)
| Tool | Error | Homebrew Formula | Occurrences |
|------|-------|------------------|-------------|
| filterdiff | command not found | patchutils | 3 |

## BSD/GNU Incompatibilities
| Tool | Error Pattern | Fix | g-prefix |
|------|---------------|-----|----------|
| grep | invalid option -- P | brew install grep | ggrep |

## Already Resolved (installed since the error)
| Tool | Status |
|------|--------|
| jq   | Now installed |

## Configuration Sources Not Linked from CLAUDE.md
| Source | Scope |
|--------|-------|
| <verified configuration path> | System-wide |
```

Only show sections that have entries. If everything is resolved, say so and skip to Step 8.

If the scanner output includes `ignored_tools`, mention how many were skipped:
```
(3 previously dismissed tools hidden — edit ~/.claude/tool-misses-ignored.json to reset)
```

### Step 5: Prompt for action — per tool

Present each detected tool individually for the user to decide. For each tool,
use AskUserQuestion with these options:

- **Install + configuration pointer** — Install via Homebrew and propose a one-line CLAUDE.md pointer to a verified configuration source
- **Install only** — Install but don't modify CLAUDE.md
- **Configuration pointer only** — Already installed; propose the missing configuration pointer
- **Dismiss permanently** — Not needed; hide from future scans

Omit pointer options when no configuration source exists or the correct pointer is already present.

If a tool has no known Homebrew formula, adjust options to only show "Dismiss permanently"
and "Skip for now".

**Dismiss behavior:** When the user dismisses a tool, add it to `~/.claude/tool-misses-ignored.json`:

```json
{
  "ignored": ["qmd", "init_common"],
  "notes": {
    "qmd": "Dismissed 2026-02-08 — short-term experiment",
    "init_common": "Dismissed 2026-02-08 — shell function, not a tool"
  }
}
```

Read the file first (or start with empty `{"ignored":[], "notes":{}}`) and merge.
The scanner automatically filters out tools in this list on future runs.

### Step 6: Install tools

For each tool the user approved for installation:

```bash
brew install <formula>
```

After each install, verify it worked:

```bash
command -v <tool> && echo "OK" || echo "FAILED"
```

If a GNU tool was installed, also verify the g-prefix command:

```bash
command -v g<tool> && echo "OK" || echo "FAILED"
```

Report any install failures and continue with the rest.

### Step 7: Update CLAUDE.md

Read `references/claude-md-templates.md` for the configuration-pointer shape. Read the
existing CLAUDE.md before editing.

A Tool Availability note is one line pointing at the verified configuration source, never
an inventory. For system-wide tools it belongs in `~/.claude/CLAUDE.md`; use the repo's
CLAUDE.md for repo-specific configuration. Reuse an accurate pointer, or replace an old
inventory rather than appending entries. Without a configuration source, skip the edit.

Show the proposed diff and get confirmation before writing. If the guidance file does not
exist, create only the section and pointer the user approved.

### Step 8: Summarize

Show a final summary:

```
## Summary

Installed: filterdiff (patchutils), rg (ripgrep)
CLAUDE.md: Linked the verified tool configuration source (one line)

Dismissed: qmd, init_common (won't appear in future scans)
No action needed: jq (already installed)
```

## Error Handling

**No session files found:**
- Check if `~/.claude/projects/` exists
- Suggest the user has a new install or cleared history
- Offer to scan a custom path

**Homebrew not installed:**
- Warn that brew is required for installation
- Still offer a CLAUDE.md pointer if a verified manual tool-configuration source exists
- Provide the Homebrew install command: `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`

**Script errors:**
- If the Python script fails, show the error and suggest running it manually
- Fall back to a simpler scan if needed

## Additional Resources

- `references/tool-database.md` — Complete error pattern → Homebrew formula mappings
- `references/claude-md-templates.md` — One-line configuration-pointer shape
- `scripts/detect-tool-misses.py` — Session scanner script
