#!/usr/bin/env bats
# Unit tests for Hub fullscreen menu-bar reveal padding metrics.

REPO_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
LIB_DIR="$REPO_DIR/lib"
THEME_SRC="$LIB_DIR/theme.swift"
HUB_BAR_SRC="$LIB_DIR/hub_bar.swift"

setup() {
    if [[ -n "${SKIP_SWIFT_COMPILE:-}" ]]; then
        skip "SKIP_SWIFT_COMPILE set"
    fi
    if ! command -v swiftc &>/dev/null; then
        skip "swiftc not available"
    fi
    export COMPILE_OUT
    COMPILE_OUT="$(mktemp -d)"
    export CLANG_MODULE_CACHE_PATH="$COMPILE_OUT/module-cache"
    mkdir -p "$CLANG_MODULE_CACHE_PATH"
}

teardown() {
    if [[ -n "${COMPILE_OUT:-}" ]]; then rm -rf "$COMPILE_OUT"; fi
}

compile_and_run_harness() {
    local harness="$COMPILE_OUT/main.swift"
    cp "$HUB_BAR_SRC" "$harness"
    cat >> "$harness" <<'SWIFT'
import Cocoa

func fail(_ message: String) -> Never {
    fputs(message + "\n", stderr)
    exit(1)
}

let singleRowMetric = fullscreenTransientAerospaceMetric(rows: 1, menuBarRevealInset: 24, osMajorVersion: 15)
guard singleRowMetric == 68 else {
    fail("expected single-row revealed metric to include menu bar and Hub Bar height, got \(singleRowMetric)")
}

let sequoiaGap = revealedMenuBarHubGap(forMajorOSVersion: 15)
guard sequoiaGap == 4 else {
    fail("expected Sequoia revealed menu bar gap to stay at 4pt, got \(sequoiaGap)")
}

let tahoeGap = revealedMenuBarHubGap(forMajorOSVersion: 26)
guard tahoeGap == 8 else {
    fail("expected Tahoe revealed menu bar gap to increase to 8pt, got \(tahoeGap)")
}

let tahoeMetric = fullscreenTransientAerospaceMetric(rows: 1, menuBarRevealInset: 24, osMajorVersion: 26)
guard tahoeMetric == 72 else {
    fail("expected Tahoe single-row revealed metric to include the larger menu-bar gap, got \(tahoeMetric)")
}

let doubleRowMetric = fullscreenTransientAerospaceMetric(rows: 2, menuBarRevealInset: 24, osMajorVersion: 15)
guard doubleRowMetric == 108 else {
    fail("expected multi-row revealed metric to include menu bar and all Hub Bar rows, got \(doubleRowMetric)")
}

let clampedMetric = fullscreenTransientAerospaceMetric(rows: 0, menuBarRevealInset: -12)
guard clampedMetric == 40 else {
    fail("expected invalid rows/inset to clamp to one Hub Bar row, got \(clampedMetric)")
}
// The notched-display menu-bar strip is layer 25; the bar must sit above it to receive clicks.
guard HubBarWindow.fullscreenLevel(notched: true, hasNotifications: false).rawValue > 25 else {
    fail("expected notched fullscreen bar to sit above the MenuBarAgent strip (layer 25)")
}
guard HubBarWindow.fullscreenLevel(notched: true, hasNotifications: true).rawValue < 0 else {
    fail("expected notched fullscreen bar to drop below notifications while one is showing")
}
guard HubBarWindow.fullscreenLevel(notched: false, hasNotifications: false).rawValue < 0 else {
    fail("expected non-notched fullscreen bar to stay below normal windows")
}
// While the menu bar is revealed, its drop-down panels must draw over the dropped Hub Bar.
let revealedLevel = HubBarWindow.fullscreenLevel(notched: true, hasNotifications: false, menuBarRevealed: true)
guard revealedLevel == .floating else {
    fail("expected revealed notched bar to sit below menu bar drop-downs, got \(revealedLevel.rawValue)")
}
guard HubBarWindow.fullscreenLevel(notched: true, hasNotifications: true, menuBarRevealed: true).rawValue < 0 else {
    fail("expected revealed notched bar to stay below notifications")
}
guard HubBarWindow.fullscreenLevel(notched: false, hasNotifications: false, menuBarRevealed: true).rawValue < 0 else {
    fail("expected revealed non-notched bar to stay below normal windows")
}
SWIFT

    swiftc -D HUB_BAR_TEST -O -o "$COMPILE_OUT/menu_bar_reveal_metric" \
        -framework Cocoa "$THEME_SRC" "$LIB_DIR/hotkey_protocol.swift" "$harness"
    "$COMPILE_OUT/menu_bar_reveal_metric"
}

@test "fullscreen menu-bar reveal metric includes both menu bar and Hub Bar height" {
    compile_and_run_harness
}
