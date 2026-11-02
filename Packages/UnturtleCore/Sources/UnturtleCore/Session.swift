import Foundation

// The deep module: main.js's state machine (calibration, monitoring, break flow,
// meeting mode, pause, counts, event summaries) behind two calls, tick() and
// perform(). The App pumps Features and time in and renders the effects out.

public struct SessionConfig: Sendable {
    /// Sim seconds per real second while monitoring or in a break.
    public var speed: Double = 1
    /// Sim seconds per real second while calibrating.
    public var calSpeed: Double = 1
    /// Demo-mode clock labels (10:40 + sim) instead of the wall clock.
    public var demo = false
    public var sound = true
    /// F1 and F2 (DECISIONS #9).
    public var fixes = true
    public var gates: Gates = .vision
    public var clock = SimClock(demo: false)
    /// A Baseline saved from an earlier launch (DECISIONS #5). Consent then skips Calibration.
    public var savedBaseline: Baseline?
    /// The Alert line saved with it, if a False alert raised it.
    public var savedTrigger: Double?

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
    case recalibrate
    /// Nudge "Dismiss".
    case dismissNudge
    /// Nudge "Not slouching": markFalseAlert() then respond(.falseAlert).
    case falseAlert
    /// Break suggestion "Remind me in 20 min".
    case later
    /// Break suggestion "Dismiss".
    case dismissBreak
    /// Break suggestion "Start break".
    case startBreak
    /// "I took a break" (true) or "Skip" (false). A fresh DriftDetector with the same Baseline and Alert line follows.
    case endBreak(took: Bool)
    case toggleMeeting
    /// Pause, or Resume to the mode before the pause.
    case togglePause
    /// After sleep, lock or a session switch: a fresh DriftDetector, same Baseline and Alert line.
    case resetDetector
}

/// What the App must do. Emitted in order.
public enum SessionEffect: Sendable, Equatable {
    /// Level 1, 2 or 3 was just shown (main.js render()). Level 2 is shown together with `.chime`.
    case showPrompt(level: Int)
    /// Every prompt panel goes away.
    case hidePrompts
    /// Play the Chime once.
    case chime
    case toast(String)
    /// Append to history (the App's HistoryStore decides whether to write).
    case event(EventSummary)
    /// Save these (real mode only; the App ignores it in Demo mode).
    case persist(baseline: Baseline, trigger: Double)
    /// A Movement signal ticked during a Break.
    case signal(BreakTracker.Signal)
}

public struct Session: Sendable {
    public let config: SessionConfig
    public private(set) var mode: SessionMode = .consent
    /// Sim clock seconds.
    public private(set) var sim: Double = 0
    /// Meeting mode.
    public private(set) var held = false
    public private(set) var calibrator: BaselineCalibrator
    public private(set) var detector: DriftDetector?
    public private(set) var policy: InterventionPolicy
    public private(set) var breakTracker: BreakTracker?
    /// The level the panels currently show (main.js shownLevel).
    public private(set) var shownLevel = 0
    public private(set) var stats = TodayStats()

    public init(config: SessionConfig) {
        self.config = config
        self.calibrator = BaselineCalibrator(seconds: 20, gates: config.gates)
        self.policy = InterventionPolicy(sound: config.sound, fixes: config.fixes, clock: config.clock)
    }

    private var modeBeforePause: SessionMode = .monitoring

    /// The Chime setting, changeable at runtime.
    public var sound: Bool {
        get { policy.sound }
        set { policy.sound = newValue }
    }

