import AppKit
import SwiftUI

@main
struct UnturtleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("Unturtle", id: "main") {
            MainWindow(model: model)
                .windowBridge(model, delegate: delegate)
        }
        .defaultSize(width: 720, height: 560)

        Window(Copy.consentTitle, id: "consent") {
            ConsentWindow(model: model).windowBridge(model, delegate: delegate)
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

        MenuBarExtra {
            MenuBarContent(model: model).windowBridge(model, delegate: delegate)
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var model: AppModel?

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { model?.openMain() }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) { model?.pipeline.stop() }
}

private struct WindowBridge: ViewModifier {
    let model: AppModel
    let delegate: AppDelegate
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    func body(content: Content) -> some View {
        content.onAppear {
            guard model.openWindow == nil else { return }
            let open = openWindow, dismiss = dismissWindow
            model.openWindow = { id in
                switch id {
                // The Settings scene has no window id; the app's Settings command opens it.
                case "settings": NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                // The Today window is gone; the dashboard is the main window.
                case "today": open(id: "main")
                default: open(id: id)
                }
            }
            model.dismissWindow = { dismiss(id: $0) }
            delegate.model = model
            model.start()
        }
    }
}

extension View {
    /// Hands the scene's window actions to the model and starts it, once.
    func windowBridge(_ model: AppModel, delegate: AppDelegate) -> some View {
        modifier(WindowBridge(model: model, delegate: delegate))
    }
}
