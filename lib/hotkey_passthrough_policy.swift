import Foundation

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
                       state: PassthroughState) -> PassthroughState {
        let inPassthroughApp = frontmost.map(apps.contains) ?? false
        switch state {
        case .manual:
            return .manual
        case .off:
            return inPassthroughApp ? .auto : .off
        case .auto:
            return inPassthroughApp ? .auto : .off
        case .suppressed:
            return inPassthroughApp ? .suppressed : .off
        }
    }
}
