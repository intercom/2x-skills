#!/usr/bin/env bats

setup() {
  HOOK="$(cd "$BATS_TEST_DIRNAME/.." && pwd)/count-permission-requests.sh"
  SESSION_ID="test-$$-${BATS_TEST_NUMBER}"
  COUNT_FILE="/tmp/permissions-analyzer-count-${SESSION_ID}"
  rm -f "$COUNT_FILE"
}

teardown() { rm -f "$COUNT_FILE"; }

fire() {
  jq -n --arg sid "$SESSION_ID" --arg tool "$1" --arg mode "$2" \
    '{hook_event_name:"PermissionRequest", session_id:$sid, tool_name:$tool, permission_mode:$mode}' \
    | "$HOOK"
}

@test "default-mode Bash prompts are counted" {
  fire Bash default
  fire Bash default
  [ "$(cat "$COUNT_FILE")" = "2" ]
}

@test "auto and bypassPermissions prompts are not counted" {
  fire Bash auto
  fire Bash bypassPermissions
  [ ! -f "$COUNT_FILE" ]
}

@test "AskUserQuestion and ExitPlanMode dialogs are not counted" {
  fire AskUserQuestion default
  fire ExitPlanMode plan
  [ ! -f "$COUNT_FILE" ]
}
