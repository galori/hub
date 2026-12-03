#!/usr/bin/env bats
# Unit tests for cmd_notch_gap.

load helpers/stubs

REPO_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
HUB_SCRIPT="$REPO_DIR/scripts/hub"

notch_file() {
    echo "$HOME/.config/hub/notch_gap"
}

run_notch_gap() {
    bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; cmd_notch_gap $*" >/dev/null 2>&1
}

setup() {
    setup_stubs
    export STUB_CALLS="$HOME/stub_calls"
    mkdir -p "$HOME/.config/hub"
    make_stub_recording pkill "" 0
}

teardown() {
    teardown_stubs
}

@test "notch-gap off writes off" {
    run_notch_gap off
    [[ "$(cat "$(notch_file)")" == "off" ]]
}

@test "notch-gap on writes on" {
    echo off > "$(notch_file)"
    run_notch_gap on
    [[ "$(cat "$(notch_file)")" == "on" ]]
}

@test "notch-gap toggle defaults from unset to off" {
    run_notch_gap toggle
    [[ "$(cat "$(notch_file)")" == "off" ]]
}

@test "notch-gap toggle switches off back to on" {
    echo off > "$(notch_file)"
    run_notch_gap toggle
    [[ "$(cat "$(notch_file)")" == "on" ]]
}

@test "notch-gap ignores invalid stored values and toggles from on to off" {
    echo unexpected > "$(notch_file)"
    run_notch_gap toggle
    [[ "$(cat "$(notch_file)")" == "off" ]]
}

@test "notch-gap with no args reports the current state" {
    echo off > "$(notch_file)"
    output="$(bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; cmd_notch_gap" 2>/dev/null)"
    [[ "$output" == *"off"* ]]
}

@test "notch-gap with no args reports on by default" {
    output="$(bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; cmd_notch_gap" 2>/dev/null)"
    [[ "$output" == *"on"* ]]
}

@test "notch-gap invalid arg returns non-zero" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; cmd_notch_gap bogus" 2>/dev/null
    [[ "$status" -ne 0 ]]
}

@test "hub notch-gap is dispatched" {
    run bash -c "source '$HUB_SCRIPT' >/dev/null 2>&1; hub_main notch-gap off" 2>/dev/null
    [[ "$status" -eq 0 ]]
    [[ "$(cat "$(notch_file)")" == "off" ]]
}
