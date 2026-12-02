#!/usr/bin/env bats

REPO_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

setup() {
    if [[ -n "${SKIP_SWIFT_COMPILE:-}" ]]; then
        skip "SKIP_SWIFT_COMPILE set"
    fi
    if ! command -v swiftc >/dev/null 2>&1; then
        skip "swiftc not available"
    fi
    COMPILE_OUT="$(mktemp -d)"
    export CLANG_MODULE_CACHE_PATH="$COMPILE_OUT/module-cache"
    mkdir -p "$CLANG_MODULE_CACHE_PATH"
    cat > "$COMPILE_OUT/main.swift" <<'SWIFT'
import Foundation

let apps = PassthroughPolicy.defaultApps
precondition(apps.contains("com.apple.ScreenSharing"))

// Entering a passthrough app turns passthrough on automatically.
var r = PassthroughPolicy.decide(frontmost: "com.apple.ScreenSharing", apps: apps, state: .off)
precondition(r.state == .auto && r.action == .enter)

// Staying in the app changes nothing.
r = PassthroughPolicy.decide(frontmost: "com.apple.ScreenSharing", apps: apps, state: .auto)
precondition(r.state == .auto && r.action == .none)

// Leaving the app turns it off.
r = PassthroughPolicy.decide(frontmost: "com.apple.Terminal", apps: apps, state: .auto)
precondition(r.state == .off && r.action == .exit)

// Ordinary apps never enter passthrough.
r = PassthroughPolicy.decide(frontmost: "com.apple.Terminal", apps: apps, state: .off)
precondition(r.state == .off && r.action == .none)
r = PassthroughPolicy.decide(frontmost: nil, apps: apps, state: .off)
precondition(r.state == .off && r.action == .none)

// Manual passthrough survives app changes.
r = PassthroughPolicy.decide(frontmost: "com.apple.Terminal", apps: apps, state: .manual)
precondition(r.state == .manual && r.action == .none)

// Manual off inside a passthrough app stays off until the app loses focus.
r = PassthroughPolicy.decide(frontmost: "com.apple.ScreenSharing", apps: apps, state: .suppressed)
precondition(r.state == .suppressed && r.action == .none)
r = PassthroughPolicy.decide(frontmost: "com.apple.Terminal", apps: apps, state: .suppressed)
precondition(r.state == .off && r.action == .none)

// Override file parsing.
precondition(PassthroughPolicy.parseApps(Data("[\"a.b\",\"c.d\"]".utf8)) == ["a.b", "c.d"])
precondition(PassthroughPolicy.parseApps(Data("not json".utf8)) == nil)
precondition(PassthroughPolicy.parseApps(Data("{\"a\":1}".utf8)) == nil)
SWIFT
    swiftc -O -o "$COMPILE_OUT/passthrough_policy" \
        "$REPO_DIR/lib/hotkey_passthrough_policy.swift" "$COMPILE_OUT/main.swift"
}

teardown() {
    if [[ -n "${COMPILE_OUT:-}" ]]; then rm -rf "$COMPILE_OUT"; fi
}

@test "passthrough policy enters, exits, and honors manual state" {
    run "$COMPILE_OUT/passthrough_policy"
    [[ "$status" -eq 0 ]]
}

@test "hotkey daemon watches app activation and keeps gestures quiet in passthrough" {
    grep -Fq 'NSWorkspace.didActivateApplicationNotification' "$REPO_DIR/lib/hub_hotkeyd.swift"
    grep -Fq 'PassthroughPolicy.decide' "$REPO_DIR/lib/hub_hotkeyd.swift"
    grep -Fq 'passthroughState != PassthroughState.off.rawValue' "$REPO_DIR/lib/hub_hotkeyd.swift"
}
