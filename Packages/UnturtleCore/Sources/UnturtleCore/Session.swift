import Foundation

// The deep module: tracking, smoothing, calibration, monitoring, the break flow, meeting mode,
// pause, scene checks, counts and event summaries behind two calls, tick() and perform().
// The App pumps PoseFrames, background checks and time in and renders the effects out.

public struct SessionConfig: Sendable {
    /// Sim seconds per real second while monitoring or in a break.
    public var speed: Double = 1
    /// Sim seconds per real second while calibrating.
    public var calSpeed: Double = 1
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
    /// Nudge "Dismiss".
    case dismissNudge
    /// Nudge "Not slouching": Loosens the named Posture.
    case falseAlert
    /// Break suggestion "Remind me in 20 min".
    case later
    /// Break suggestion "Dismiss".
    case dismissBreak
    /// Break suggestion "Start break".
    case startBreak
    /// "I took a break" (true) or "Skip" (false). A fresh detector with the same Baseline follows.
    case endBreak(took: Bool)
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
}

/// What the App must do. Emitted in order.
public enum SessionEffect: Sendable, Equatable {
    /// Level 1, 2 or 3 was just shown, naming `posture` (nil for an Endurance Break suggestion).
    /// Level 2 comes together with `.chime`.
    case showPrompt(level: Int, posture: Posture?)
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
    /// A Movement signal ticked during a Break.
    case signal(BreakTracker.Signal)
    /// The Nudge cleared because the user sat back up: show "Back to your baseline", then hide.
    case backToBaseline
    /// A Calibration step began; speak its instruction.
    case calibrationStep(BaselineCalibrator.Step)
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
    public private(set) var breakTracker: BreakTracker?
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

    private var reader: GeometryReader
    private var smoother = PoseSmoother()
    private var lastFrameT: Double?
    /// Real seconds since the last analysed frame.
    private var sinceFrame = Double.infinity
    private var modeBeforePause: SessionMode = .monitoring
    /// Sim seconds left to catch a Good moment after a confirmed Break.
    private var learnAfterBreak = 0.0
    private var hasReference = false

    public init(config: SessionConfig) {
        self.config = config
        self.holdWhenSomeoneNear = config.holdWhenSomeoneNear
        self.policy = InterventionPolicy(sound: config.sound, clock: config.clock)
        self.endurance = Endurance(holds: config.savedHolds)
        self.reader = GeometryReader(gates: config.gates)
    }

    /// The Chime setting, changeable at runtime.
    public var sound: Bool {
        get { policy.sound }
        set { policy.sound = newValue }
    }

    /// Prompts are held: Meeting mode, Someone near (if allowed) or the Camera moved prompt.
    public var promptsHeld: Bool { held || (someoneNear && holdWhenSomeoneNear) || scene.prompt != nil }

    /// One 30 Hz tick with the frames analysed since the last one. `dtReal` is capped at 0.1 s.
    /// Sim time advances only while calibrating, monitoring or in a break.
    public mutating func tick(frames: [PoseFrame] = [], background: [BackgroundCheck] = [], dtReal: Double) -> [SessionEffect] {
        guard mode == .calibrating || mode == .monitoring || mode == .breaking else { return [] }
        let dtReal = min(0.1, dtReal)
        let dtSim = dtReal * (mode == .calibrating ? config.calSpeed : config.speed)
        sim += dtSim
        if frames.isEmpty { sinceFrame += dtReal }
        for f in frames { see(f) }
        // Nothing analysed for a second: the latest geometry is stale.
        let g = sinceFrame <= 1 ? geometry : nil
        var fx = people(dtSim)
        switch mode {
        case .calibrating:
            guard let step = calibrator.add(g, dtSim: dtSim) else { return fx }
            if step != .done { return fx + [.calibrationStep(step)] }
            fx += finishCalibration()
        case .monitoring:
            guard detector != nil else { return fx }
            detector!.update(g, someoneElse: someoneElse, dtSim: dtSim)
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
            let level = policy.tick(now: sim, detector: detector!, held: promptsHeld, dtSim: dtSim, endurance: endurance)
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
            guard detector != nil, breakTracker != nil else { return fx }
            detector!.update(g, someoneElse: someoneElse, dtSim: dtSim)
            for sig in breakTracker!.tick(detector: detector!, dtSim: dtSim) {
                switch sig {
                case .stood: policy.note(sim, "Movement signal: shoulders rose above seated height.")
                case .away: policy.note(sim, "Movement signal: no seated pose in frame.")
                case .back: policy.note(sim, "Seated pose is back. Asking you, not assuming.", hi: true)
                }
                fx.append(.signal(sig))
            }
        default: break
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
            policy.note(sim, "You or the camera look different from last time \u{2192} offer a re-baseline.", hi: true)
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
        breakTracker = nil
        return [.hidePrompts, .scenePrompt(nil), .calibrationStep(.comfortable)]
    }

    private mutating func finishCalibration() -> [SessionEffect] {
        let kind = calibrator.kind
        guard let b = calibrator.baseline(previous: detector?.base) else {
            return [.toast("Couldn't see you clearly. Try more light or move the Mac back.")] + beginCalibration(kind)
        }
        var fx: [SessionEffect] = [.calibrationStep(.done)]
        let loosening = kind == .rebaseline ? detector?.loosening ?? [] : []
        detector = PostureDetector(baseline: b, loosening: loosening)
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

    private func event(_ level: Int, _ action: EventSummary.Action) -> SessionEffect {
        .event(EventSummary(bucket: config.clock.bucket(sim), level: level, action: action))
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
            return [.hidePrompts, .showPrompt(level: 3, posture: p), event(3, .shown)]
        default: return []
        }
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
                detector = PostureDetector(baseline: b, loosening: config.savedLoosening)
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
            shownLevel = 4
            mode = .breaking
            detector!.stood = false
            breakTracker = BreakTracker()
        case .endBreak(let took):
            guard mode == .breaking, let d = detector else { return [] }
            fx.append(.hidePrompts)
            policy.respond(took ? .breakDone : .breakSkipped, now: sim)
            if took {
                stats.breaks += 1
                fx.append(event(4, .confirmedByYou))
                fx.append(.toast("Nice. Back to it."))
                endurance.fresh()
                policy.freshStart()
                learnAfterBreak = 60
            } else {
                fx.append(event(4, .skipped))
            }
            detector = PostureDetector(baseline: d.base, loosening: d.loosening)
            mode = .monitoring
            breakTracker = nil
            shownLevel = 0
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
                modeBeforePause = mode
                mode = .paused
            }
        case .resetDetector:
            if let d = detector {
                detector = PostureDetector(baseline: d.base, loosening: d.loosening)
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
        }
        return fx
    }

    /// Real time that passed without a live tick (paused, consent, off, screen lock, sleep).
    /// Real mode only: the clock keeps up with the wall clock so labels and buckets stay true,
    /// cooldowns and snoozes run out in real time, and the ladder's own timers are held.
    /// Demo mode ignores it (its clock is the sim clock).
    public mutating func idle(seconds: Double) {
        guard !config.clock.demo, seconds > 0 else { return }
        sim += seconds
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
