#!/usr/bin/env bats
# hub install schedules a daily LaunchAgent that re-runs `hub install`.

load helpers/stubs

REPO_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HUB_SCRIPT="$REPO_DIR/scripts/hub"

setup() {
    setup_stubs
    export STUB_CALLS="$HOME/stub_calls"
    make_stub_recording launchctl "" 0
}

teardown() {
    teardown_stubs
}

@test "deploy_autoupdate_launch_agent writes a 24h hub install plist" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; deploy_autoupdate_launch_agent"
    [[ "$status" -eq 0 ]]
    plist="$HOME/Library/LaunchAgents/sh.hub.autoupdate.plist"
    [[ -f "$plist" ]]
    grep -q "<integer>86400</integer>" "$plist"
    grep -q "<string>install</string>" "$plist"
    grep -q "$REPO_DIR/scripts/hub" "$plist"
}

@test "deploy_autoupdate_launch_agent bootstraps the agent when it is not loaded" {
    make_stub_recording launchctl "" 1
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; deploy_autoupdate_launch_agent"
    [[ "$status" -eq 0 ]]
    grep -q "bootstrap .*sh.hub.autoupdate.plist" "$STUB_CALLS"
}

@test "deploy_autoupdate_launch_agent does not reload an already loaded agent" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; deploy_autoupdate_launch_agent"
    [[ "$status" -eq 0 ]]
    ! grep -q "bootstrap\|bootout" "$STUB_CALLS"
}

@test "deploy_autoupdate_launch_agent does nothing when HUB_SKIP_AUTOUPDATE=1" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; HUB_SKIP_AUTOUPDATE=1 deploy_autoupdate_launch_agent"
    [[ "$status" -eq 0 ]]
    [[ ! -e "$HOME/Library/LaunchAgents/sh.hub.autoupdate.plist" ]]
}
