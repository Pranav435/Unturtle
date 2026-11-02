import Foundation

// Transparent rules (ADR 0002, Phase 2 update); every transition writes a note to the Policy log.
// Nudge once a Posture fills its Trigger window, chime 30 s later, Break suggestion a minute
// after that. Dismiss quiets that Posture for 5 min; two dismissals within an hour turn the
// next prompt into a Break invite. Endurance and the Sitting clock can offer a Break before any
// drift. Phase 3: all invites share one budget (no invite within 30 min of the last, except the
// two-dismissals escalation), and a call that just ended holds every invite for a minute.
// Phase 5 (DECISIONS 66–72, 78): every one of those times comes from `PromptTiming` (Balanced is the
// above; the invite is timed from the Nudge, so sound off changes nothing), the Chime and the
// invite may be Never, and Endurance invites may be off.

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
    public static let dismissalMemory = 60 * minute
    /// After a call ends, invites wait this long (DECISION 50).
    public static let afterCall = 60.0

    public var sound: Bool
    public let clock: SimClock
    /// Settings → Prompts; changes apply at the next tick.
    public var timing: PromptTiming
    /// "Invite me before my usual slouch".
    public var enduranceInvites = true

    /// 0 Observe, 1 Nudge, 2 Chime, 3 Break suggestion, 4 Break.
    public var level: Int = 0
    public private(set) var shownAt: Double = 0
    /// When the current Nudge first showed: the Chime and the invite are timed from it.
    public private(set) var nudgedAt: Double = 0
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
    /// Why the latest level 3 invite came: `.posture(p)` from the Ladder, `.endurance`, `.longSit`.
    public private(set) var inviteReason: InviteReason?
    /// When the latest invite was shown (nil: none yet).
    public private(set) var lastInviteAt: Double?
    /// No invite may show before this (set when a call ends).
    public private(set) var inviteHeldUntil: Double = 0
    public private(set) var log: [LogEntry] = []
    /// Times a Nudge cleared because the user sat back up.
    public private(set) var selfCorrections = 0
    private var enduranceOffered = false

    public init(sound: Bool = true, clock: SimClock = SimClock(demo: true), timing: PromptTiming = .balanced) {
        self.sound = sound
        self.clock = clock
        self.timing = timing
    }

    public mutating func note(_ now: Double, _ text: String, hi: Bool = false) {
        log.append(LogEntry(now: now, text: text, hi: hi))
    }

    /// A fresh start (monitoring began, or a confirmed Break): Endurance may offer once more.
    public mutating func freshStart() { enduranceOffered = false }

    /// A call just ended: any invite waits a minute.
    public mutating func callEnded(now: Double) {
        inviteHeldUntil = now + Self.afterCall
        note(now, "Call ended \u{2192} any break invite waits a minute.")
    }

    /// The shared budget, and the hold after a call. The two-dismissals escalation skips the budget only.
    private func inviteAllowed(_ now: Double, escalation: Bool = false) -> Bool {
        guard now >= inviteHeldUntil else { return false }
        if escalation { return true }
        return lastInviteAt.map { now - $0 >= timing.inviteGap } ?? true
    }

    /// Called every tick with the detector's view.
    @discardableResult
    public mutating func tick(now: Double, detector: PostureDetector, held: Bool, dtSim: Double, endurance: Endurance? = nil,
                              sittingDue: Bool = false, sitMinutes: Int = 0) -> Int {
        if held { return level }
        guard detector.state == .ok || detector.state == .drift else {
            // Unsure, away, Frozen or someone else: the ladder's timers hold.
            shownAt += dtSim
            nudgedAt += dtSim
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
            if level == 0 { offerBreak(now, endurance, sittingDue, sitMinutes) }
            return level
        }
        if level == 0 {
            if now < cooldownUntil || now < snoozeUntil { return 0 }
            // Only a Posture past its Line now: the lead of an old drift may sit under it.
            let open = detector.triggered.filter { (quietUntil[$0] ?? 0) <= now }
            guard let p = open.first else {
                offerBreak(now, endurance, sittingDue, sitMinutes)
                return level
            }
            dismissals.removeAll { now - $0 >= Self.dismissalMemory }
            // With slouch invites set to Never, two dismissals bring a plain Nudge.
            let escalate = dismissals.count >= 2 && timing.inviteAfter != nil
            if escalate, !inviteAllowed(now, escalation: true) { return 0 }
            posture = p
            if escalate {
                reason = "You've dismissed two nudges since \(clock.label(dismissals[0])). Another reminder won't help, so here's a break instead."
                note(now, "\(p.name) again after two dismissed nudges \u{2192} offer a break instead.", hi: true)
                dismissals = []
                return show(3, now, .posture(p))
            }
            let value = detector.reading?.values[p] ?? 0
            let far = (detector.scores[p] ?? 0) >= 2
            reason = Self.reason(p, value: value, far: far, window: timing.nudgeAfter)
            let span = PromptTiming.span(far ? timing.farAfter : timing.nudgeAfter)
            note(now, "\(p.name) past your line \(span)\(far ? ", well past it" : "") (\(p.format(value))) \u{2192} level 1, corner nudge.", hi: true)
            nudgedAt = now
            return show(1, now)
        }
        if level == 1 || level == 2 {
            let since = now - nudgedAt
            if let after = timing.inviteAfter, since >= after, inviteAllowed(now) {
                if level == 2 {
                    reason = "You've stayed \(Self.phrase(posture)) through a nudge and a chime."
                    note(now, "Still there \(PromptTiming.span(after)) after the nudge and the chime \u{2192} level 3, suggest a break.", hi: true)
                } else {
                    reason = "You've stayed \(Self.phrase(posture)) through a nudge."
                    note(now, "Nudge ignored \(PromptTiming.span(after))\(sound && timing.chimeAfter != nil ? "" : ", no chime") \u{2192} suggest a break.", hi: true)
                }
                return show(3, now, .posture(posture ?? .headDrop))
            }
            // A Chime due at or after the invite never plays.
            if level == 1, sound, let chime = timing.chimeAfter, since >= chime, timing.inviteAfter.map({ chime < $0 }) ?? true {
                note(now, "Nudge ignored \(PromptTiming.span(chime)) \u{2192} level 2, one soft chime.", hi: true)
                return show(2, now)
            }
        }
        if level == 3 && now - shownAt >= 6 * Self.minute { level3Timeout(now) }
        return level
    }

    /// Level 0, nothing else shown: Endurance first, then the Sitting clock. Both need the cooldowns,
    /// the snooze and the shared budget to allow it.
    private mutating func offerBreak(_ now: Double, _ endurance: Endurance?, _ sittingDue: Bool, _ sitMinutes: Int) {
        guard now >= cooldownUntil, now >= snoozeUntil, inviteAllowed(now) else { return }
        if offerEnduranceBreak(now, endurance) { return }
        guard sittingDue else { return }
        posture = nil
        reason = "You've been sitting for about \(sitMinutes) minutes without a break."
        note(now, "Sitting \(sitMinutes) min, past your limit \u{2192} suggest standing up for 20 seconds.", hi: true)
        show(3, now, .longSit(minutes: sitMinutes))
    }

    @discardableResult
    private mutating func offerEnduranceBreak(_ now: Double, _ endurance: Endurance?) -> Bool {
        guard enduranceInvites, !enduranceOffered, let e = endurance, e.due, let typical = e.typical else { return false }
        enduranceOffered = true
        posture = nil
        let usual = Int((typical / 60).rounded()), been = Int((e.since / 60).rounded(.down))
        reason = "Your posture usually holds about \(usual) minutes after a break. It's been \(been)."
        note(now, "Endurance: usually \(usual) min, it's been \(been) \u{2192} suggest a break before the slouch.", hi: true)
        show(3, now, .endurance)
        return true
    }

    /// The Reason under "Why am I seeing this?" for a Nudge.
    static func reason(_ p: Posture, value: Double, far: Bool, window: Double = PromptTiming.balanced.nudgeAfter) -> String {
        let pct = Int((value * 100).rounded())
        let when = far ? ", well past your line" : " for about \(Int(window.rounded())) seconds"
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
    private mutating func show(_ lv: Int, _ now: Double, _ invite: InviteReason? = nil) -> Int {
        level = lv
        shownAt = now
        if lv == 3 {
            inviteReason = invite
            lastInviteAt = now
        }
        return lv
    }

    /// Holds the ladder's timers for `seconds` of real time that passed without a tick.
    public mutating func hold(_ seconds: Double) {
        shownAt += seconds
        nudgedAt += seconds
    }

    public mutating func respond(_ response: PolicyResponse, now: Double) {
        let lv = level
        switch response {
        case .dismissNudge:
            dismissals.append(now)
            if let p = posture {
                quietUntil[p] = now + timing.nudgeQuiet
                note(now, "You dismissed the \(p.name.lowercased()) nudge (level \(lv)). \(p.name) is quiet for \(PromptTiming.span(timing.nudgeQuiet)).", hi: true)
            } else {
                note(now, "You dismissed level \(lv).", hi: true)
            }
            level = 0
        case .startBreak:
            note(now, "Break accepted \u{2192} level 4, break in progress.", hi: true)
            level = 4
        case .later:
            snoozeUntil = now + timing.later
            // "Later (20 min)" means 20, so the snooze replaces the invite gap.
            lastInviteAt = nil
            note(now, "Remind me later \u{2192} nothing for \(PromptTiming.span(timing.later)).")
            level = 0
        case .dismissBreak:
            breakDismissals += 1
            let quiet = timing.breakQuiet * (breakDismissals >= 2 ? 3 : 1)
            cooldownUntil = now + quiet
            note(now, breakDismissals >= 2
                 ? "Break dismissed twice \u{2192} backing off for \(PromptTiming.span(quiet)). Prompts get rarer, not louder."
                 : "Break dismissed \u{2192} quiet for \(PromptTiming.span(quiet)).")
            level = 0
        case .breakDone:
            cooldownUntil = now + timing.quietAfterBreak
            dismissals = []
            note(now, "Break confirmed by you. Won't prompt again for \(PromptTiming.span(timing.quietAfterBreak)).", hi: true)
            level = 0
        case .breakSkipped:
            cooldownUntil = now + timing.quietAfterBreak
            note(now, "Break skipped. Quiet for \(PromptTiming.span(timing.quietAfterBreak)).")
            level = 0
        case .falseAlert:
            // The Session loosens the Line and writes the note with the numbers.
            if let p = posture { quietUntil[p] = now + timing.nudgeQuiet }
            level = 0
        }
    }
}
