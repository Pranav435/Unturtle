import Foundation

// The deep module: tracking, smoothing, calibration, monitoring, the break flow, meeting mode,
// pause, scene checks, counts and event summaries behind two calls, tick() and perform().
// The App pumps PoseFrames, background checks and time in and renders the effects out.

public struct SessionConfig: Sendable {
    /// Sim seconds per real second while monitoring or in a break.
    public var speed: Double = 1
    /// Sim seconds per real second while calibrating.
    public var calSpeed: Double = 1
    /// Sim seconds per real second in the Break room. Demo mode runs it in real time so people can
    /// watch it; the Autopilot keeps it at `speed`.
    public var breakSpeed: Double = 1
    /// Demo-mode clock labels (10:40 + sim) instead of the wall clock.
    public var demo = false
    public var sound = true
    public var gates: Gates = .vision
    public var clock = SimClock(demo: false)
    /// A Baseline saved from an earlier launch. Consent then skips Calibration.
    public var savedBaseline: Baseline?
    /// Loosening saved with it.
    public var savedLoosening: [Posture] = []
    /// Endurance holds saved from earlier days.
    public var savedHolds: [Double] = []
    /// Hold prompts while Someone near (Settings toggle, DECISIONS 16).
    public var holdWhenSomeoneNear = true
    /// Camera moved and launch checks (off in Demo mode: the clip is a fixed camera).
    public var sceneChecks = true
    /// The Sitting clock's limit, in minutes (Settings, 20-90).
    public var sitLimit = 50
    /// Today's record from `HistoryStore`. Restored only if its `day` is today's `dayKey`.
    public var today: DayRecord?
    /// Settings → Prompts: how often (Phase 5). Demo mode keeps Balanced.
    public var timing = PromptTiming.balanced
    /// "Invite me before my usual slouch".
    public var enduranceInvites = true
    /// Settings → Breaks: length, hold length, seated only, moves turned off.
    public var breakPrefs = BreakPrefs()

    public init() {}
}

public enum SessionMode: String, Sendable, Equatable {
    case consent, calibrating, monitoring, paused
    case breaking = "break"
    case off
}

/// One button or menu item, 1:1.
public enum SessionAction: Sendable, Equatable {
    /// "Turn on camera": calibrate, or go straight to monitoring with a saved Baseline.
    case consent
    /// "Not now": mode off.
    case declineConsent
    /// Both Calibration steps; Lines and Loosening start over.
    case recalibrate
    /// Calibration "Try again" (after it gave up): the same kind of Calibration from the start.
    case retryCalibration
    /// "Keep my old baseline": leave a Calibration that replaces one, back to monitoring with the old.
    case cancelCalibration
    /// The slouch moved nothing clearly: "Try again" runs the slouch step once more.
    case slouchAgain
    /// The slouch moved nothing clearly: "Use standard lines" finishes with the default Lines.
    case useStandardLines
    /// Nudge "Dismiss".
    case dismissNudge
    /// Nudge "Not slouching": Loosens the named Posture.
    case falseAlert
    /// Break suggestion "Remind me in 20 min".
    case later
    /// Break invite "Dismiss".
    case dismissBreak
    /// Break invite "Start": opens the Break room.
    case startBreak
    /// "Take a break now" (menu or dashboard): while monitoring with no break running. The reason is
    /// the lead Posture if drifting, otherwise manual.
    case takeBreakNow
    /// Break room "Skip move".
    case skipMove
    /// Break room "Continue" after the first move.
    case keepGoing
    /// Break room "That's enough": straight to the summary.
    case enough
    /// Break room Esc / "End break": to the summary.
    case leaveBreak
    /// The summary's Done (true: counts the break) or closing it (false). Valid any time in a break.
    /// A fresh detector with the same Baseline follows.
    case endBreak(took: Bool)
    /// The App's CallMonitor: a call started or ended.
    case setOnCall(Bool)
    /// Settings: the Sitting clock's limit, 20-90 min.
    case setSitLimit(minutes: Int)
    /// The first tick of a new local day: reset sitting, the day log and counts.
    case newDay
    /// "Delete my history": today's counts, events and Day strip start over; the sit in progress goes on.
    case clearToday
    case toggleMeeting
    /// Pause, or Resume to the mode before the pause.
    case togglePause
    /// After sleep, lock or a session switch: a fresh detector, same Baseline and Loosening.
    case resetDetector
    /// Camera prompt "Re-baseline": 10 s comfortable only; Lines and Loosening carry over.
    case rebaseline
    /// Camera prompt "It's fine": keep the Baseline and take a new background reference.
    case keepBaseline
    /// Settings: undo the latest Loosening, or all of it.
    case undoLoosening
    case resetLoosening
    case setHoldWhenSomeoneNear(Bool)
    /// Settings → Prompts: How often, or one Customize menu.
    case setTiming(PromptTiming)
    case setEnduranceInvites(Bool)
    /// Settings → Breaks.
    case setBreakPrefs(BreakPrefs)
}

