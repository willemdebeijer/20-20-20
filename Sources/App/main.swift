import AppKit
import Foundation

private func parseIntervalSeconds(from arguments: [String]) -> TimeInterval {
    let defaultInterval: TimeInterval = 20 * 60
    guard let flagIndex = arguments.firstIndex(of: "--seconds"),
          arguments.indices.contains(flagIndex + 1),
          let value = Double(arguments[flagIndex + 1]),
          value >= 1
    else {
        return defaultInterval
    }
    return value
}

if CommandLine.arguments.contains("--enable-login-item") {
    do {
        try LoginItemManager.enable()
        print("Login item status: \(LoginItemManager.statusDescription)")
        exit(0)
    } catch {
        fputs("Failed to enable login item: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
}

let intervalSeconds = parseIntervalSeconds(from: CommandLine.arguments)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let delegate = AppDelegate(intervalSeconds: intervalSeconds)
app.delegate = delegate
app.run()
