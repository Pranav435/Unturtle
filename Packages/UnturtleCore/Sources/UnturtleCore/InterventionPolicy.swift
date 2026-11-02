import Foundation

// policy.js. Transparent rules; every transition writes a note to the Policy log.

public struct LogEntry: Sendable, Equatable {
    public var now: Double
    public var text: String
    public var hi: Bool

    public init(now: Double, text: String, hi: Bool) {
        self.now = now; self.text = text; self.hi = hi
    }
}

public enum PolicyResponse: String, Sendable, Equatable, CaseIterable {
    case dismissNudge = "dismiss-nudge"
    case startBreak = "start-break"
    case later
    case dismissBreak = "dismiss-break"
    case breakDone = "break-done"
    case breakSkipped = "break-skipped"
    case falseAlert = "false-alert"
}

public struct InterventionPolicy: Sendable {
    public static let minute: Double = 60

    public var sound: Bool
    /// Apply the F1 and F2 fixes (DECISIONS #9). Parity tests run with false.
    public let fixes: Bool
    public let clock: SimClock

    /// 0 Observe, 1 Nudge, 2 Chime, 3 Break suggestion, 4 Break.
    public var level: Int = 0
    public private(set) var shownAt: Double = 0
    public private(set) var cooldownUntil: Double = 0
    public private(set) var snoozeUntil: Double = 0
    public private(set) var lastDismissAt: Double = -.infinity
    public private(set) var breakDismissals = 0
    public private(set) var reason = ""
    public private(set) var log: [LogEntry] = []

    public init(sound: Bool = true, fixes: Bool = true, clock: SimClock = SimClock(demo: true)) {
        self.sound = sound
        self.fixes = fixes
        self.clock = clock
    }

    public mutating func note(_ now: Double, _ text: String, hi: Bool = false) {
        log.append(LogEntry(now: now, text: text, hi: hi))
    }

    /// Called every tick with the detector's view. `dtSim` is used only by the F2 fix.
    @discardableResult
    public mutating func tick(now: Double, detector: DriftDetector, held: Bool, dtSim: Double) -> Int {
        let min = Self.minute
        if held { return level }
        if detector.state == .unsure || detector.state == .away {
            // JS: `shownAt += 0` (a no-op). F2 freezes the ladder timers for real.
            if fixes { shownAt += dtSim }
            return level
        }
        if !detector.drifting {
            // F1: the level 3 timeout must also fire after drift has cleared.
            if fixes && level == 3 && now - shownAt >= 6 * min {
                level3Timeout(now)
                return level
            }
            if level == 1 || level == 2 {
                note(now, "Back near your baseline. Nudge cleared on its own.")
                level = 0
            }
            return level
        }
        let pct = Int((detector.d * 100 + 0.5).rounded(.down))
        if level == 0 {
            if now < cooldownUntil || now < snoozeUntil { return 0 }
            if now - lastDismissAt < 60 * min {
                reason = "You dismissed the nudge at \(clock.label(lastDismissAt)). Repeating it won't help, so this time it's a break instead of another reminder."
                note(now, "Drift again. Nudge was dismissed last time \u{2192} offer a break instead.", hi: true)
                return show(3, now)
            }
            reason = "Your head has been about \(pct)% lower than your own baseline for 1\u{00BD} minutes."
            note(now, "Drift held 90 s (\u{2212}\(pct)%) \u{2192} level 1, corner nudge.", hi: true)
            return show(1, now)
        }
        if level == 1 && now - shownAt >= 2 * min {
            if sound {
                note(now, "Nudge ignored 2 min \u{2192} level 2, one soft chime.", hi: true)
                return show(2, now)
            }
            note(now, "Nudge ignored 2 min, sound is off \u{2192} suggest a break.", hi: true)
            return show(3, now)
        }
        if level == 2 && now - shownAt >= 2 * min {
            reason = "You've stayed leaned in through a nudge and a chime."
            note(now, "Still drifting after chime \u{2192} level 3, suggest a break.", hi: true)
            return show(3, now)
        }
        if level == 3 && now - shownAt >= 6 * min { level3Timeout(now) }
        return level
    }

    private mutating func level3Timeout(_ now: Double) {
        note(now, "Break card ignored 6 min \u{2192} hide it, quiet for 10 min. No further escalation.")
        level = 0
        cooldownUntil = now + 10 * Self.minute
    }

    private mutating func show(_ lv: Int, _ now: Double) -> Int {
        level = lv
        shownAt = now
        return lv
    }

    /// Holds the ladder's timers for `seconds` of real time that passed without a tick.
    public mutating func hold(_ seconds: Double) {
        shownAt += seconds
    }

    public mutating func respond(_ response: PolicyResponse, now: Double) {
        let min = Self.minute
        let lv = level
        switch response {
        case .dismissNudge:
            lastDismissAt = now
            cooldownUntil = now + 3 * min
            note(now, "You dismissed level \(lv). Quiet for 3 min; won't repeat the same nudge.", hi: true)
            level = 0
        case .startBreak:
            note(now, "Break accepted \u{2192} level 4, break in progress.", hi: true)
            level = 4
        case .later:
            snoozeUntil = now + 20 * min
            note(now, "Remind me later \u{2192} nothing for 20 min.")
            level = 0
        case .dismissBreak:
            breakDismissals += 1
            cooldownUntil = now + (breakDismissals >= 2 ? 45 : 15) * min
            note(now, breakDismissals >= 2
                 ? "Break dismissed twice \u{2192} backing off for 45 min. Prompts get rarer, not louder."
                 : "Break dismissed \u{2192} quiet for 15 min.")
            level = 0
        case .breakDone:
            cooldownUntil = now + 10 * min
            lastDismissAt = -.infinity
            note(now, "Break confirmed by you. Won't prompt again for 10 min.", hi: true)
            level = 0
        case .breakSkipped:
            cooldownUntil = now + 10 * min
            note(now, "Break skipped. Quiet for 10 min.")
            level = 0
        case .falseAlert:
            cooldownUntil = now + 5 * min
            note(now, "Marked as wrong \u{2192} alert line raised 2 points, on this Mac only.", hi: true)
            level = 0
        }
    }
}
