import AppKit

/// Stops the camera on system sleep, display sleep, screen lock or a session switch,
/// and resumes once every one of those has cleared.
final class SystemEvents {
    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []
    private var reasons = Set<String>()
    private let onStop: @MainActor () -> Void
    private let onResume: @MainActor () -> Void

    init(onStop: @escaping @MainActor () -> Void, onResume: @escaping @MainActor () -> Void) {
        self.onStop = onStop
        self.onResume = onResume
        let ws = NSWorkspace.shared.notificationCenter
        observe(ws, NSWorkspace.willSleepNotification, stop: "sleep")
        observe(ws, NSWorkspace.didWakeNotification, resume: "sleep")
        observe(ws, NSWorkspace.screensDidSleepNotification, stop: "screens")
        observe(ws, NSWorkspace.screensDidWakeNotification, resume: "screens")
        observe(ws, NSWorkspace.sessionDidResignActiveNotification, stop: "session")
        observe(ws, NSWorkspace.sessionDidBecomeActiveNotification, resume: "session")
        let dc = DistributedNotificationCenter.default()
        observe(dc, Notification.Name("com.apple.screenIsLocked"), stop: "lock")
        observe(dc, Notification.Name("com.apple.screenIsUnlocked"), resume: "lock")
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, stop reason: String) {
        tokens.append((center, center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let wasClear = self.reasons.isEmpty
                self.reasons.insert(reason)
                if wasClear { self.onStop() }
            }
        }))
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, resume reason: String) {
        tokens.append((center, center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.reasons.remove(reason) != nil, self.reasons.isEmpty else { return }
                self.onResume()
            }
        }))
    }
}
