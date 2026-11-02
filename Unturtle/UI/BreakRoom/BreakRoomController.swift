import AppKit
import Observation
import SwiftUI
import UnturtleCore

/// A borderless panel that takes key focus (the user started this break) and maps Esc, Space
/// and Return to the Break room's actions.
final class RoomPanel: NSPanel {
    var onKey: ((UInt16) -> Bool)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Esc, Space, Return and M are taken here, before any responder (a focused control, the
    /// hosting view) can use them, so they always mean the same thing in the room.
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, event.modifierFlags.isDisjoint(with: [.command, .control, .option]),
           [53, 49, 36, 76, 46].contains(event.keyCode) {
            if !event.isARepeat, onKey?(event.keyCode) == true { return }
            if event.isARepeat { return }
        }
        super.sendEvent(event)
    }

    override func keyDown(with event: NSEvent) {
        if !event.isARepeat, onKey?(event.keyCode) == true { return }
        if event.isARepeat, [53, 49, 36, 76].contains(event.keyCode) { return }
        super.keyDown(with: event)
    }

    override func cancelOperation(_ sender: Any?) { _ = onKey?(53) }
}

/// Presents the full-screen Break room and drives its music from the Break's events.
final class BreakRoomController {
    private unowned let model: AppModel
    private var panel: RoomPanel?
    private let music = BreakMusic()

    init(model: AppModel) { self.model = model }

    var isShown: Bool { panel?.isVisible == true }

    func show() {
        hide()
        guard let screen = Self.targetScreen() else { return }
        let panel = RoomPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue - 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.isOpaque = true
        panel.backgroundColor = .black
        panel.hasShadow = false
        panel.animationBehavior = .none
        panel.title = "Break room"
        let host = NSHostingController(rootView: BreakRoomView(model: model))
        host.sizingOptions = []
        panel.contentViewController = host
        panel.setFrame(screen.frame, display: true)
        panel.onKey = { [weak self] code in self?.handleKey(code) ?? false }
        self.panel = panel

        model.pipeline.setMirrorWanted(true)
        model.onBreakEvent = { [weak self] event in self?.handle(event) }
        syncMusic()
        music.start()
        observe()

        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.alphaValue = reduce ? 1 : 0
        panel.makeKeyAndOrderFront(nil)
        if !reduce {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.25
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
            } completionHandler: { MainActor.assumeIsolated { panel.alphaValue = 1 } }
        }
    }

    func hide() {
        guard let panel else { return }
        self.panel = nil
        panel.onKey = nil
        panel.orderOut(nil)
        panel.contentViewController = nil
        model.onBreakEvent = nil
        model.pipeline.setMirrorWanted(false)
        music.stop()
    }

    // MARK: Screen

    /// The screen holding the key window, else the one under the pointer.
    private static func targetScreen() -> NSScreen? {
        if let s = NSApp.keyWindow?.screen { return s }
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }

    // MARK: Keys

    private func handleKey(_ code: UInt16) -> Bool {
        guard let phase = model.guided?.phase else { return false }
        switch code {
        case 53:  // Esc
            if case .summary = phase { model.finishBreak(done: false) } else { model.leaveBreak() }
            return true
        case 49:  // Space: skips the move on, or the one named Up next
            switch phase {
            case .watch, .move, .upNext: model.skipMove(); return true
            default: return false
            }
        case 36, 76:  // Return, keypad Enter
            switch phase {
            case .keepGoing: model.keepGoing(); return true
            case .summary: model.finishBreak(done: true); return true
            default: return false
            }
        case 46:  // M: mute, for keyboard users (the buttons take no focus)
            guard model.breakMusic else { return false }
            model.toggleMute()
            return true
        default:
            return false
        }
    }

    // MARK: Music and cue tones

    /// Cue tones (no voice coach, no tone per rep): Go, matched and lost on holds, a tick for each
    /// of a hold's last 3 s, a chime when a move completes. They follow Break music and the mute.
    private func handle(_ event: BreakEvent) {
        switch event {
        case .go: music.go()
        case .matched(let i): if isHold(i) { music.matched() }
        case .lost(let i): if isHold(i) { music.lost() }
        case .countdown: music.tick()
        case .held:
            music.chime()
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        case .summary: music.fadeOut()
        default: break
        }
    }

    /// Reps go up and down every second or two, so matched and lost would sound per rep: holds only.
    private func isHold(_ i: Int) -> Bool {
        guard let moves = model.guided?.routine.moves, moves.indices.contains(i) else { return false }
        if case .hold = moves[i].kind { return true }
        return false
    }

    /// Intensity from the phase: watch, up next and Keep going 0.7, holds 0.35, reps and standing moves 1.
    private func syncMusic() {
        music.silenced = !model.breakMusic || model.musicMuted
        guard let guided = model.guided else { return }
        switch guided.phase {
        case .watch, .upNext: music.intensity = 0.7
        case .move:
            if let move = guided.current {
                if case .reps = move.kind { music.intensity = 1 } else { music.intensity = move.standing ? 1 : 0.35 }
            }
        case .keepGoing: music.intensity = 0.7
        case .summary: music.fadeOut()
        }
    }

    /// Re-arms itself after each change to the phase or the mute state.
    private func observe() {
        guard panel != nil else { return }
        withObservationTracking {
            _ = model.guided?.phase
            _ = model.musicMuted
            _ = model.breakMusic
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self, self.panel != nil else { return }
                    self.syncMusic()
                    self.observe()
                }
            }
        }
    }
}
