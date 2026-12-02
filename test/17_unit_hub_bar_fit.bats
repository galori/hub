#!/usr/bin/env bats
# Unit tests for pure Hub Bar pill fit decisions.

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

guard parseMemoryPressureLoad("System-wide memory free percentage: 69%\n") == 31 else {
    fail("expected memory pressure output to convert free percent into load percent")
}

// The notch gap exists only in fullscreen, and the ignore toggle removes it.
guard hubBarNotchGap(isFullscreen: true, ignoreNotchGap: false, screenMinX: 0,
                     auxiliaryLeftMaxX: 675, auxiliaryRightMinX: 850) != nil else {
    fail("expected a notch gap on a notched fullscreen display")
}
guard hubBarNotchGap(isFullscreen: true, ignoreNotchGap: true, screenMinX: 0,
                     auxiliaryLeftMaxX: 675, auxiliaryRightMinX: 850) == nil else {
    fail("expected ignoreNotchGap to remove the notch gap")
}
guard hubBarNotchGap(isFullscreen: false, ignoreNotchGap: false, screenMinX: 0,
                     auxiliaryLeftMaxX: 675, auxiliaryRightMinX: 850) == nil else {
    fail("expected no notch gap outside fullscreen")
}
guard hubBarNotchGap(isFullscreen: true, ignoreNotchGap: false, screenMinX: 0,
                     auxiliaryLeftMaxX: nil, auxiliaryRightMinX: nil) == nil else {
    fail("expected no notch gap when the display reports no auxiliary areas")
}
guard cpuResourceColor(pct: 69) == C_GREEN,
      cpuResourceColor(pct: 70) == C_YELLOW,
      cpuResourceColor(pct: 90) == C_RED else {
    fail("unexpected CPU resource thresholds")
}
guard memoryResourceColor(pct: 69) == C_GREEN,
      memoryResourceColor(pct: 70) == C_YELLOW,
      memoryResourceColor(pct: 85) == C_RED else {
    fail("unexpected memory resource thresholds")
}

let pills: [(ws: String, fullName: String, isFocused: Bool)] = [
    ("1", "dgapp", false),
    ("2", "custom-bins", false),
    ("3", "hub", true),
    ("8", "shadow_validator", false),
    ("9", "code-reviews", false),
    ("A", "eng-vulns-todo", false),
    ("D", "vulns", false),
    ("G", "brand-code-reviews", false),
    ("I", "standardize_agent", false),
    ("M", "fix-tax-capture", false),
    ("Z", "General", false),
]

let screenW: CGFloat = 1512
let notchMinX: CGFloat = 675
let notchMaxX: CGFloat = 850
let rightSegW = max(0, (screenW - 8) - (notchMaxX + 2))
let preferredPad = preferredPillPadH()

guard preferredPad > pillPadH else {
    fail("expected preferred padding \(preferredPad) to exceed minimum padding \(pillPadH)")
}

let paddingPills: [(ws: String, fullName: String, isFocused: Bool)] = [
    ("1", "centerpad", false),
    ("2", "workspace", true),
    ("3", "notch", false),
]
let paddingMaxCap = 60
let preferredFullWidth = stripWidth(pills: paddingPills, cap: paddingMaxCap, focused: "2",
                                    claudeAlert: [], claudeActive: [], padH: preferredPad)
let minimumFullWidth = stripWidth(pills: paddingPills, cap: paddingMaxCap, focused: "2",
                                  claudeAlert: [], claudeActive: [], padH: pillPadH)

let exactEdgeFit = decideFit(
    pills: paddingPills,
    screenW: preferredFullWidth + 16,
    notchMinX: nil,
    notchMaxX: nil,
    isFullscreen: false,
    focused: "2",
    claudeAlert: [],
    claudeActive: [],
    mode: .shrink,
    lastRows: 1)
guard exactEdgeFit.effectivePadH < preferredPad else {
    fail("expected exact-width layout to reserve trailing pill clearance, got padding \(exactEdgeFit.effectivePadH)")
}