/// What the App must do. Emitted in order.
public enum SessionEffect: Sendable, Equatable {
    /// Level 1 or 2 was just shown, naming `posture`. Level 2 comes together with `.chime`.
    case showPrompt(level: Int, posture: Posture?)
    /// Level 3: the Break invite, and why it came.
    case showInvite(InviteReason)
    /// Every prompt panel goes away.
    case hidePrompts
    /// Play the Chime once.
    case chime
    case toast(String)
    /// Append to history (the App's HistoryStore decides whether to write).
    case event(EventSummary)
    /// Save these (real mode only; the App ignores it in Demo mode).
    case persist(baseline: Baseline, loosening: [Posture])
    case persistHolds([Double])
    /// The guided Break moved on (a move began, matched, was lost, held, skipped, the summary...).
    case breakEvent(BreakEvent)
    /// Save today's record (every 60 sim s while live, on any break end, on a new day). Real mode only.
    case persistDay(DayRecord)
    /// The Nudge cleared because the user sat back up: show "Back to your baseline", then hide.
    case backToBaseline
    /// A Calibration step began; speak its instruction.
    case calibrationStep(BaselineCalibrator.Step)
    /// What's stopping Calibration's count (repeated while it lasts); nil once it counts again.
    case calibrationIssue(FramingIssue?)
    /// Halfway, or 3-2-1, in counted time.
    case calibrationCue(BaselineCalibrator.Cue)
    /// Take a new background reference now (ADR 0006).
    case backgroundReference
    /// Show (non-nil) or hide (nil) the Camera moved prompt.
    case scenePrompt(SceneCheck.Prompt?)
    case someoneNear(Bool)
    case someoneElse(Bool)
}

public struct Session: Sendable {
    public let config: SessionConfig
    public private(set) var mode: SessionMode = .consent
    /// Sim clock seconds.
    public private(set) var sim: Double = 0
    /// Meeting mode.
    public private(set) var held = false
    public private(set) var holdWhenSomeoneNear: Bool
    public private(set) var calibrator = BaselineCalibrator()
    public private(set) var detector: PostureDetector?
    public private(set) var policy: InterventionPolicy
    /// The running guided Break (from `.startBreak`/`.takeBreakNow` until `.endBreak`).
    public private(set) var guided: GuidedBreak?
    /// Why the invite on screen (or the running Break) came.
    public private(set) var inviteReason: InviteReason?
    public private(set) var sitting: SittingClock
    public private(set) var day: DayLog
    /// A call is using the microphone (App's CallMonitor); prompts are held.
    public private(set) var onCall = false
    /// The level the panels currently show.
    public private(set) var shownLevel = 0
    public private(set) var stats = TodayStats()
    public private(set) var endurance: Endurance
    public private(set) var scene = SceneCheck()
    public private(set) var tracker = SubjectTracker()
    /// The tracked user's smoothed joints and face from the latest frame (for the overlay).
    public private(set) var subject: Landmarks?
    public private(set) var face: FaceBox?
    public private(set) var geometry: Geometry?
    public private(set) var someoneNear = false
    public private(set) var someoneElse = false
    public private(set) var breakPrefs: BreakPrefs
    /// Sim seconds each Posture drifted today (the Routine planner's slouch mix).
    public private(set) var driftToday: [Posture: Double] = [:]
    /// The moves reached in each of today's breaks, oldest first (the planner's variety).
    public private(set) var breakMoves: [[MoveID]] = []

    private var reader: GeometryReader
    private var smoother = PoseSmoother()
    private var lastFrameT: Double?
    /// Real seconds since the last analysed frame.
    private var sinceFrame = Double.infinity
    private var modeBeforePause: SessionMode = .monitoring
    /// Sim seconds left to catch a Good moment after a confirmed Break.
    private var learnAfterBreak = 0.0
    private var hasReference = false
    /// The shoulders rose above seated height and haven't been seen back down (Presence, guided Break).
    private var standing = false
    /// Today's events, kept for `.persistDay` (in memory whatever the history setting).
    private var dayEvents: [EventSummary] = []
    private var sinceDaySave = 0.0
    /// The last sim time the user had been off the seat for 2 minutes in a row.
    private var upAt: Double?

