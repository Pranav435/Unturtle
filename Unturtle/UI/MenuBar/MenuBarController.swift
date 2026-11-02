import AppKit
import SwiftUI

/// The menu bar item: the turtle, its shell filling toward the sitting limit, beside the sit time
/// ("38m"); a click opens the popover. An AppKit status item rather than `MenuBarExtra`, whose label
/// drops custom accessibility labels and fonts: here VoiceOver hears `menuBarSpoken` and the digits
/// keep a fixed width.
final class MenuBarController: NSObject {
    private let model: AppModel
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    /// The pose and fill on the button now; the image is redrawn only when they change.
    private var drawnPose: MenuBarGlyph.Pose?
    private var drawnFill: Double?
    private var activeToken: NSObjectProtocol?

    init(model: AppModel) {
        self.model = model
        super.init()
        let host = NSHostingController(rootView: MenuBarContent(model: model) { [weak self] in self?.close() })
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        if let button = item.button {
            button.target = self
            button.action = #selector(toggle)
            button.imagePosition = .imageLeading
            button.font = .monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
        }
        observe()
    }

    /// Re-arms itself after each change to what the item shows.
    private func observe() {
        withObservationTracking {
            render()
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.observe() }
            }
        }
    }

    private func render() {
        guard let button = item.button else { return }
        let pose = model.menuBarPose, fill = model.menuBarShellFill
        if pose != drawnPose || fill != drawnFill {
            button.image = MenuBarGlyph.image(pose, fill: fill)
            drawnPose = pose
            drawnFill = fill
        }
        let text = model.menuBarText
        if button.title != text { button.title = text }
        let spoken = model.menuBarSpoken
        button.setAccessibilityLabel(spoken)
        button.toolTip = spoken
    }

    @objc private func toggle() {
        guard let button = item.button else { return }
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        focusPopover()
    }

    /// Keyboard and VoiceOver focus go into the popover. Activating the app can hand key back to
    /// the main window, so the popover takes it again once the app is active.
    private func focusPopover() {
        popover.contentViewController?.view.window?.makeKey()
        guard !NSApp.isActive else { return }
        if let token = activeToken { NotificationCenter.default.removeObserver(token) }
        activeToken = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let token = self.activeToken { NotificationCenter.default.removeObserver(token) }
                self.activeToken = nil
                if self.popover.isShown { self.popover.contentViewController?.view.window?.makeKey() }
            }
        }
        NSApp.activate()
    }

    /// The popover's buttons that open a window or the Break room close it first.
    private func close() {
        if popover.isShown { popover.performClose(nil) }
    }
}
