import Foundation

// DECISIONS 17: every value is filtered once per analysed frame, in two stages.
// A median of the last 5 removes one-frame glitches; a One Euro filter then smooths
// hard while the value is still and follows quickly while it moves
// (Casiez, Roussel & Vogel, CHI 2012).

/// Median of the last `size` values. An even count takes the upper middle.
public struct MedianFilter: Sendable, Equatable {
    public let size: Int
    private var window: [Double] = []

    public init(size: Int = 5) {
        self.size = size
    }

    public mutating func callAsFunction(_ x: Double) -> Double {
        window.append(x)
        if window.count > size { window.removeFirst() }
        let s = window.sorted()
        return s[s.count / 2]
    }

    public mutating func reset() { window = [] }
}

/// One Euro filter. Cutoffs in Hz; `beta` in cutoff-Hz per unit/s of speed.
public struct OneEuroFilter: Sendable, Equatable {
    public var minCutoff: Double
    public var beta: Double
    public var dCutoff: Double
    private var x: Double?
    private var dx: Double = 0
    private var t: Double = 0

    public init(minCutoff: Double, beta: Double, dCutoff: Double = 1) {
        self.minCutoff = minCutoff; self.beta = beta; self.dCutoff = dCutoff
    }

    /// `now` in seconds. A repeated or older timestamp returns the last output unchanged.
    public mutating func callAsFunction(_ value: Double, at now: Double) -> Double {
        guard let prev = x else { x = value; t = now; dx = 0; return value }
        let dt = now - t
        guard dt > 0 else { return prev }
        dx += Self.alpha(dCutoff, dt) * ((value - prev) / dt - dx)
        let next = prev + Self.alpha(minCutoff + beta * abs(dx), dt) * (value - prev)
        x = next
        t = now
        return next
    }

    public mutating func reset() { x = nil; dx = 0 }

    static func alpha(_ cutoff: Double, _ dt: Double) -> Double {
        let tau = 1 / (2 * Double.pi * cutoff)
        return 1 / (1 + tau / dt)
    }
}

/// Median then One Euro, restarting after a gap of more than a second.
public struct SmoothedValue: Sendable, Equatable {
    private var median = MedianFilter()
    private var euro: OneEuroFilter
    private var last: Double = -.infinity
    public private(set) var value: Double?

    public init(minCutoff: Double, beta: Double) {
        euro = OneEuroFilter(minCutoff: minCutoff, beta: beta)
    }

    /// Positions in normalised units.
    public static func position() -> SmoothedValue { SmoothedValue(minCutoff: 0.6, beta: 4) }
    /// Angles in degrees.
    public static func angle() -> SmoothedValue { SmoothedValue(minCutoff: 0.6, beta: 0.05) }

    @discardableResult
    public mutating func callAsFunction(_ x: Double, at t: Double) -> Double {
        if t - last > 1 { reset() }
        last = t
        let v = euro(median(x), at: t)
        value = v
        return v
    }

    public mutating func reset() {
        median.reset(); euro.reset(); value = nil
    }
}

/// Smooths the tracked user's joints and face, frame by frame.
/// A joint below 0.1 confidence isn't fed: it keeps its last smoothed position.
public struct PoseSmoother: Sendable {
    private var xs = Array(repeating: SmoothedValue.position(), count: Landmarks.Joint.allCases.count)
    private var ys = Array(repeating: SmoothedValue.position(), count: Landmarks.Joint.allCases.count)
    private var confs = Array(repeating: MedianFilter(), count: Landmarks.Joint.allCases.count)
    private var face = Array(repeating: SmoothedValue.position(), count: 4)
    private var angles = Array(repeating: SmoothedValue.angle(), count: 3)

    public init() {}

    public mutating func reset() { self = PoseSmoother() }

    public mutating func callAsFunction(_ lm: Landmarks, face f: FaceBox?, at t: Double) -> (Landmarks, FaceBox?) {
        var out = lm
        for j in Landmarks.Joint.allCases {
            let i = j.rawValue, p = lm[j]
            let c = confs[i](p.confidence)
            if p.confidence >= 0.1 {
                out[j] = Landmarks.Point(x: xs[i](p.x, at: t), y: ys[i](p.y, at: t), confidence: c)
            } else if let x = xs[i].value, let y = ys[i].value {
                out[j] = Landmarks.Point(x: x, y: y, confidence: c)
            } else {
                out[j].confidence = c
            }
        }
        guard let f else { return (out, nil) }
        var g = f
        g.x = face[0](f.x, at: t); g.y = face[1](f.y, at: t); g.w = face[2](f.w, at: t); g.h = face[3](f.h, at: t)
        if let r = f.roll { g.roll = angles[0](r, at: t) }
        if let y = f.yaw { g.yaw = angles[1](y, at: t) }
        if let p = f.pitch { g.pitch = angles[2](p, at: t) }
        return (out, g)
    }
}
