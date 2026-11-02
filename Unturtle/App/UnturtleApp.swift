import AppKit
import SwiftUI

@main
struct UnturtleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    private var model: AppModel { delegate.model }

    var body: some Scene {
        Window("Unturtle", id: "main") {
            MainWindow(model: model)
                .windowBridge(model)
        }
        .defaultSize(width: 720, height: 560)

        Window(Copy.consentTitle, id: "consent") {
            ConsentWindow(model: model).windowBridge(model)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Window("Calibration", id: "calibration") {
            CalibrationWindow(model: model)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Settings {
            SettingsView(model: model)
        }
    }
}

/// Owns the model and the menu bar item, so the item is there from launch whether or not a window opens.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()
    private var menuBar: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBar = MenuBarController(model: model)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { model.openMain() }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) { model.pipeline.stop() }
}

private struct WindowBridge: ViewModifier {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openSettings) private var openSettings

    func body(content: Content) -> some View {
        content.onAppear {
            guard model.openWindow == nil else { return }
            let open = openWindow, dismiss = dismissWindow, settings = openSettings
            model.openWindow = { id in
                switch id {
                // The Settings scene has no window id. The menu bar popover is AppKit-hosted, so it
                // can't use SettingsLink; it comes here for the scene's openSettings action.
                case "settings": settings()
                // The Today window is gone; the dashboard is the main window.
                case "today": open(id: "main")
                default: open(id: id)
                }
            }
            model.dismissWindow = { dismiss(id: $0) }
            model.start()
        }
    }
}

extension View {
    /// Hands the scene's window actions to the model and starts it, once.
    func windowBridge(_ model: AppModel) -> some View {
        modifier(WindowBridge(model: model))
    }
}
