import AppKit
import SwiftUI

/// A borderless, non-activating panel in the top-right corner of the active screen.
/// It floats over full-screen apps and on every Space, and never takes keyboard focus
/// unless `allowsKey` (the Break panel, which the user chose).
final class FloatingPanel: NSPanel {
    private let allowsKey: Bool
    /// The corner the panel hangs from. `fit()` keeps it fixed as the content changes size.
    var topRight: NSPoint?

    init(content: some View, allowsKey: Bool = false, clickThrough: Bool = false) {
        self.allowsKey = allowsKey
        super.init(contentRect: NSRect(x: 0, y: 0, width: 320, height: 100),
                   styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = !allowsKey
        isOpaque = false
        backgroundColor = .clear
        hasShadow = !clickThrough
        ignoresMouseEvents = clickThrough
        animationBehavior = .none
        let host = NSHostingController(rootView: AnyView(content))
        // Sized by fit(), never by the hosting controller: letting both resize the window
        // re-enters Auto Layout and overflows the stack (seen twice; see BUILD_LOG Notes).
        host.sizingOptions = []
        contentViewController = host
        // If the content resizes the window by itself, hang it back from its corner (next turn,
        // never inside AppKit's own layout pass).
        resizeToken = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification, object: self, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { DispatchQueue.main.async { self?.reanchor() } }
        }
    }

    private var resizeToken: NSObjectProtocol?
    /// The size `fit()` last set; a different size means the content resized the window itself.
    private var fittedSize: NSSize = .zero

    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }

    /// Sizes the panel to its content and hangs it from `topRight`. Never call it from
    /// inside a SwiftUI update; PanelController defers it to the next main-queue turn.
    func fit() {
        guard let tr = topRight, let host = contentViewController as? NSHostingController<AnyView> else { return }
        // sizeThatFits measures the SwiftUI content even before its first layout pass,
        // where fittingSize can still be zero (which once left panels hanging off-screen).
        var size = host.sizeThatFits(in: NSSize(width: 2000, height: 2000))
        if size.width < 1 || size.height < 1 {
            host.view.layoutSubtreeIfNeeded()
            size = host.view.fittingSize
        }
        fittedSize = size
        setFrame(NSRect(x: tr.x - size.width, y: tr.y - size.height, width: size.width, height: size.height), display: true)
    }

    /// Keeps the top-right corner on `topRight` after a self-initiated resize.
    private func reanchor() {
        guard let tr = topRight, frame.size != fittedSize else { return }
        let f = frame
        guard abs(f.maxX - tr.x) > 0.5 || abs(f.maxY - tr.y) > 0.5 else { return }
        setFrameOrigin(NSPoint(x: tr.x - f.width, y: tr.y - f.height))
    }
}

/// Shows and hides the Nudge, Break invite, Break room, Camera moved prompt, toast and edge glow.
/// Content views live in UI/Panels and bind to AppModel.
final class PanelController {
    private unowned let model: AppModel
    private var nudge: FloatingPanel?
    private var card: FloatingPanel?
    private lazy var room = BreakRoomController(model: model)
    private var scene: FloatingPanel?
    private var toastPanel: FloatingPanel?
    private var toastText = ToastText()
    private var toastTimer: Timer?
    private var edges: [FloatingPanel] = []
    private var screensToken: NSObjectProtocol?

    init(model: AppModel) {
        self.model = model
        // A display came, went or changed size: a glow that's up is rebuilt for the screens now attached.
        screensToken = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.edges.isEmpty else { return }
                self.setEdgeGlow(false)
                self.setEdgeGlow(true)
            }
        }
    }

    func show(level: Int) {
        switch level {
        case 1, 2:
            if nudge == nil { nudge = FloatingPanel(content: NudgePanel(model: model)) }
            present(nudge!)
        case 3:
            if card == nil { card = FloatingPanel(content: InvitePanel(model: model)) }
            present(card!)
        default: break
        }
    }

    func hidePrompts() {
        dismiss(nudge)
        dismiss(card)
    }

    func showBreak() {
        hidePrompts()
        // A fresh panel per break, so the cards' onAppear (VoiceOver focus) runs every time.
        room.show()
    }

    func hideBreak() { room.hide() }

    func showScene() {
        hidePrompts()
        if scene == nil { scene = FloatingPanel(content: ScenePanel(model: model)) }
        present(scene!)
    }

    func hideScene() { dismiss(scene) }

    /// Re-fits visible panels after their content changed size (Why disclosure, break title).
    func relayout() {
        // SwiftUI applies the change on its own schedule, so re-fit after it has rendered.
        for delay in [0.0, 0.05, 0.2] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                for p in [self.nudge, self.card, self.scene, self.toastPanel].compactMap({ $0 }) where p.isVisible { p.fit() }
            }
        }
    }

    func toast(_ text: String) {
        toastText.text = text
        if toastPanel == nil { toastPanel = FloatingPanel(content: ToastPanel(toast: toastText)) }
        toastTimer?.invalidate()
        // Next turn: a toast that ends a break must not hang under the Break panel that is leaving.
        DispatchQueue.main.async { [weak self] in
            guard let self, let toastPanel = self.toastPanel else { return }
            let below = [self.card, self.nudge, self.scene].compactMap { $0 }.first { $0.isVisible }
            self.present(toastPanel, below: below)
            self.relayout()
        }
        toastTimer = Timer.scheduledTimer(withTimeInterval: 2.6, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss(self?.toastPanel) }
        }
    }

    func setEdgeGlow(_ on: Bool) {
        if on, edges.isEmpty {
            edges = NSScreen.screens.map { screen in
                let p = FloatingPanel(content: EdgeGlowView(), clickThrough: true)
                p.collectionBehavior.insert(.stationary)
                p.setFrame(screen.frame, display: false)
                p.alphaValue = 0
                p.orderFrontRegardless()
                fade(p, to: 1)
                return p
            }
        } else if !on, !edges.isEmpty {
            edges.forEach { $0.orderOut(nil) }
            edges = []
        }
    }

    // MARK: Presentation

    private static var activeScreen: NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }

    private func present(_ panel: FloatingPanel, key: Bool = false, below other: NSWindow? = nil) {
        guard let screen = Self.activeScreen else { return }
        let vf = screen.visibleFrame
        var top = vf.maxY - Theme.panelInset
        if let other, other.isVisible { top = other.frame.minY - Theme.m }
        panel.topRight = NSPoint(x: vf.maxX - Theme.panelInset, y: top)
        panel.fit()
        // Shown and hidden instantly. Window-level fade/slide animations were interrupted by the
        // re-fits that follow a show, leaving panels stuck half-transparent or never ordered out
        // (BUILD_LOG Notes); a prompt that reliably appears and goes matters more than 200 ms of motion.
        panel.alphaValue = 1
        if key { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
    }

    private func dismiss(_ panel: FloatingPanel?) {
        guard let panel, panel.isVisible else { return }
        panel.orderOut(nil)
    }

    private func fade(_ panel: NSWindow, to alpha: CGFloat) {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = alpha
        }
    }
}

/// The toast's text, observable so one panel can be reused.
@Observable final class ToastText {
    var text = ""
}