    public init(config: SessionConfig) {
        self.config = config
        self.holdWhenSomeoneNear = config.holdWhenSomeoneNear
        self.policy = InterventionPolicy(sound: config.sound, clock: config.clock, timing: config.timing)
        self.policy.enduranceInvites = config.enduranceInvites
        self.breakPrefs = config.breakPrefs
        self.endurance = Endurance(holds: config.savedHolds)
        self.reader = GeometryReader(gates: config.gates)
        let limit = Double(min(90, max(20, config.sitLimit))) * 60
        if let t = config.today, t.day == config.clock.dayKey(0) {
            sitting = SittingClock(limit: limit, today: t.sittingToday, longest: t.longestSit)
            day = DayLog(segments: t.segments)
            stats = t.stats
            dayEvents = t.events
            driftToday = t.driftToday ?? [:]
            breakMoves = t.breakMoves ?? []
        } else {
            sitting = SittingClock(limit: limit)
            day = DayLog()
        }
    }

    /// The Chime setting, changeable at runtime.
    public var sound: Bool {
        get { policy.sound }
        set { policy.sound = newValue }
    }

    /// Prompts are held: Meeting mode, a call, Someone near (if allowed) or the Camera moved prompt.
    public var promptsHeld: Bool { held || onCall || (someoneNear && holdWhenSomeoneNear) || scene.prompt != nil }

    /// Today's record, as `.persistDay` carries it.
    public func dayRecord() -> DayRecord {
        DayRecord(day: config.clock.dayKey(sim), events: dayEvents, segments: day.segments, stats: stats,
                  sittingToday: sitting.today, longestSit: sitting.longest, driftToday: driftToday, breakMoves: breakMoves)
    }

    /// One 30 Hz tick with the frames analysed since the last one. `dtReal` is capped at 0.1 s.
    /// Sim time advances only while calibrating, monitoring or in a break.
    public mutating func tick(frames: [PoseFrame] = [], background: [BackgroundCheck] = [], dtReal: Double) -> [SessionEffect] {
        guard mode == .calibrating || mode == .monitoring || mode == .breaking else { return [] }
        let dtReal = min(0.1, dtReal)
        let dtSim = dtReal * (mode == .calibrating ? config.calSpeed : mode == .breaking ? config.breakSpeed : config.speed)
        sim += dtSim
        if frames.isEmpty { sinceFrame += dtReal }
        for f in frames { see(f) }
        // Nothing analysed for a second: the latest geometry is stale.
        let g = sinceFrame <= 1 ? geometry : nil
        var fx = people(dtSim)
        switch mode {
        case .calibrating:
            fx += calibrationEffects(calibrator.add(g, dtSim: dtSim))
        case .monitoring:
            guard detector != nil else { return fx }
            detector!.update(g, someoneElse: someoneElse, dtSim: dtSim)
            // `.drift`, not `drifting`: that stays latched while the user is away, unsure or replaced.
            if detector!.state == .drift {
                let drifted = detector!.triggered.isEmpty ? (detector!.lead.map { [$0] } ?? []) : detector!.triggered
                for p in drifted { driftToday[p, default: 0] += dtSim }
            }
            fx += trackDay(g, dtSim)
            fx += checkScene(g, background, dtSim)
            let seen = detector!.state == .ok || detector!.state == .drift
            if endurance.advance(dtSim: dtSim, measuring: seen, drifting: detector!.drifting) {
                fx.append(.persistHolds(endurance.holds))
            }
            if learnAfterBreak > 0 {
                learnAfterBreak -= dtSim
                if detector!.state == .ok, detector!.learnGoodMoment() {
                    learnAfterBreak = 0
                    policy.note(sim, "Back after the break and sitting easy \u{2192} baseline learned a little from it.")
                    fx += persistEffect()
                }
            }
            let corrected = policy.selfCorrections
            let level = policy.tick(now: sim, detector: detector!, held: promptsHeld, dtSim: dtSim, endurance: endurance,
                                    sittingDue: sitting.due, sitMinutes: Int((sitting.current / 60).rounded(.down)))
            if policy.selfCorrections > corrected {
                stats.corrected += 1
                fx.append(event(shownLevel, .corrected))
                fx.append(.backToBaseline)
                shownLevel = 0
                if detector!.learnGoodMoment() { fx += persistEffect() }
                return fx
            }
            fx += render(level)
        case .breaking:
            guard detector != nil, guided != nil else { return fx }
            detector!.update(g, someoneElse: someoneElse, dtSim: dtSim)
            fx += trackDay(g, dtSim)
            let lm = sinceFrame <= 1 ? subject : nil
            let events = guided!.tick(g: g, lm: lm, base: detector!.base, stood: standing,
                                      away: detector!.state == .away, dtSim: dtSim)
            fx += breakEffects(events)
        default: break
        }
        return fx
    }

