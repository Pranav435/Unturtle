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

    public mutating func note(_ now: Double, _ text: String, hi: Bool = false) { fatalError("Track A") }

    /// Called every tick with the detector's view. `dtSim` is used only by the F2 fix.
    @discardableResult
    public mutating func tick(now: Double, detector: DriftDetector, held: Bool, dtSim: Double) -> Int { fatalError("Track A") }

    public mutating func respond(_ response: PolicyResponse, now: Double) { fatalError("Track A") }
}
