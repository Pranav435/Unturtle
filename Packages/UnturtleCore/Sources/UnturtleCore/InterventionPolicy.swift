import Foundation

// Transparent rules (ADR 0002, Phase 2 update); every transition writes a note to the Policy log.
// Nudge once a Posture fills its Trigger window, chime 30 s later, Break suggestion a minute
// after that. Dismiss quiets that Posture for 5 min; two dismissals within an hour turn the
// next prompt into a Break suggestion. Endurance can offer a Break before any drift.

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
    public static let chimeAfter = 30.0
    public static let breakAfterChime = 60.0
    /// With sound off, nudge → Break suggestion.
    public static let breakAfterNudgeSilent = 90.0
    public static let quietFor = 5 * minute
    public static let dismissalMemory = 60 * minute

    public var sound: Bool
    public let clock: SimClock

    /// 0 Observe, 1 Nudge, 2 Chime, 3 Break suggestion, 4 Break.
    public var level: Int = 0
    public private(set) var shownAt: Double = 0
    public private(set) var cooldownUntil: Double = 0
    public private(set) var snoozeUntil: Double = 0
    /// Quiet postures and when they may prompt again.
    public private(set) var quietUntil: [Posture: Double] = [:]
    /// Nudge dismissals, for the second-dismissal rule.
    public private(set) var dismissals: [Double] = []
    public private(set) var breakDismissals = 0
    /// The Posture the current prompt names (nil for an Endurance Break suggestion).
    public private(set) var posture: Posture?
    public private(set) var reason = ""
    public private(set) var log: [LogEntry] = []
    /// Times a Nudge cleared because the user sat back up.
    public private(set) var selfCorrections = 0
    private var enduranceOffered = false

    public init(sound: Bool = true, clock: SimClock = SimClock(demo: true)) {
        self.sound = sound
        self.clock = clock
    }

    public mutating func note(_ now: Double, _ text: String, hi: Bool = false) {
        log.append(LogEntry(now: now, text: text, hi: hi))
    }

    /// A fresh start (monitoring began, or a confirmed Break): Endurance may offer once more.
    public mutating func freshStart() { enduranceOffered = false }

    /// Called every tick with the detector's view.
    @discardableResult
    public mutating func tick(now: Double, detector: PostureDetector, held: Bool, dtSim: Double, endurance: Endurance? = nil) -> Int {
        if held { return level }
        guard detector.state == .ok || detector.state == .drift else {
            // Unsure, away, Frozen or someone else: the ladder's timers hold.
            shownAt += dtSim
            return level
        }
        if !detector.drifting {
            if level == 3 && now - shownAt >= 6 * Self.minute { level3Timeout(now); return level }
            if level == 1 || level == 2 {
                note(now, "Back near your baseline. Nudge cleared.")
                selfCorrections += 1
                level = 0
                return level
            }
            if level == 0 { offerEnduranceBreak(now, endurance) }
            return level
        }
        if level == 0 {
            if now < cooldownUntil || now < snoozeUntil { return 0 }
            // Only a Posture past its Line now: the lead of an old drift may sit under it.
            let open = detector.triggered.filter { (quietUntil[$0] ?? 0) <= now }
            guard let p = open.first else {
                offerEnduranceBreak(now, endurance)
                return level
            }
            posture = p
            dismissals.removeAll { now - $0 >= Self.dismissalMemory }
            if dismissals.count >= 2 {
                reason = "You've dismissed two nudges since \(clock.label(dismissals[0])). Another reminder won't help, so here's a break instead."
                note(now, "\(p.name) again after two dismissed nudges \u{2192} offer a break instead.", hi: true)
                dismissals = []
                return show(3, now)
            }
            let value = detector.reading?.values[p] ?? 0
            let far = (detector.scores[p] ?? 0) >= 2
            reason = Self.reason(p, value: value, far: far)
            note(now, "\(p.name) past your line \(far ? "5 s, well past it" : "20 s") (\(p.format(value))) \u{2192} level 1, corner nudge.", hi: true)
            return show(1, now)
        }
        if level == 1 {
            if sound && now - shownAt >= Self.chimeAfter {
                note(now, "Nudge ignored 30 s \u{2192} level 2, one soft chime.", hi: true)
                return show(2, now)
            }
            if !sound && now - shownAt >= Self.breakAfterNudgeSilent {
                reason = "You've stayed \(Self.phrase(posture)) through a nudge."
                note(now, "Nudge ignored 90 s, sound is off \u{2192} suggest a break.", hi: true)
                return show(3, now)
            }
        }
        if level == 2 && now - shownAt >= Self.breakAfterChime {
            reason = "You've stayed \(Self.phrase(posture)) through a nudge and a chime."
            note(now, "Still there a minute after the chime \u{2192} level 3, suggest a break.", hi: true)
            return show(3, now)
        }
        if level == 3 && now - shownAt >= 6 * Self.minute { level3Timeout(now) }
        return level
    }

    private mutating func offerEnduranceBreak(_ now: Double, _ endurance: Endurance?) {
        guard !enduranceOffered, let e = endurance, e.due, let typical = e.typical,
              now >= cooldownUntil, now >= snoozeUntil else { return }
        enduranceOffered = true
        posture = nil
        let usual = Int((typical / 60).rounded()), been = Int((e.since / 60).rounded(.down))
        reason = "Your posture usually holds about \(usual) minutes after a break. It's been \(been)."
        note(now, "Endurance: usually \(usual) min, it's been \(been) \u{2192} suggest a break before the slouch.", hi: true)
        show(3, now)
    }

    /// The Reason under "Why am I seeing this?" for a Nudge.
    static func reason(_ p: Posture, value: Double, far: Bool) -> String {
        let pct = Int((value * 100).rounded())
        let when = far ? ", well past your line" : " for about 20 seconds"
        switch p {
        case .headDrop: return "Your head has been about \(pct)% lower than your own baseline\(when)."
        case .leanIn: return "You've been about \(pct)% closer to the screen than your baseline\(when)."
        case .sink: return "You've been sitting lower in your chair than your baseline\(when)."
        case .sideLean: return "You've been leaning about \(Int(value.rounded()))° to one side\(when)."
        }
    }

    static func phrase(_ p: Posture?) -> String {
        switch p {
        case .headDrop: "with your head low"
        case .leanIn: "leaned in"
        case .sink: "low in your chair"
        case .sideLean: "leaning to one side"
        case nil: "away from your baseline"
        }
    }

    private mutating func level3Timeout(_ now: Double) {
        note(now, "Break card ignored 6 min \u{2192} hide it, quiet for 10 min. No further escalation.")
        level = 0
        cooldownUntil = now + 10 * Self.minute
    }

    @discardableResult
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
            dismissals.append(now)
            if let p = posture {
                quietUntil[p] = now + Self.quietFor
                note(now, "You dismissed the \(p.name.lowercased()) nudge (level \(lv)). \(p.name) is quiet for 5 min.", hi: true)
            } else {
                note(now, "You dismissed level \(lv).", hi: true)
            }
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
            dismissals = []
            note(now, "Break confirmed by you. Won't prompt again for 10 min.", hi: true)
            level = 0
        case .breakSkipped:
            cooldownUntil = now + 10 * min
            note(now, "Break skipped. Quiet for 10 min.")
            level = 0
        case .falseAlert:
            // The Session loosens the Line and writes the note with the numbers.
            if let p = posture { quietUntil[p] = now + Self.quietFor }
            level = 0
        }
    }
}