    /// One 30 Hz tick. `features` is the latest Features (nil if none or older than 1 s).
    /// `dtReal` is capped at 0.1 s. Sim time advances only while calibrating, monitoring or in a break.
    public mutating func tick(features: Features?, dtReal: Double) -> [SessionEffect] {
        guard mode == .calibrating || mode == .monitoring || mode == .breaking else { return [] }
        let dtReal = min(0.1, dtReal)
        let dtSim = dtReal * (mode == .calibrating ? config.calSpeed : config.speed)
        sim += dtSim
        var fx: [SessionEffect] = []
        switch mode {
        case .calibrating:
            let done = calibrator.add(features, dtSim: dtSim)
            guard done else { return fx }
            if let b = calibrator.baseline() {
                detector = DriftDetector(baseline: b, gates: config.gates)
                mode = .monitoring
                policy.note(sim, "Baseline set from \(b.n) steady samples. Yours, not \"ideal\".", hi: true)
                fx.append(.persist(baseline: b, trigger: 0.12))
            } else {
                fx.append(.toast("Couldn't see you clearly. Try more light or move the Mac back."))
                fx += beginCalibration()
            }
        case .monitoring:
            guard detector != nil else { return fx }
            detector!.update(features, dtSim: dtSim, dtReal: dtReal)
            let level = policy.tick(now: sim, detector: detector!, held: held, dtSim: dtSim)
            fx += render(level)
        case .breaking:
            guard detector != nil, breakTracker != nil else { return fx }
            detector!.update(features, dtSim: dtSim, dtReal: dtReal)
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

    private mutating func beginCalibration() -> [SessionEffect] {
        mode = .calibrating
        calibrator.reset()
        policy.level = 0
        shownLevel = 0
        breakTracker = nil
        return [.hidePrompts]
    }

    private func event(_ level: Int, _ action: EventSummary.Action) -> SessionEffect {
        .event(EventSummary(bucket: config.clock.bucket(sim), level: level, action: action))
    }

    private mutating func render(_ level: Int) -> [SessionEffect] {
        if level == shownLevel { return [] }
        shownLevel = level
        switch level {
        case 0: return [.hidePrompts]
        case 1:
            stats.prompts += 1
            return [.hidePrompts, .showPrompt(level: 1), event(1, .shown)]
        case 2:
            stats.prompts += 1
            return [.showPrompt(level: 2), .chime, event(2, .shown)]
        case 3:
            stats.prompts += 1
            return [.hidePrompts, .showPrompt(level: 3), event(3, .shown)]
        default: return []
        }
    }

    private func persistEffect() -> [SessionEffect] {
        guard let d = detector else { return [] }
        return [.persist(baseline: d.base, trigger: d.trigger)]
    }

    public mutating func perform(_ action: SessionAction) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        switch action {
        case .consent:
            guard mode == .consent || mode == .off else { return [] }
            if let b = config.savedBaseline {
                detector = DriftDetector(baseline: b, gates: config.gates, trigger: config.savedTrigger ?? 0.12)
                mode = .monitoring
                policy.note(sim, "Baseline loaded from this Mac. Recalibrate any time.")
            } else {
                fx += beginCalibration()
            }
        case .declineConsent:
            mode = .off
        case .recalibrate:
            guard mode == .calibrating || mode == .monitoring || mode == .breaking || mode == .paused else { return [] }
            fx += beginCalibration()
        case .dismissNudge:
            guard promptShown(1, 2) else { return [] }
            policy.respond(.dismissNudge, now: sim)
            stats.dismissed += 1
            fx.append(event(shownLevel, .dismissed))
            fx += render(0)
        case .falseAlert:
            guard promptShown(1, 2) else { return [] }
            detector?.markFalseAlert()
            policy.respond(.falseAlert, now: sim)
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
            } else {
                fx.append(event(4, .skipped))
            }
            // Deliberate deviation from the JS: keep the Alert line the user raised.
            detector = DriftDetector(baseline: d.base, gates: config.gates, trigger: d.trigger)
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
            } else if mode == .calibrating || mode == .monitoring || mode == .breaking {
                modeBeforePause = mode
                mode = .paused
            }
        case .resetDetector:
            if let d = detector {
                detector = DriftDetector(baseline: d.base, gates: config.gates, trigger: d.trigger)
            }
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
