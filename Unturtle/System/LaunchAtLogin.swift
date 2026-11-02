import ServiceManagement

/// Launch at login (DECISIONS #11), off by default.
enum LaunchAtLogin {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Returns the state macOS actually ended up in.
    static func set(_ on: Bool) -> Bool {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Unturtle: launch at login change failed: \(error.localizedDescription)")
        }
        return isEnabled
    }
}
