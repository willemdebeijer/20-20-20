import Foundation
import ServiceManagement

/// Manages the optional "Start at Login" setting via macOS SMAppService.
enum LoginItemManager {
    static var isSupported: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }

    static var isEnabled: Bool {
        guard isSupported else { return false }
        return SMAppService.mainApp.status == .enabled
    }

    static var statusDescription: String {
        guard isSupported else { return "unsupported" }
        switch SMAppService.mainApp.status {
        case .notRegistered: return "notRegistered"
        case .enabled: return "enabled"
        case .requiresApproval: return "requiresApproval"
        case .notFound: return "notFound"
        @unknown default: return "unknown"
        }
    }

    static func enable() throws {
        guard isSupported else { return }
        if !isEnabled {
            try SMAppService.mainApp.register()
        }
    }

    @discardableResult
    static func toggle() -> Bool {
        guard isSupported else { return false }
        do {
            if isEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            return isEnabled
        } catch {
            return isEnabled
        }
    }
}
