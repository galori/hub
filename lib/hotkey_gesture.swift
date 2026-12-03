import Foundation

enum HotkeyGestureAction: Equatable {
    case showClusterOverlay(Bool)
    case toggleFullscreen
    case toggleNotchGap
}

enum HotkeyGestureEventType {
    case flagsChanged
    case keyDown
}

struct HotkeyGestureEvent {
    let type: HotkeyGestureEventType
    let keyCode: UInt16
    let leftShiftDown: Bool
    let rightShiftDown: Bool
    let leftOptionDown: Bool
    let rightOptionDown: Bool
    let otherModifierDown: Bool
    let timestamp: UInt64
}

struct HotkeyGestureRecognizer {
    private let rightShiftKeyCode: UInt16 = 60
    private let rightOptionKeyCode: UInt16 = 61
    private let doubleTapInterval: UInt64 = 400_000_000
    private var firstRightShiftTap: UInt64?
    private var firstRightOptionTap: UInt64?
    private var clusterOverlayVisible = false

    mutating func process(_ event: HotkeyGestureEvent) -> [HotkeyGestureAction] {
        if event.type == .keyDown {
            firstRightShiftTap = nil
            firstRightOptionTap = nil
            return []
        }

        var actions: [HotkeyGestureAction] = []
        let bothShiftsDown = event.leftShiftDown && event.rightShiftDown
        if bothShiftsDown != clusterOverlayVisible {
            clusterOverlayVisible = bothShiftsDown
            actions.append(.showClusterOverlay(bothShiftsDown))
        }
        actions.append(contentsOf: processModifierTap(event))
        return actions
    }

    // Right Shift double-tap toggles fullscreen; Right Option double-tap toggles
    // the notch gap. Any other modifier press, or typing, cancels a pending tap.
    private mutating func processModifierTap(_ event: HotkeyGestureEvent) -> [HotkeyGestureAction] {
        switch event.keyCode {
        case rightShiftKeyCode:
            firstRightOptionTap = nil
            if event.otherModifierDown || event.leftShiftDown
                || event.leftOptionDown || event.rightOptionDown {
                firstRightShiftTap = nil
                return []
            }
            guard event.rightShiftDown else { return [] }
            return consumeDoubleTap(&firstRightShiftTap, at: event.timestamp,
                                    action: .toggleFullscreen)
        case rightOptionKeyCode:
            firstRightShiftTap = nil
            if event.otherModifierDown || event.leftOptionDown
                || event.leftShiftDown || event.rightShiftDown {
                firstRightOptionTap = nil
                return []
            }
            guard event.rightOptionDown else { return [] }
            return consumeDoubleTap(&firstRightOptionTap, at: event.timestamp,
                                    action: .toggleNotchGap)
        default:
            firstRightShiftTap = nil
            firstRightOptionTap = nil
            return []
        }
    }

    private func consumeDoubleTap(_ firstTap: inout UInt64?, at timestamp: UInt64,
                                  action: HotkeyGestureAction) -> [HotkeyGestureAction] {
        if let first = firstTap,
           timestamp >= first,
           timestamp - first < doubleTapInterval {
            firstTap = nil
            return [action]
        }
        firstTap = timestamp
        return []
    }

    mutating func reset() -> [HotkeyGestureAction] {
        firstRightShiftTap = nil
        firstRightOptionTap = nil
        guard clusterOverlayVisible else { return [] }
        clusterOverlayVisible = false
        return [.showClusterOverlay(false)]
    }

    mutating func synchronize(leftShiftDown: Bool, rightShiftDown: Bool) -> [HotkeyGestureAction] {
        firstRightShiftTap = nil
        firstRightOptionTap = nil
        clusterOverlayVisible = leftShiftDown && rightShiftDown
        return [.showClusterOverlay(clusterOverlayVisible)]
    }
}