let roomyFit = decideFit(
    pills: paddingPills,
    screenW: preferredFullWidth + 16 + pillTrailingClearance,
    notchMinX: nil,
    notchMaxX: nil,
    isFullscreen: false,
    focused: "2",
    claudeAlert: [],
    claudeActive: [],
    mode: .shrink,
    lastRows: 1)
guard roomyFit.effectivePadH == preferredPad else {
    fail("expected roomy layout to use preferred padding \(preferredPad), got \(roomyFit.effectivePadH)")
}
guard roomyFit.effectiveCap == paddingMaxCap else {
    fail("expected roomy layout to keep max cap \(paddingMaxCap), got \(roomyFit.effectiveCap)")
}

let mediumFit = decideFit(
    pills: paddingPills,
    screenW: preferredFullWidth + 16 - 10,
    notchMinX: nil,
    notchMaxX: nil,
    isFullscreen: false,
    focused: "2",
    claudeAlert: [],
    claudeActive: [],
    mode: .shrink,
    lastRows: 1)
guard mediumFit.effectivePadH < preferredPad && mediumFit.effectivePadH > pillPadH else {
    fail("expected medium layout to reduce padding within bounds, got \(mediumFit.effectivePadH)")
}
guard mediumFit.effectiveCap == paddingMaxCap else {
    fail("expected medium layout to keep labels uncapped while shrinking padding, got cap \(mediumFit.effectiveCap)")
}

let tightFit = decideFit(
    pills: paddingPills,
    screenW: minimumFullWidth + 16 - 8,
    notchMinX: nil,
    notchMaxX: nil,
    isFullscreen: false,
    focused: "2",
    claudeAlert: [],
    claudeActive: [],
    mode: .shrink,
    lastRows: 1)
guard tightFit.effectivePadH == pillPadH else {
    fail("expected tight layout to reach minimum padding \(pillPadH), got \(tightFit.effectivePadH)")
}
guard tightFit.effectiveCap < paddingMaxCap else {
    fail("expected tight layout to reduce cap only after reaching minimum padding, got \(tightFit.effectiveCap)")
}

let fit = decideFit(
    pills: pills,
    screenW: screenW,
    notchMinX: notchMinX,
    notchMaxX: notchMaxX,
    isFullscreen: true,
    focused: "3",
    claudeAlert: [],
    claudeActive: [],
    mode: .shrink,
    lastRows: 1)

guard fit.rows == 1 else {
    fail("expected shrink layout to stay on one row, got \(fit.rows)")
}
guard let split = fit.row0Split, split > 0, split < pills.count else {
    fail("expected a two-sided notch split, got \(String(describing: fit.row0Split))")
}
let rightPad = fit.rightPadH ?? fit.effectivePadH
let rightCap = fit.rightCap ?? fit.effectiveCap
guard rightPad > fit.effectivePadH || rightCap > fit.effectiveCap else {
    fail("expected right segment to relax beyond global padding/cap \(fit.effectivePadH)/\(fit.effectiveCap), got \(rightPad)/\(rightCap)")
}

let rightPills = Array(pills[split...])
let expectedRightIDs = Set(rightPills.map { $0.ws })
guard fit.rightWsIDs == expectedRightIDs else {
    fail("expected right relaxation IDs \(expectedRightIDs), got \(fit.rightWsIDs)")
}

let baseWidth = stripWidth(pills: rightPills, cap: fit.effectiveCap, focused: "3",
                           claudeAlert: [], claudeActive: [], padH: fit.effectivePadH)
let relaxedWidth = stripWidth(pills: rightPills, cap: rightCap, focused: "3",
                              claudeAlert: [], claudeActive: [], padH: rightPad)
guard relaxedWidth > baseWidth else {
    fail("expected relaxed right width \(relaxedWidth) to exceed base width \(baseWidth)")
}
guard relaxedWidth <= rightSegW else {
    fail("expected relaxed right width \(relaxedWidth) to fit right segment \(rightSegW)")
}

let previousRefreshFit = FitDecision(
    rows: 1,
    rowAssignment: [[0, 1, 2]],
    effectiveCap: 8,
    effectivePadH: pillPadH,
    row0Split: 1,
    leftCap: nil,
    leftPadH: nil,
    leftWsIDs: [],
    rightCap: 14,
    rightPadH: nil,
    rightWsIDs: Set(["2", "3"]))
