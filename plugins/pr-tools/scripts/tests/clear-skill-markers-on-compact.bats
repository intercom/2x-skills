#!/usr/bin/env bats
# Tests for ../../hooks/clear-skill-markers-on-compact.sh

HOOK="${BATS_TEST_DIRNAME}/../../hooks/clear-skill-markers-on-compact.sh"

setup() {
  SESSION="bats-clear-$$-${RANDOM}"
  AGENT="agent-abc123"
  ROOT="/tmp/activated-skills/${SESSION}"
  mkdir -p "${ROOT}/${AGENT}"
  touch "${ROOT}/create-pr" "${ROOT}/${AGENT}/create-pr"
}

teardown() {
  rm -rf "/tmp/activated-skills/${SESSION}"
}

run_hook() {
  local agent=""
  [ -n "${2:-}" ] && agent=",\"agent_id\":\"$2\""
  printf '{"session_id":"%s","hook_event_name":"%s"%s}' "$SESSION" "$1" "$agent" | bash "$HOOK"
}

@test "PostCompact clears the main session's markers and leaves subagent markers" {
  run run_hook PostCompact
  [ "$status" -eq 0 ]
  [ ! -e "${ROOT}/create-pr" ]
  [ -f "${ROOT}/${AGENT}/create-pr" ]
}

@test "PreCompact without an agent_id clears nothing" {
  run run_hook PreCompact
  [ "$status" -eq 0 ]
  [ -f "${ROOT}/create-pr" ]
  [ -f "${ROOT}/${AGENT}/create-pr" ]
}

@test "a subagent's PreCompact clears only that subagent's markers" {
  mkdir -p "${ROOT}/agent-other"
  touch "${ROOT}/agent-other/create-pr"
  run run_hook PreCompact "$AGENT"
  [ "$status" -eq 0 ]
  [ ! -e "${ROOT}/${AGENT}/create-pr" ]
  [ -f "${ROOT}/agent-other/create-pr" ]
  [ -f "${ROOT}/create-pr" ]
}

@test "a PreCompact agent_id that is a path is ignored" {
  run run_hook PreCompact ".."
  [ "$status" -eq 0 ]
  [ -f "${ROOT}/create-pr" ]
  [ -f "${ROOT}/${AGENT}/create-pr" ]
}

@test "SessionEnd removes every marker for the session" {
  run run_hook SessionEnd
  [ "$status" -eq 0 ]
  [ ! -e "$ROOT" ]
}

@test "SessionEnd as another field's value does not trigger the full clear" {
  run bash -c "printf '{\"session_id\":\"%s\",\"hook_event_name\":\"PostCompact\",\"compact_summary\":\"SessionEnd\"}' '$SESSION' | bash '$HOOK'"
  [ "$status" -eq 0 ]
  [ -f "${ROOT}/${AGENT}/create-pr" ]
}

@test "without jq on PATH it clears nothing" {
  STUB="${BATS_TEST_TMPDIR}/bin"
  mkdir -p "$STUB"
  for tool in bash find rm cat; do ln -sf "$(command -v "$tool")" "$STUB/$tool"; done
  for event in PreCompact PostCompact SessionEnd; do
    run bash -c "printf '{\"session_id\":\"%s\",\"hook_event_name\":\"%s\"}' '$SESSION' '$event' | env -i PATH='$STUB' '$STUB/bash' '$HOOK'"
    [ "$status" -eq 0 ]
    [ -f "${ROOT}/create-pr" ]
    [ -f "${ROOT}/${AGENT}/create-pr" ]
  done
}

@test "exits 0 on malformed stdin" {
  run bash -c "printf 'not json' | bash '$HOOK'"
  [ "$status" -eq 0 ]
}
