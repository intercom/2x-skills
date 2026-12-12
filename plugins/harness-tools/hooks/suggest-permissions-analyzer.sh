#!/bin/bash
# suggest-permissions-analyzer.sh - PostToolUse hook for Bash
#
# Checks the permission request counter (written by count-permission-requests.sh)
# and suggests the /permissions-analyzer skill once per session after 5+ prompts.

input=$(cat)

session_id=$(echo "$input" | jq -r '.session_id // "unknown"')

# Persistent opt-out — user ran `/permissions-analyzer disable`. Presence of the
# marker silences the nudge in every session until `/permissions-analyzer enable`.
if [ -f "$HOME/.claude/.disable-permissions-analyzer-suggestions" ]; then
    exit 0
fi

# Check if we already suggested this session
suggested_marker="/tmp/permissions-analyzer-suggested-${session_id}"
if [ -f "$suggested_marker" ]; then
    exit 0
fi

# Check if enough permission requests have accumulated
count_file="/tmp/permissions-analyzer-count-${session_id}"
if [ ! -f "$count_file" ]; then
    exit 0
fi

count=$(cat "$count_file" 2>/dev/null || echo "0")
if [ "$count" -lt 5 ]; then
    exit 0
fi

touch "$suggested_marker"

cat << 'EOF'
{
  "hookSpecificOutput": {
    "hookEventName": "PostToolUse",
    "additionalContext": "The user has hit multiple permission prompts this session. After their current task, mention (do not auto-invoke): /fewer-permission-prompts scans session history and adds safe commands to the allowlist; /permissions-analyzer then audits the allowlist against a GREEN/YELLOW/RED safety model and strips anything unsafe (interpreters, package-manager executors). Include the opt-out: /permissions-analyzer disable (and /permissions-analyzer enable to resume)."
  }
}
EOF
