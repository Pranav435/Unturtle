import Foundation

// ADR 0004: four Postures, each against the user's own Baseline and its own Line.

public enum Posture: String, Codable, Sendable, CaseIterable, CodingKeyRepresentable {
    case headDrop, leanIn, sink, sideLean

    /// For the Policy log and Settings.
    public var name: String {
        switch self {
        case .headDrop: "Head drop"
        case .leanIn: "Leaning in"
        case .sink: "Sinking"
        case .sideLean: "Side lean"
        }
    }

    /// Default, tightest and loosest Line (DECISIONS, Phase 2 sub-decisions).
    /// Head drop and Leaning in are fractions, Sinking is face heights, Side lean degrees.
    public var defaultLine: Double { switch self { case .headDrop: 0.12; case .leanIn: 0.15; case .sink: 0.40; case .sideLean: 9 } }
    public var minLine: Double { switch self { case .headDrop: 0.07; case .leanIn: 0.08; case .sink: 0.20; case .sideLean: 5 } }
    public var maxLine: Double { switch self { case .headDrop: 0.30; case .leanIn: 0.40; case .sink: 1.0; case .sideLean: 20 } }

    /// "16%", "0.4 face heights", "9°".
    public func format(_ v: Double) -> String {
        switch self {
        case .headDrop, .leanIn: "\(Int((v * 100).rounded()))%"
        case .sink: "\((v * 10).rounded() / 10) face heights"
        case .sideLean: "\(Int(v.rounded()))°"
        }
    }
}

/// The reference values a Baseline compares against, in frame-height units.
public struct PostureRefs: Codable, Sendable, Equatable {
    /// The Seat spot: shoulder midpoint and width.
    public var shX: Double
    public var shY: Double
    public var sw: Double
    public var tilt: Double
    /// Nose and ear heights above the shoulders, in scale units (`Baseline.scale`).
    public var headNose: Double?
    public var headEar: [EarSource: Double]
    public var faceH: Double?
    public var roll: Double?
    public var yaw: Double?
    public var pitch: Double?

    public init(shX: Double, shY: Double, sw: Double, tilt: Double, headNose: Double?, headEar: [EarSource: Double] = [:],
                faceH: Double? = nil, roll: Double? = nil, yaw: Double? = nil, pitch: Double? = nil) {
        self.shX = shX; self.shY = shY; self.sw = sw; self.tilt = tilt
        self.headNose = headNose; self.headEar = headEar
        self.faceH = faceH; self.roll = roll; self.yaw = yaw; self.pitch = pitch
    }
}

public struct Baseline: Codable, Sendable, Equatable {
    /// What the user is compared with now (moved only by Good moments).
    public var refs: PostureRefs
    /// What Calibration measured. Good moments stay within half a Line of it.
    public var calibrated: PostureRefs
    /// Face height ÷ shoulder width while comfortable. nil when the face wasn't seen.
    public var faceRatio: Double?
    /// Each Posture's Line before Loosening.
    public var lines: [Posture: Double]
    /// Steady samples it came from.
    public var n: Int

    public init(refs: PostureRefs, calibrated: PostureRefs? = nil, faceRatio: Double?, lines: [Posture: Double] = [:], n: Int) {
        self.refs = refs
        self.calibrated = calibrated ?? refs
        self.faceRatio = faceRatio
        self.lines = lines
        self.n = n
    }

    public func line(_ p: Posture) -> Double { lines[p] ?? p.defaultLine }

    /// Head features are divided by face height, which barely moves when the body turns
    /// (docs/spike-vision-2.md). Without a face, shoulder width converted by `faceRatio`.
    public func scale(_ g: Geometry) -> Double? {
        if let r = faceRatio {
            if let h = g.faceH { return h }
            return g.sw.map { $0 * r }
        }
        return g.sw
    }

    /// One face height (or shoulder width) at the Baseline, the unit for Sinking.
    public var unit: Double { refs.faceH ?? refs.sw }
}

/// A moment Unturtle doesn't measure (DECISIONS 18).
public enum Freeze: String, Sendable, Equatable {
    case handNearFace = "hand near face"
    case headTurned = "head turned"
    case armsUp = "arms raised"
}

/// One frame's Postures. Positive values are toward slouching.
public struct Reading: Sendable, Equatable {
    /// nil for a Posture whose joints weren't seen this frame.
    public var values: [Posture: Double] = [:]
    public var freeze: Freeze?

    public init(values: [Posture: Double] = [:], freeze: Freeze? = nil) {
        self.values = values; self.freeze = freeze
    }
}

public enum PostureMeter {
    public static let turnLimit = 30.0

    public static func read(_ g: Geometry, base: Baseline) -> Reading {
        var r = Reading()
        if g.wristNearFace { r.freeze = .handNearFace }
        else if let y = g.yaw, let by = base.refs.yaw, abs(y - by) > turnLimit { r.freeze = .headTurned }
        else if g.armsUp { r.freeze = .armsUp }

        let refs = base.refs
        if let shY = g.shY, let s = base.scale(g), s > 0 {
            var ratios: [Double] = []
            if let nose = g.noseY, let ref = refs.headNose, ref > 0 { ratios.append((shY - nose) / s / ref) }
            if let ey = g.earY[g.ear], let ref = refs.headEar[g.ear], ref > 0 { ratios.append((shY - ey) / s / ref) }
            if !ratios.isEmpty {
                var drop = 1 - ratios.reduce(0, +) / Double(ratios.count)
                // Chin down strengthens Head drop, up to ×1.5 at 15° below the Baseline; never alone.
                if drop > 0, let p = g.pitch, let bp = refs.pitch {
                    drop *= 1 + 0.5 * min(1, max(0, (p - bp - 5) / 10))
                }
                r.values[.headDrop] = drop
            }
        }
        let faceD = g.faceH.flatMap { h in refs.faceH.map { h / $0 - 1 } }
        let swD = g.sw.map { $0 / refs.sw - 1 }
        switch (faceD, swD) {
        case let (f?, s?): r.values[.leanIn] = (2 * f + s) / 3
        case let (f?, nil): r.values[.leanIn] = f
        case let (nil, s?): r.values[.leanIn] = s
        default: break
        }
        if let shY = g.shY {
            // Leaning in also lowers the shoulders in frame, so Sinking fades out from 5% to 15% lean.
            let lean = r.values[.leanIn] ?? 0
            r.values[.sink] = (shY - refs.shY) / base.unit * min(1, max(0, 1 - max(0, lean - 0.05) / 0.10))
        }
        if let tilt = g.tilt {
            var side = abs(tilt - refs.tilt)
            if let roll = g.roll, let br = refs.roll { side += 0.5 * abs(roll - br) }
            r.values[.sideLean] = side
        }
        return r
    }
}