    /// Presence for the Sitting clock and the Day log, from the detector (live modes only).
    private mutating func trackDay(_ g: Geometry?, _ dtSim: Double) -> [SessionEffect] {
        guard let d = detector else { return [] }
        // Shoulders seen above seated height: standing. Cleared only when they're seen back down,
        // so a dropout while standing (the head leaves the frame) stays off the seat.
        if let y = g?.shY { standing = y < d.base.refs.shY - 0.08 }
        let presence: Presence
        switch d.state {
        case .someoneElse: presence = .unknown
        case .away: presence = .offSeat
        case .ok, .drift, .unsure: presence = standing ? .offSeat : .seated
        }
        // A Break in progress isn't sitting; the Day log shows it as break time.
        sitting.advance(dtSim: dtSim, presence: mode == .breaking ? .unknown : presence)
        if sitting.offSeatFor >= SittingClock.resetAfter { upAt = sim }
        let kind: DaySegment.Kind?
        if mode == .breaking {
            kind = .breakTime
        } else {
            switch presence {
            case .unknown: kind = nil
            case .offSeat: kind = .away
            case .seated: kind = onCall ? .call : .sitting
            }
        }
        if let kind { day.record(kind, from: config.clock.secondsOfDay(sim - dtSim), to: config.clock.secondsOfDay(sim)) }
        sinceDaySave += dtSim
        if sinceDaySave >= 60 {
            sinceDaySave = 0
            return [.persistDay(dayRecord())]
        }
        return []
    }

