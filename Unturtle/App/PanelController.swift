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
        host.sizingOptions = []
        contentViewController = host
    }

    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }

    /// Sizes the panel to its content and hangs it from `topRight`. Never call it from
    /// inside a SwiftUI update; PanelController defers it to the next main-queue turn.
    func fit() {
        guard let tr = topRight, let view = contentViewController?.view else { return }
        let size = view.fittingSize
        setFrame(NSRect(x: tr.x - size.width, y: tr.y - size.height, width: size.width, height: size.height), display: true)
    }
}

/// Shows and hides the Nudge, Break suggestion, Break panel, toast and edge glow.
/// Content views live in UI/Panels and bind to AppModel.
final class PanelController {
    private unowned let model: AppModel
    private var nudge: FloatingPanel?
    private var card: FloatingPanel?
    private var breaking: FloatingPanel?
    private var toastPanel: FloatingPanel?
    private var toastText = ToastText()
    private var toastTimer: Timer?
    private var edges: [FloatingPanel] = []
    /// Panels fading out; they no longer count as visible for stacking.
    private var leaving = Set<ObjectIdentifier>()

    init(model: AppModel) { self.model = model }

    func show(level: Int) {
        switch level {
        case 1, 2:
            if nudge == nil { nudge = FloatingPanel(content: NudgePanel(model: model)) }
            present(nudge!)
        case 3:
            if card == nil { card = FloatingPanel(content: BreakCardPanel(model: model)) }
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
        // A fresh panel per break, so its onAppear (VoiceOver focus on the title) runs every time.
        breaking?.orderOut(nil)
        breaking = FloatingPanel(content: BreakingPanel(model: model), allowsKey: true)
        present(breaking!, key: true)
    }

    func hideBreak() { dismiss(breaking) }

    /// Re-fits visible panels after their content changed size (Why disclosure, break title).
    func relayout() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            for p in [nudge, card, breaking, toastPanel].compactMap({ $0 }) where p.isVisible { p.fit() }
        }
    }

    func toast(_ text: String) {
        toastText.text = text
        if toastPanel == nil { toastPanel = FloatingPanel(content: ToastPanel(toast: toastText)) }
        toastTimer?.invalidate()
        // Next turn: a toast that ends a break must not hang under the Break panel that is leaving.
        DispatchQueue.main.async { [weak self] in
            guard let self, let toastPanel = self.toastPanel else { return }
            let below = [self.breaking, self.card, self.nudge].compactMap { $0 }
                .first { $0.isVisible && !self.leaving.contains(ObjectIdentifier($0)) }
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
        let wasLeaving = leaving.remove(ObjectIdentifier(panel)) != nil
        let vf = screen.visibleFrame
        var top = vf.maxY - Theme.panelInset
        if let other, other.isVisible { top = other.frame.minY - Theme.m }
        panel.topRight = NSPoint(x: vf.maxX - Theme.panelInset, y: top)
        panel.fit()
        let wasVisible = panel.isVisible && panel.alphaValue > 0 && !wasLeaving
        let target = panel.frame
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if !wasVisible {
            panel.alphaValue = 0
            // Enter with a fade and an 8 pt slide from the right; fade only with Reduce Motion.
            if !reduceMotion { panel.setFrame(target.offsetBy(dx: 8, dy: 0), display: false) }
        }
        if key { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
        if !wasVisible {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.2
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
                if !reduceMotion { panel.animator().setFrame(target, display: true) }
            }
        }
    }

    private func dismiss(_ panel: FloatingPanel?) {
        guard let panel, panel.isVisible else { return }
        leaving.insert(ObjectIdentifier(panel))
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            panel.animator().alphaValue = 0
        } completionHandler: {
            MainActor.assumeIsolated {
                guard self.leaving.contains(ObjectIdentifier(panel)) else { return }
                self.leaving.remove(ObjectIdentifier(panel))
                panel.orderOut(nil)
            }
        }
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
