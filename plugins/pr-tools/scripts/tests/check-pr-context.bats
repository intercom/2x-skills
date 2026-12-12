#!/usr/bin/env bats
# Tests for ../../skills/create-pr/scripts/check-pr-context.sh
#
# gh is stubbed via PATH and the remote is a dead local path, so no test
# touches the network.

setup() {
  SCRIPT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)/skills/create-pr/scripts/check-pr-context.sh"
  TMP_REPO=$(mktemp -d)
  STUB_BIN=$(mktemp -d)
  git -C "$TMP_REPO" init -q
  git -C "$TMP_REPO" config remote.origin.url "$TMP_REPO/github.com/acme/no-such-remote"
  # Mirrors real gh: rejects a repo argument outside OWNER/REPO, infers from remotes without one.
  cat > "$STUB_BIN/gh" <<'EOF'
#!/usr/bin/env bash
if [ "$3" = "--json" ]; then
  if [ "$GH_STUB_CAN_INFER" != "1" ]; then
    echo "none of the git remotes configured for this repository point to a known GitHub host." >&2
    exit 1
  fi
else
  case "$3" in
    */*/*|*:*) echo "expected the \"OWNER/REPO\" format, got \"$3\"" >&2; exit 1 ;;
    */*) ;;
    *) echo "expected the \"OWNER/REPO\" format, got \"$3\"" >&2; exit 1 ;;
  esac
fi
if [[ "$*" == *visibility* ]]; then
  if [ -z "$GH_STUB_VISIBILITY" ]; then
    echo "error connecting to api.github.com" >&2
    exit 1
  fi
  echo "$GH_STUB_VISIBILITY"
  exit 0
fi
if [[ "$*" == *defaultBranchRef* ]]; then
  [ -n "$GH_STUB_DEFAULT" ] || exit 1
  echo "$GH_STUB_DEFAULT"
  exit 0
fi
exit 1
EOF
  chmod +x "$STUB_BIN/gh"
  PATH="$STUB_BIN:$PATH"
}

teardown() {
  rm -rf "$TMP_REPO" "$STUB_BIN"
}

run_script() {
  (cd "$TMP_REPO" && "$SCRIPT" 2>/dev/null)
}

@test "resolves visibility even though gh cannot infer the repo from the remotes" {
  export GH_STUB_VISIBILITY="PRIVATE"
  output=$(run_script)
  [ "$(echo "$output" | jq -r '.visibility')" = "PRIVATE" ]
  [ "$(echo "$output" | jq -r '.visibility_error')" = "" ]
}

@test "lets gh infer the repo when the remote URL does not normalize to OWNER/REPO" {
  git -C "$TMP_REPO" config remote.origin.url "$TMP_REPO/no-such-remote"
  export GH_STUB_CAN_INFER=1
  export GH_STUB_VISIBILITY="PUBLIC"
  [ "$(run_script | jq -r '.visibility')" = "PUBLIC" ]
}

@test "failed visibility lookup reports UNKNOWN with gh's error" {
  unset GH_STUB_VISIBILITY
  output=$(run_script)
  [ "$(echo "$output" | jq -r '.visibility')" = "UNKNOWN" ]
  [ "$(echo "$output" | jq -r '.visibility_error')" = "error connecting to api.github.com" ]
}

@test "unexpected visibility value reports UNKNOWN" {
  export GH_STUB_VISIBILITY="SOMETHING_WEIRD"
  [ "$(run_script | jq -r '.visibility')" = "UNKNOWN" ]
}

@test "default branch falls back to origin/HEAD, then main, when gh fails" {
  unset GH_STUB_DEFAULT
  [ "$(run_script | jq -r '.default_branch')" = "main" ]
  git -C "$TMP_REPO" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/master
  [ "$(run_script | jq -r '.default_branch')" = "master" ]
  export GH_STUB_DEFAULT="trunk"
  [ "$(run_script | jq -r '.default_branch')" = "trunk" ]
}
