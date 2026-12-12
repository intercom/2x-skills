#!/bin/bash
# PreCompact / PostCompact / SessionEnd hook that clears skill activation markers.
#
# After context compaction, the agent loses awareness of previously loaded
# skills. Without clearing markers, the intercept-gh-pr-create hook would
# still find a stale marker and allow gh pr create through — even though
# the agent no longer has the create-pr skill instructions in context.

hook_data=$(cat)

if [[ "$hook_data" =~ \"session_id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
    session_id="${BASH_REMATCH[1]}"
else
    exit 0
fi

marker_dir="/tmp/activated-skills/${session_id}"
event=$(jq -r '.hook_event_name // empty' <<<"$hook_data" 2>/dev/null)
# No jq means no trusted event name, so clear nothing rather than guess the lane.
[[ -n "$event" ]] || exit 0

# PreCompact fires in every lane, subagents included, and PostCompact only for the
# main session, so a PreCompact may clear only the subagent lane its agent_id names.
if [[ "$event" == PreCompact ]]; then
    agent_id=$(jq -r '.agent_id // empty' <<<"$hook_data" 2>/dev/null)
    case "$agent_id" in
        ''|.|..|*[!A-Za-z0-9._-]*) exit 0 ;;
    esac
    find "${marker_dir}/${agent_id}" -maxdepth 1 -type f -delete 2>/dev/null
    exit 0
fi

if [[ -d "$marker_dir" ]]; then
    if [[ "$event" == SessionEnd ]]; then
        rm -rf "$marker_dir"
    else
        find "$marker_dir" -maxdepth 1 -type f -delete 2>/dev/null
    fi
fi

exit 0
