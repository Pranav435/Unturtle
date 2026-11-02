import Foundation

// detector.js:6-20. The Baseline is the user's own comfortable posture.

public struct Baseline: Codable, Sendable, Equatable {
    public var neck: Double
    public var nose: Double
    public var shY: Double
    public var tilt: Double
    /// Number of steady samples it came from.
    public var n: Int

    public init(neck: Double, nose: Double, shY: Double, tilt: Double, n: Int) {
        self.neck = neck; self.nose = nose; self.shY = shY; self.tilt = tilt; self.n = n
    }
}

public struct BaselineCalibrator: Sendable {
    public let seconds: Double
    public let gates: Gates
    /// Sim seconds elapsed.
    public private(set) var t: Double = 0
    private var samples: [Features] = []

    public init(seconds: Double = 20, gates: Gates = .vision) {
        self.seconds = seconds
        self.gates = gates
    }

    /// Number of steady samples so far.
    public var steady: Int { samples.count }

    /// Adds one tick. Returns true once `t >= seconds`.
    public mutating func add(_ f: Features?, dtSim: Double) -> Bool {
        t += dtSim
        if let f, f.plausible, f.vis > gates.steady { samples.append(f) }
        return t >= seconds
    }

    /// Median (JS: sorted[floor(n/2)]) of neck, nose, shY, tilt; nil with fewer than 10 steady samples.
    public func baseline() -> Baseline? {
        if samples.count < 10 { return nil }
        func pick(_ k: (Features) -> Double) -> Double {
            let s = samples.map(k).sorted()
            return s[s.count / 2]
        }
        return Baseline(neck: pick { $0.neck }, nose: pick { $0.nose }, shY: pick { $0.shY }, tilt: pick { $0.tilt }, n: samples.count)
    }

    public mutating func reset() { t = 0; samples = [] }
}
