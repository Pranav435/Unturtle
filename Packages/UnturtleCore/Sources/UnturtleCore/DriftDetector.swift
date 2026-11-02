import Foundation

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

    public mutating func update(_ f: Features?, dtSim: Double, dtReal: Double) {
        let ok = f != nil && f!.plausible && f!.vis > gates.steady
        conf = f?.vis ?? 0
        if let f, f.vis > gates.stood, f.shY < base.shY - 0.08 { stood = true }
        guard ok, let f else {
            lost += dtSim
            state = lost > awayAfter ? .away : .unsure
            return
        }
        lost = 0
        let raw = 1 - (f.neck / base.neck + f.nose / base.nose) / 2
        let a = 1 - exp(-dtReal / 0.45)
        d += (raw - d) * a
        if d > trigger { acc += dtSim; recAcc = 0 } else { acc = max(0, acc - dtSim * 0.5) }
        if !drifting && acc >= persist { drifting = true }
        if drifting {
            if d < recovery {
                recAcc += dtSim
                if recAcc >= clear { drifting = false; acc = 0 }
            } else { recAcc = 0 }
        }
        state = drifting ? .drift : .ok
    }

    /// trigger = min(trigger + 0.02, 0.30); acc = 0; drifting = false.
    public mutating func markFalseAlert() { trigger = min(trigger + 0.02, 0.3); acc = 0; drifting = false }
}