let afterDeletionFit = FitDecision(
    rows: 1,
    rowAssignment: [[0, 1]],
    effectiveCap: 8,
    effectivePadH: pillPadH,
    row0Split: 1,
    leftCap: nil,
    leftPadH: nil,
    leftWsIDs: [],
    rightCap: 18,
    rightPadH: nil,
    rightWsIDs: Set(["3"]))

let rebuildAfterDeletion = refreshRequiresRebuild(
    lastFitRows: 1,
    lastFitCap: 8,
    lastFitDecision: previousRefreshFit,
    lastVisiblePillIDs: ["1", "2", "3"],
    previousMode: .shrink,
    currentMode: .shrink,
    currentPillIDs: ["1", "3"],
    existingPillIDs: Set(["1", "2", "3"]),
    newFit: afterDeletionFit)
guard rebuildAfterDeletion else {
    fail("expected deletion of an existing visible pill to rebuild notch row stacks")
}

let previousPaddingFit = FitDecision(
    rows: 1,
    rowAssignment: [[0, 1]],
    effectiveCap: 60,
    effectivePadH: pillPadH,
    row0Split: nil,
    leftCap: nil,
    leftPadH: nil,
    leftWsIDs: [],
    rightCap: nil,
    rightPadH: nil,
    rightWsIDs: [])
let afterPaddingFit = FitDecision(
    rows: 1,
    rowAssignment: [[0, 1]],
    effectiveCap: 60,
    effectivePadH: pillPadH + 1,
    row0Split: nil,
    leftCap: nil,
    leftPadH: nil,
    leftWsIDs: [],
    rightCap: nil,
    rightPadH: nil,
    rightWsIDs: [])
guard !fitStructureMatchesForRefresh(previousPaddingFit, afterPaddingFit) else {
    fail("expected padding-only fit changes to refresh workspace widths")
}

let expandPills: [(ws: String, fullName: String, isFocused: Bool)] = [
    ("1", "dgapp", false),
    ("2", "code-reviews", false),
    ("3", "custom-taxonomy", false),
    ("4", "review-finder-dbapprovers", false),
    ("6", "review-finder-bug", false),
    ("7", "custom-bins", false),
    ("8", "visual-explainer", false),
    ("9", "my-prs-auto", false),
    ("A", "sentries", false),
    ("C", "dg-shell-utils", false),
    ("E", "base_taxonomy_duplicate_cleanup", false),
    ("Z", "General", true),
]

let expandScreenW: CGFloat = 2048
let expandNotchMinX: CGFloat = 1024
let expandNotchMaxX: CGFloat = 1156
let expandRightSegW = max(0, (expandScreenW - 8) - (expandNotchMaxX + 2))
let expandFit = decideFit(
    pills: expandPills,
    screenW: expandScreenW,
    notchMinX: expandNotchMinX,
    notchMaxX: expandNotchMaxX,
    isFullscreen: true,
    focused: "Z",
    claudeAlert: [],
    claudeActive: [],
    mode: .expand,
    lastRows: 1)

guard expandFit.rows == 2 else {
    fail("expected expanded layout to fit in two rows, got \(expandFit.rows)")
}
guard let expandSplit = expandFit.row0Split else {
    fail("expected expanded fullscreen layout to split row 0 around the notch")
}
let expandRow0Pills = expandFit.rowAssignment[0].map { expandPills[$0] }
let expandRightPills = Array(expandRow0Pills[min(expandSplit, expandRow0Pills.count)...])
let expandRightWidth = stripWidth(pills: expandRightPills, cap: expandFit.effectiveCap, focused: "Z",
                                  claudeAlert: [], claudeActive: [], padH: expandFit.effectivePadH)
guard expandRightWidth <= expandRightSegW else {
    fail("expected expanded row-0 right segment width \(expandRightWidth) to fit \(expandRightSegW); row0=\(expandRow0Pills.map { $0.ws }) split=\(expandSplit)")
}

