import Foundation

enum PassthroughState: String {
    case off
    case auto        // entered because a passthrough app became frontmost
    case manual      // entered by `hub passthrough on`
    case suppressed  // turned off by hand while a passthrough app is still frontmost
}

enum PassthroughAction: Equatable {
    case enter
    case exit
    case none
}

enum PassthroughPolicy {
    static let defaultApps: [String] = [
        "com.apple.ScreenSharing",
        "com.apple.RemoteDesktop",
        "com.microsoft.rdc.macos",
    ]

    static func parseApps(_ data: Data) -> [String]? {
        try? JSONDecoder().decode([String].self, from: data)
    }

    static func decide(frontmost: String?,
                       apps: [String],
                       state: PassthroughState) -> (state: PassthroughState, action: PassthroughAction) {
        let inPassthroughApp = frontmost.map(apps.contains) ?? false
        switch state {
        case .manual:
            return (.manual, .none)
        case .off:
            return inPassthroughApp ? (.auto, .enter) : (.off, .none)
        case .auto:
            return inPassthroughApp ? (.auto, .none) : (.off, .exit)
        case .suppressed:
            return inPassthroughApp ? (.suppressed, .none) : (.off, .none)
        }
    }
}
