// detector.js:22-59.

public enum DetectorState: String, Sendable, Equatable, Codable {
    case ok, drift, unsure, away
}

public struct DriftDetector: Sendable {
    public let base: Baseline
    public let gates: Gates
    /// Alert line. 0.12 unless raised by false alerts (max 0.30).
    public private(set) var trigger: Double
    public let recovery: Double = 0.06
    public let persist: Double = 90
    public let clear: Double = 20
    public let awayAfter: Double = 25

    public private(set) var d: Double = 0
    public private(set) var acc: Double = 0
    public private(set) var recAcc: Double = 0
    public private(set) var lost: Double = 0
    public private(set) var drifting = false
    /// Latched once shoulders rise above seated height. The break flow resets it.
    public var stood = false
    public private(set) var state: DetectorState = .ok
    public private(set) var conf: Double = 0

    public init(baseline: Baseline, gates: Gates = .vision, trigger: Double = 0.12) {
        self.base = baseline
        self.gates = gates
        self.trigger = trigger
    }

    public mutating func update(_ f: Features?, dtSim: Double, dtReal: Double) { fatalError("Track A") }

    /// trigger = min(trigger + 0.02, 0.30); acc = 0; drifting = false.
    public mutating func markFalseAlert() { fatalError("Track A") }
}
