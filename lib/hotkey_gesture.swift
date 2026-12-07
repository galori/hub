import Foundation

enum HotkeyGestureAction: Equatable {
    case showClusterOverlay(Bool)
    case toggleFullscreen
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
    private let doubleTapInterval: UInt64 = 400_000_000
    private var firstRightShiftTap: UInt64?
    private var clusterOverlayVisible = false

    mutating func process(_ event: HotkeyGestureEvent) -> [HotkeyGestureAction] {
        if event.type == .keyDown {
            firstRightShiftTap = nil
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

    // Right Shift double-tap toggles fullscreen. Any other modifier press, or
    // typing, cancels a pending tap.
    private mutating func processModifierTap(_ event: HotkeyGestureEvent) -> [HotkeyGestureAction] {
        switch event.keyCode {
        case rightShiftKeyCode:
            if event.otherModifierDown || event.leftShiftDown
                || event.leftOptionDown || event.rightOptionDown {
                firstRightShiftTap = nil
                return []
            }
            guard event.rightShiftDown else { return [] }
            return consumeDoubleTap(&firstRightShiftTap, at: event.timestamp,
                                    action: .toggleFullscreen)
        default:
            firstRightShiftTap = nil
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
        guard clusterOverlayVisible else { return [] }
        clusterOverlayVisible = false
        return [.showClusterOverlay(false)]
    }

    mutating func synchronize(leftShiftDown: Bool, rightShiftDown: Bool) -> [HotkeyGestureAction] {
        firstRightShiftTap = nil
        clusterOverlayVisible = leftShiftDown && rightShiftDown
        return [.showClusterOverlay(clusterOverlayVisible)]
    }
}
