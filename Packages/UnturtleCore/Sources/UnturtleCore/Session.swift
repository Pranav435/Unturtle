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
        fatalError("Track A")
    }

    /// The Chime setting, changeable at runtime.
    public var sound: Bool {
        get { policy.sound }
        set { policy.sound = newValue }
    }

    /// One 30 Hz tick. `features` is the latest Features (nil if none or older than 1 s).
    /// `dtReal` is capped at 0.1 s. Sim time advances only while calibrating, monitoring or in a break.
    public mutating func tick(features: Features?, dtReal: Double) -> [SessionEffect] { fatalError("Track A") }

    public mutating func perform(_ action: SessionAction) -> [SessionEffect] { fatalError("Track A") }

    /// The label for a sim time (log lines, "Why" text).
    public func label(_ sim: Double) -> String { config.clock.label(sim) }
}
