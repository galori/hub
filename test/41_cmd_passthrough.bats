#!/usr/bin/env bats

load helpers/stubs
load helpers/fixtures

REPO_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

setup() {
    setup_stubs
    export STUB_CALLS="$HOME/stub_calls"
    : > "$STUB_CALLS"
    # Record aerospace calls; `list-modes --current` and the focused app are scripted.
    cat > "$STUB_BIN/aerospace" <<'SH'
#!/bin/bash
echo "aerospace $*" >> "$STUB_CALLS"
case "$*" in
    "list-modes --current") cat "$HUB_RUNTIME_DIR/fake-mode" 2>/dev/null || echo main ;;
    list-windows*) cat "$HUB_RUNTIME_DIR/fake-focused-app" 2>/dev/null ;;
esac
exit 0
SH
    chmod +x "$STUB_BIN/aerospace"
    source "$REPO_DIR/scripts/hub"
}

teardown() {
    teardown_stubs
}

@test "passthrough on switches AeroSpace to passthrough mode and records manual state" {
    run cmd_passthrough on
    [[ "$status" -eq 0 ]]
    grep -Fq "aerospace mode passthrough" "$STUB_CALLS"
    [[ "$(cat "$HUB_RUNTIME_DIR/passthrough")" == "manual" ]]
}

@test "passthrough off returns to main mode and clears state" {
    echo manual > "$HUB_RUNTIME_DIR/passthrough"
    echo passthrough > "$HUB_RUNTIME_DIR/fake-mode"
    run cmd_passthrough off
    [[ "$status" -eq 0 ]]
    grep -Fq "aerospace mode main" "$STUB_CALLS"
    [[ ! -f "$HUB_RUNTIME_DIR/passthrough" ]]
}

@test "passthrough off inside a passthrough app suppresses re-entry" {
    echo auto > "$HUB_RUNTIME_DIR/passthrough"
    echo passthrough > "$HUB_RUNTIME_DIR/fake-mode"
    echo com.apple.ScreenSharing > "$HUB_RUNTIME_DIR/fake-focused-app"
    run cmd_passthrough off
    [[ "$status" -eq 0 ]]
    [[ "$(cat "$HUB_RUNTIME_DIR/passthrough")" == "suppressed" ]]
    grep -Fq "aerospace mode main" "$STUB_CALLS"
}

@test "leaving passthrough never takes AeroSpace out of service mode" {
    echo auto > "$HUB_RUNTIME_DIR/passthrough"
    echo service > "$HUB_RUNTIME_DIR/fake-mode"
    run cmd_passthrough set off
    [[ "$status" -eq 0 ]]
    ! grep -Fq "aerospace mode main" "$STUB_CALLS"
}

@test "passthrough status reports the state" {
    run cmd_passthrough status
    [[ "$output" == *"off"* ]]
    echo manual > "$HUB_RUNTIME_DIR/passthrough"
    run cmd_passthrough status
    [[ "$output" == *"manual"* ]]
}

@test "passthrough rejects unknown actions" {
    run cmd_passthrough bogus
    [[ "$status" -ne 0 ]]
}

@test "shipped aerospace config declares the passthrough mode with an escape key" {
    grep -Fq '[mode.passthrough.binding]' "$REPO_DIR/config/aerospace.toml"
    sed -n '/^\[mode.passthrough.binding\]/,$p' "$REPO_DIR/config/aerospace.toml" \
        | grep -Fq 'ctrl-alt-shift-cmd-p'
}

@test "default passthrough apps include Screen Sharing" {
    jq -e 'index("com.apple.ScreenSharing")' "$REPO_DIR/config/passthrough_apps.json"
}