    /// Effects and Policy log notes for the guided Break's events.
    private mutating func breakEffects(_ events: [BreakEvent]) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        for e in events {
            fx.append(.breakEvent(e))
            func name(_ i: Int) -> String {
                guard let m = guided?.routine.moves, m.indices.contains(i) else { return "move \(i + 1)" }
                return m[i].name.lowercased()
            }
            switch e {
            case .matched(let i): policy.note(sim, "Matched \(name(i)) \u{2192} counting the hold.")
            case .movedOn(let i): policy.note(sim, "\(Int(GuidedBreak.noMatchTimeout)) seconds with no match on \(name(i)) \u{2192} moving on. The camera never traps you.", hi: true)
            case .summary:
                if let g = guided {
                    policy.note(sim, "Break over: \(g.matchedCount) of \(g.routine.moves.count) moves matched, \(Int(g.onFeet.rounded())) s on your feet. Asking you to confirm, not assuming.", hi: true)
                }
            default: break
            }
        }
        return fx
    }

    /// One analysed frame: pick the user, smooth, measure.
    private mutating func see(_ f: PoseFrame) {
        let dt = lastFrameT.map { max(0, f.t - $0) } ?? 0
        lastFrameT = f.t
        sinceFrame = 0
        guard let s = tracker.pick(f) else {
            subject = nil; face = nil; geometry = nil
            return
        }
        if s.isNew { smoother.reset(); reader.reset() }
        let (lm, fb) = smoother(s.landmarks, face: s.face, at: f.t)
        subject = lm
        face = fb
        geometry = reader.read(lm, face: fb, aspect: f.aspect, dt: dt)
    }

    /// Someone near and Someone else (DECISIONS 16).
    private mutating func people(_ dtSim: Double) -> [SessionEffect] {
        tracker.advance(dtSim: dtSim)
        var fx: [SessionEffect] = []
        if tracker.someoneNear != someoneNear {
            someoneNear = tracker.someoneNear
            fx.append(.someoneNear(someoneNear))
            if mode == .monitoring && holdWhenSomeoneNear {
                if someoneNear {
                    policy.note(sim, "Someone's beside you \u{2192} prompts held while they're here.", hi: true)
                    fx += clearPrompts()
                } else {
                    policy.note(sim, "They've gone \u{2192} prompts back.")
                }
            }
        }
        if tracker.someoneElse != someoneElse {
            someoneElse = tracker.someoneElse
            fx.append(.someoneElse(someoneElse))
            policy.note(sim, someoneElse ? "Someone else is in your seat \u{2192} measuring paused." : "You're back \u{2192} measuring again.", hi: someoneElse)
        }
        return fx
    }

    /// Camera moved and the launch check (DECISIONS 24, ADR 0006).
    private mutating func checkScene(_ g: Geometry?, _ checks: [BackgroundCheck], _ dtSim: Double) -> [SessionEffect] {
        guard config.sceneChecks, !held, let d = detector else { return [] }
        var fx: [SessionEffect] = []
        switch scene.launch(g, base: d.base, dtSim: dtSim) {
        case .matches?:
            hasReference = true
            fx.append(.backgroundReference)
        case .different?:
            policy.note(sim, "You or the camera have looked different from last time for \(Int(SceneCheck.launchPatience)) seconds \u{2192} offer a re-baseline.", hi: true)
            fx += clearPrompts() + [.scenePrompt(.looksDifferent)]
        case nil: break
        }
        if hasReference, checks.contains(where: { scene.background($0) }) {
            policy.note(sim, "The background moved on three checks in a row \u{2192} camera moved, offer a re-baseline.", hi: true)
            fx += clearPrompts() + [.scenePrompt(.moved)]
        }
        return fx
    }

    /// After the camera stopped (Pause, sleep, lock) the pipeline dropped its background reference
    /// (ADR 0006). Check the first steady seconds against the Baseline again, which then takes a
    /// new reference, and so also notices a lid moved while the camera was off.
    private mutating func rearmScene() {
        guard config.sceneChecks, detector != nil, scene.prompt == nil else { return }
        scene = SceneCheck(launchCheck: true)
        hasReference = false
    }

    /// Hides a shown Nudge or Break suggestion and drops the ladder to 0.
    private mutating func clearPrompts() -> [SessionEffect] {
        guard (1...3).contains(shownLevel) else { return [] }
        policy.level = 0
        shownLevel = 0
        return [.hidePrompts]
    }

    /// Effects for the calibrator's events; Done builds the Baseline.
    private mutating func calibrationEffects(_ events: [BaselineCalibrator.Event]) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        for e in events {
            switch e {
            case .step(.done): fx += finishCalibration()
            case .step(.failed):
                policy.note(sim, "Couldn't see you clearly for a minute (\(calibrator.failure?.rawValue ?? "not seen")) \u{2192} calibration stopped. Try again when you're ready.", hi: true)
                fx.append(.calibrationStep(.failed))
            case .step(let s): fx.append(.calibrationStep(s))
            case .issue(let i): fx.append(.calibrationIssue(i))
            case .cue(let c): fx.append(.calibrationCue(c))
            }
        }
        return fx
    }

    private mutating func beginCalibration(_ kind: BaselineCalibrator.Kind) -> [SessionEffect] {
        mode = .calibrating
        calibrator = BaselineCalibrator(kind: kind)
        // While calibrating, the biggest person is the user; the Seat spot comes from the result.
        tracker = SubjectTracker()
        scene.clear()
        hasReference = false
        learnAfterBreak = 0
        policy.level = 0
        shownLevel = 0
        guided = nil
        inviteReason = nil
        standing = false
        return [.hidePrompts, .scenePrompt(nil), .calibrationStep(.framing)]
    }

    private mutating func finishCalibration() -> [SessionEffect] {
        let kind = calibrator.kind
        guard let b = calibrator.baseline(previous: detector?.base) else {
            // Counted time always brings enough samples; this is a guard, not a path.
            return calibrationEffects(calibrator.failForTooFewSamples())
        }
        var fx: [SessionEffect] = [.calibrationStep(.done)]
        let loosening = kind == .rebaseline ? detector?.loosening ?? [] : []
        detector = makeDetector(b, loosening)
        tracker.seat = SubjectTracker.Seat(b)
        tracker.restart()
        scene = SceneCheck()
        mode = .monitoring
        endurance.fresh()
        policy.freshStart()
        if kind == .rebaseline {
            policy.note(sim, "Re-baselined from \(b.n) steady samples. Your lines are kept.", hi: true)
        } else {
            policy.note(sim, "Baseline set from \(b.n) steady samples. Yours, not \"ideal\".", hi: true)
            let lines = Posture.allCases.map { "\($0.name.lowercased()) \($0.format(b.line($0)))" }.joined(separator: ", ")
            policy.note(sim, "Lines from your slouch: \(lines).")
        }
        fx.append(.persist(baseline: b, loosening: loosening))
        if config.sceneChecks {
            hasReference = true
            fx.append(.backgroundReference)
        }
        return fx
    }

    private mutating func event(_ level: Int, _ action: EventSummary.Action, matched: Int? = nil, total: Int? = nil) -> SessionEffect {
        let e = EventSummary(bucket: config.clock.bucket(sim), level: level, action: action, matched: matched, total: total)
        dayEvents.append(e)
        return .event(e)
    }

    private mutating func render(_ level: Int) -> [SessionEffect] {
        if level == shownLevel { return [] }
        shownLevel = level
        let p = policy.posture
        switch level {
        case 0: return [.hidePrompts]
        case 1:
            stats.prompts += 1
            return [.hidePrompts, .showPrompt(level: 1, posture: p), event(1, .shown)]
        case 2:
            stats.prompts += 1
            return [.showPrompt(level: 2, posture: p), .chime, event(2, .shown)]
        case 3:
            stats.prompts += 1
            let why = policy.inviteReason ?? .manual
            inviteReason = why
            if case .longSit = why { return [.hidePrompts, .showInvite(why), event(3, .longSitInvite)] }
            return [.hidePrompts, .showInvite(why), event(3, .shown)]
        default: return []
        }
    }

    /// A detector whose Trigger windows follow the Nudge delay.
    private func makeDetector(_ b: Baseline, _ loosening: [Posture]) -> PostureDetector {
        var d = PostureDetector(baseline: b, loosening: loosening)
        d.window = policy.timing.nudgeAfter
        d.farWindow = policy.timing.farAfter
        return d
    }

    private func persistEffect() -> [SessionEffect] {
        guard let d = detector else { return [] }
        return [.persist(baseline: d.base, loosening: d.loosening)]
    }

    public mutating func perform(_ action: SessionAction) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        switch action {
        case .consent:
            guard mode == .consent || mode == .off else { return [] }
            if let b = config.savedBaseline {
                detector = makeDetector(b, config.savedLoosening)
                tracker.seat = SubjectTracker.Seat(b)
                scene = SceneCheck(launchCheck: config.sceneChecks)
                mode = .monitoring
                endurance.fresh()
                policy.freshStart()
                policy.note(sim, "Baseline loaded from this Mac. Recalibrate any time.")
            } else {
                fx += beginCalibration(.full)
            }
        case .declineConsent:
            mode = .off
        case .recalibrate:
            guard mode == .calibrating || mode == .monitoring || mode == .breaking || mode == .paused else { return [] }
            fx += beginCalibration(.full)
        case .retryCalibration:
            guard mode == .calibrating else { return [] }
            fx += beginCalibration(calibrator.kind)
        case .cancelCalibration:
            guard mode == .calibrating, let d = detector else { return [] }
            detector = makeDetector(d.base, d.loosening)
            tracker = SubjectTracker(seat: SubjectTracker.Seat(d.base))
            mode = .monitoring
            policy.freshStart()
            policy.note(sim, "Kept your old baseline.")
            // The view may differ from the Baseline's: the launch check offers a re-baseline if so.
            scene = SceneCheck()
            rearmScene()
        case .slouchAgain:
            guard mode == .calibrating else { return [] }
            fx += calibrationEffects(calibrator.slouchAgain())
        case .useStandardLines:
            guard mode == .calibrating else { return [] }
            fx += calibrationEffects(calibrator.useStandardLines())
        case .rebaseline:
            guard mode == .monitoring || (mode == .paused && scene.prompt != nil) else { return [] }
            fx += beginCalibration(detector == nil ? .full : .rebaseline)
        case .keepBaseline:
            guard mode == .monitoring || mode == .paused, scene.prompt != nil else { return [] }
            scene.clear()
            policy.note(sim, "You kept your baseline. New background reference taken.")
            fx.append(.scenePrompt(nil))
            if config.sceneChecks {
                hasReference = true
                fx.append(.backgroundReference)
            }
        case .dismissNudge:
            guard promptShown(1, 2) else { return [] }
            policy.respond(.dismissNudge, now: sim)
            stats.dismissed += 1
            fx.append(event(shownLevel, .dismissed))
            fx += render(0)
        case .falseAlert:
            guard promptShown(1, 2), detector != nil else { return [] }
            let p = policy.posture ?? detector!.lead ?? .headDrop
            let (from, to) = detector!.loosen(p)
            policy.respond(.falseAlert, now: sim)
            policy.note(sim, from == to
                ? "Marked as wrong \u{2192} \(p.name.lowercased()) line is already at its loosest (\(p.format(to)))."
                : "Marked as wrong \u{2192} \(p.name.lowercased()) line loosened from \(p.format(from)) to \(p.format(to)), on this Mac only.", hi: true)
            stats.wrong += 1
            fx.append(event(shownLevel, .markedWrong))
            fx += render(0)
            fx += persistEffect()
        case .later:
            guard promptShown(3) else { return [] }
            policy.respond(.later, now: sim)
            stats.snoozed += 1
            fx.append(event(3, .snoozed))
            fx += render(0)
        case .dismissBreak:
            guard promptShown(3) else { return [] }
            policy.respond(.dismissBreak, now: sim)
            stats.dismissed += 1
            fx.append(event(3, .dismissed))
            fx += render(0)
        case .startBreak:
            guard promptShown(3), detector != nil else { return [] }
            policy.respond(.startBreak, now: sim)
            fx.append(event(3, .accepted))
            fx.append(.hidePrompts)
            fx += beginBreak(inviteReason ?? .manual)
        case .takeBreakNow:
            guard mode == .monitoring, guided == nil, let d = detector else { return [] }
            fx += clearPrompts()
            let why: InviteReason = d.drifting ? (d.lead.map { .posture($0) } ?? .manual) : .manual
            policy.respond(.startBreak, now: sim)
            fx.append(event(4, .accepted))
            fx.append(.hidePrompts)
            fx += beginBreak(why)
        case .skipMove:
            guard mode == .breaking, guided != nil else { return [] }
            fx += breakEffects(guided!.skipMove())
        case .keepGoing:
            guard mode == .breaking, guided != nil else { return [] }
            fx += breakEffects(guided!.keepGoing())
        case .enough:
            guard mode == .breaking, guided != nil else { return [] }
            fx += breakEffects(guided!.enough())
        case .leaveBreak:
            guard mode == .breaking, guided != nil else { return [] }
            fx += breakEffects(guided!.leave())
        case .endBreak(let took):
            guard mode == .breaking, let d = detector else { return [] }
            fx.append(.hidePrompts)
            policy.respond(took ? .breakDone : .breakSkipped, now: sim)
            let matched = guided?.matchedCount, total = guided?.routine.moves.count
            if let g = guided {
                let reached = zip(g.routine.moves, g.outcomes).filter { $0.1 != .notReached }.map(\.0.id)
                if !reached.isEmpty { breakMoves.append(reached) }
            }
            if took {
                stats.breaks += 1
                fx.append(event(4, .confirmedByYou, matched: matched, total: total))
                fx.append(.toast("Nice. Back to it."))
                endurance.fresh()
                policy.freshStart()
                sitting.breakTaken()
                learnAfterBreak = 60
            } else {
                fx.append(event(4, .skipped, matched: matched, total: total))
            }
            detector = makeDetector(d.base, d.loosening)
            standing = false
            mode = .monitoring
            guided = nil
            inviteReason = nil
            shownLevel = 0
            fx.append(.persistDay(dayRecord()))
        case .setOnCall(let on):
            guard on != onCall else { return [] }
            onCall = on
            if on {
                policy.note(sim, "On a call \u{2192} prompts held, measuring carries on.", hi: true)
                fx += clearPrompts()
            } else {
                policy.callEnded(now: sim)
            }
        case .setSitLimit(let minutes):
            sitting.limit = Double(min(90, max(20, minutes))) * 60
        case .newDay:
            sitting.newDay()
            day = DayLog()
            stats = TodayStats()
            dayEvents = []
            driftToday = [:]
            breakMoves = []
            sinceDaySave = 0
            policy.note(sim, "New day \u{2192} sitting, the day strip and counts start over.")
            fx.append(.persistDay(dayRecord()))
        case .clearToday:
            sitting.newDay()
            day = DayLog()
            stats = TodayStats()
            dayEvents = []
            driftToday = [:]
            breakMoves = []
            sinceDaySave = 0
            policy.note(sim, "History deleted \u{2192} today's counts and day strip start over.")
        case .toggleMeeting:
            held.toggle()
            if held {
                fx.append(.hidePrompts)
                policy.level = 0
                shownLevel = 0
                policy.note(sim, "Meeting mode on \u{2192} every prompt held.", hi: true)
            } else {
                policy.note(sim, "Meeting mode off.")
            }
        case .togglePause:
            if mode == .paused {
                mode = modeBeforePause
                rearmScene()
            } else if mode == .calibrating || mode == .monitoring || mode == .breaking {
                // A pause ends a Break (counted as skipped) and hides any prompt: its buttons
                // can't act while paused, and a Work hours pause may last all night.
                if mode == .breaking { fx += perform(.endBreak(took: false)) }
                fx += clearPrompts()
                modeBeforePause = mode
                mode = .paused
            }
        case .resetDetector:
            if let d = detector {
                detector = makeDetector(d.base, d.loosening)
                // A fresh detector isn't drifting; a Nudge left up would "clear" as if the user sat up.
                fx += clearPrompts()
                rearmScene()
            }
        case .undoLoosening:
            guard detector != nil, let p = detector!.undoLoosening() else { return [] }
            policy.note(sim, "Undid the last loosening: \(p.name.lowercased()) line back to \(p.format(detector!.line(p))).")
            fx += persistEffect()
        case .resetLoosening:
            guard detector != nil, !detector!.loosening.isEmpty else { return [] }
            detector!.resetLoosening()
            policy.note(sim, "Every line back to what calibration set.")
            fx += persistEffect()
        case .setHoldWhenSomeoneNear(let on):
            holdWhenSomeoneNear = on
            // As when someone arrives with the setting on: a prompt that's up goes, rather than freezing.
            if on, someoneNear, mode == .monitoring { fx += clearPrompts() }
        case .setTiming(let t):
            guard t != policy.timing else { return [] }
            policy.timing = t
            detector?.window = t.nudgeAfter
            detector?.farWindow = t.farAfter
            policy.note(sim, "How often \u{2192} \(t.preset?.rawValue ?? "custom"): nudge after \(PromptTiming.span(t.nudgeAfter)), break invites at most every \(PromptTiming.span(t.inviteGap)).")
        case .setEnduranceInvites(let on):
            policy.enduranceInvites = on
        case .setBreakPrefs(let p):
            breakPrefs = p
        }
        return fx
    }

    /// Up within this long before a Break: one move fewer, all seated (DECISION 77).
    public static let recentlyUpFor = 10 * 60.0

    /// Opens a guided Break for `reason`.
    private mutating func beginBreak(_ reason: InviteReason) -> [SessionEffect] {
        inviteReason = reason
        shownLevel = 4
        mode = .breaking
        detector!.stood = false
        standing = false
        let plan = RoutinePlanner.plan(RoutineContext(
            reason: reason, prefs: breakPrefs, driftToday: driftToday, sit: sitting.current, sitLimit: sitting.limit,
            recentlyUp: upAt.map { sim - $0 <= Self.recentlyUpFor } ?? false, earlier: breakMoves))
        policy.note(sim, plan.why)
        guided = GuidedBreak(routine: plan.routine)
        // The first tick emits `.watch(0)`, once the Break room is on screen.
        return []
    }

    /// Real time that passed without a live tick (paused, consent, off, screen lock, sleep).
    /// Real mode only: the clock keeps up with the wall clock so labels and buckets stay true,
    /// cooldowns and snoozes run out in real time, and the ladder's own timers are held.
    /// Demo mode ignores it (its clock is the sim clock).
    /// `away`: the Mac was locked, asleep or switched to another user, so the user most likely
    /// left the seat; that counts toward ending the current sit. A pause doesn't (you may still sit).
    public mutating func idle(seconds: Double, away: Bool = false) {
        // No frame was analysed meanwhile, so geometry from before a pause or sleep is stale.
        sinceFrame += max(0, seconds)
        guard !config.clock.demo, seconds > 0 else { return }
        // A pause is off time on the Day strip (a tick doesn't run while paused); a lock or sleep is away.
        if mode == .paused || away {
            day.record(away ? .away : .off, from: config.clock.secondsOfDay(sim), to: config.clock.secondsOfDay(sim + seconds))
        }
        if away { sitting.advance(dtSim: seconds, presence: .offSeat) }
        sim += seconds
        if away, sitting.offSeatFor >= SittingClock.resetAfter { upAt = sim }
        policy.hold(seconds)
    }

    /// A prompt button only acts while monitoring and while its own prompt is up,
    /// so a stale click (paused, mid-fade, double-click) changes nothing.
    private func promptShown(_ levels: Int...) -> Bool {
        mode == .monitoring && levels.contains(shownLevel)
    }

    /// The label for a sim time (log lines, "Why" text).
    public func label(_ sim: Double) -> String { config.clock.label(sim) }
}