// ── Span-fill tests ──────────────────────────────────────────────────────────
// expandFit has 2 rows: row 0 is split around the notch (left + right segments), row 1 is
// the overflow row. The span-fill post-pass should:
//   • expand left-segment pills to fill leftSegW  (right segment is non-empty)
//   • expand right-segment pills to fill rightSegW (row 1 is non-empty)
//   • NOT expand row-1 pills (no row 2 exists)

let expandLeftSegW = expandNotchMinX - 2 - 8   // mirrors decideFit's leftSegW calc
let expandRightSegWCalc = max(0, (expandScreenW - 8) - (expandNotchMaxX + 2))

let expandLeftPills  = Array(expandRow0Pills[0..<min(expandSplit, expandRow0Pills.count)])
let expandLeftWsIDs  = Set(expandLeftPills.map { $0.ws })
let expandRightWsIDs = Set(expandRightPills.map { $0.ws })

// Every left-segment pill should have a fill padH > effectivePadH
for p in expandLeftPills {
    let fillPad = expandFit.padFor(p.ws)
    guard fillPad > expandFit.effectivePadH else {
        fail("expected left-segment pill \(p.ws) span-fill padH \(fillPad) > effectivePadH \(expandFit.effectivePadH)")
    }
}

// Left segment strip should now fill (but not exceed) leftSegW
let expandLeftFillWidth = stripWidth(pills: expandLeftPills, cap: expandFit.effectiveCap, focused: "Z",
                                     claudeAlert: [], claudeActive: [],
                                     padH: expandFit.padFor(expandLeftPills[0].ws))
guard expandLeftFillWidth <= expandLeftSegW else {
    fail("expected span-fill left width \(expandLeftFillWidth) to fit leftSegW \(expandLeftSegW)")
}
guard expandLeftFillWidth > stripWidth(pills: expandLeftPills, cap: expandFit.effectiveCap, focused: "Z",
                                       claudeAlert: [], claudeActive: [], padH: expandFit.effectivePadH) else {
    fail("expected span-fill left width \(expandLeftFillWidth) to exceed base width")
}

// Every right-segment pill should also have a fill padH > effectivePadH (row 1 is non-empty)
for p in expandRightPills {
    let fillPad = expandFit.padFor(p.ws)
    guard fillPad > expandFit.effectivePadH else {
        fail("expected right-segment pill \(p.ws) span-fill padH \(fillPad) > effectivePadH \(expandFit.effectivePadH)")
    }
}

// Right segment strip should fill (but not exceed) rightSegW
let expandRightFillWidth = stripWidth(pills: expandRightPills, cap: expandFit.effectiveCap, focused: "Z",
                                      claudeAlert: [], claudeActive: [],
                                      padH: expandFit.padFor(expandRightPills[0].ws))
guard expandRightFillWidth <= expandRightSegWCalc else {
    fail("expected span-fill right width \(expandRightFillWidth) to fit rightSegW \(expandRightSegWCalc)")
}

// Row-1 pills should NOT have span-fill overrides (no row 2)
let expandRow1Indices = expandFit.rowAssignment.count > 1 ? expandFit.rowAssignment[1] : []
for i in expandRow1Indices {
    let ws = expandPills[i].ws
    guard expandFit.spanFillPadOverrides[ws] == nil else {
        fail("expected row-1 pill \(ws) to have no span-fill override (no row 2 exists)")
    }
}

// Changing spanFillPadOverrides should be detected as a structural fit change
let expandFitNoFill = FitDecision(rows: expandFit.rows, rowAssignment: expandFit.rowAssignment,
                                   effectiveCap: expandFit.effectiveCap,
                                   effectivePadH: expandFit.effectivePadH,
                                   row0Split: expandFit.row0Split)
guard !fitStructureMatchesForRefresh(expandFitNoFill, expandFit) else {
    fail("expected span-fill override change to be detected by fitStructureMatchesForRefresh")
}
SWIFT

    swiftc -D HUB_BAR_TEST -O -o "$COMPILE_OUT/hub_bar_fit" \
        -framework Cocoa "$THEME_SRC" "$LIB_DIR/hotkey_protocol.swift" "$harness"
    "$COMPILE_OUT/hub_bar_fit"
}

@test "fullscreen notch fit handles shrink relaxation and expanded row packing" {
    compile_and_run_harness
}
