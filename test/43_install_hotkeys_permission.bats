#!/usr/bin/env bats
# cmd_install must surface Hub Hotkeys Input Monitoring problems instead of
# leaving all modifier gestures silently dead after a hotkeyd update.

load helpers/stubs

REPO_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HUB_SCRIPT="$REPO_DIR/scripts/hub"

setup() {
    setup_stubs
    export STUB_CALLS="$HOME/stub_calls"
    make_stub_recording pkill "" 0
}

teardown() {
    teardown_stubs
}

@test "check_hotkeys_input_monitoring warns when permission is not granted" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; mkdir -p \"\$HUB_RUNTIME_DIR\"; printf '{\"inputMonitoringPermission\":\"notGranted\",\"tapHealth\":\"permissionRequired\"}' > \"\$HUB_RUNTIME_DIR/hub-hotkeyd-status.json\"; check_hotkeys_input_monitoring"
    [[ "$status" -eq 0 ]]
    [[ "$output" == *"Input Monitoring"* ]]
    [[ "$output" == *"hub hotkeys request-access"* ]]
}

@test "check_hotkeys_input_monitoring stays quiet when permission is granted and tap is healthy" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; mkdir -p \"\$HUB_RUNTIME_DIR\"; printf '{\"inputMonitoringPermission\":\"granted\",\"tapHealth\":\"healthy\"}' > \"\$HUB_RUNTIME_DIR/hub-hotkeyd-status.json\"; check_hotkeys_input_monitoring"
    [[ "$status" -eq 0 ]]
    [[ "$output" != *"Input Monitoring"* ]]
}

@test "check_hotkeys_input_monitoring warns when the hotkeyd binary changed under install" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; mkdir -p \"\$HUB_RUNTIME_DIR\"; printf '{\"inputMonitoringPermission\":\"granted\",\"tapHealth\":\"healthy\"}' > \"\$HUB_RUNTIME_DIR/hub-hotkeyd-status.json\"; HUB_HOTKEYD_REFRESHED=true check_hotkeys_input_monitoring"
    [[ "$status" -eq 0 ]]
    [[ "$output" == *"re-grant"* || "$output" == *"Input Monitoring"* ]]
}
