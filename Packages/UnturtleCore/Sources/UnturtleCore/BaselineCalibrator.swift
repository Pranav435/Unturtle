import Foundation

// DECISIONS 23: 20 s comfortable, 3 s to get ready, 10 s of the user's usual slouch.
// The comfortable step sets the Baseline and each Posture's Wobble; the slouch step
// places each Line halfway to the slouch, where the slouch moved that Posture clearly.

public struct BaselineCalibrator: Sendable {
    public enum Step: String, Sendable, Equatable {
        case comfortable, getReady, slouch, done
    }

    public enum Kind: Sendable, Equatable {
        /// Both steps (first run, Recalibrate).
        case full
        /// 10 s comfortable only; Lines carry over (Camera moved).
        case rebaseline
    }

    public static let comfortableSeconds = 20.0
    public static let getReadySeconds = 3.0
    public static let slouchSeconds = 10.0
    public static let rebaselineSeconds = 10.0
    /// Fewer comfortable samples than this and Calibration fails.
    public static let minSamples = 10

    public let kind: Kind
    /// Sim seconds elapsed.
    public private(set) var t: Double = 0
    public private(set) var step: Step = .comfortable
    private var comfortable: [Geometry] = []
    private var slouched: [Geometry] = []

    public init(kind: Kind = .full) {
        self.kind = kind
    }

    public var total: Double {
        kind == .full ? Self.comfortableSeconds + Self.getReadySeconds + Self.slouchSeconds : Self.rebaselineSeconds
    }

    /// Steady samples in the comfortable step.
    public var steady: Int { comfortable.count }

    /// Adds one tick. Returns the new step when it changes.
    public mutating func add(_ g: Geometry?, dtSim: Double) -> Step? {
        if let g, g.sw != nil, !g.wristNearFace, !g.armsUp {
            switch step {
            case .comfortable: comfortable.append(g)
            case .slouch: slouched.append(g)
            default: break
            }
        }
        t += dtSim
        let next: Step
        switch kind {
        case .rebaseline:
            next = t >= Self.rebaselineSeconds ? .done : .comfortable
        case .full:
            let c = Self.comfortableSeconds, r = c + Self.getReadySeconds
            next = t < c ? .comfortable : t < r ? .getReady : t < total ? .slouch : .done
        }
        guard next != step else { return nil }
        step = next
        return next
    }

    /// The Baseline, or nil with too few steady samples. A re-baseline keeps `previous`'s Lines.
    public func baseline(previous: Baseline? = nil) -> Baseline? {
        guard comfortable.count >= Self.minSamples else { return nil }
        let ratios = comfortable.compactMap { g in g.faceH.flatMap { h in g.sw.map { h / $0 } } }
        let faceRatio = ratios.count * 2 >= comfortable.count ? median(ratios) : nil
        var base = Baseline(refs: PostureRefs(shX: 0, shY: 0, sw: 1, tilt: 0, headNose: nil), faceRatio: faceRatio, n: comfortable.count)
        func scale(_ g: Geometry) -> Double? { base.scale(g) }
        func pick(_ k: (Geometry) -> Double?) -> Double? {
            let v = comfortable.compactMap(k)
            return v.count * 2 >= comfortable.count ? median(v) : nil
        }
        var headEar: [EarSource: Double] = [:]
        for src in EarSource.allCases {
            let v = comfortable.compactMap { g in g.earY[src].flatMap { ey in scale(g).map { (g.shY! - ey) / $0 } } }
            if v.count >= 5 { headEar[src] = median(v) }
        }
        base.refs = PostureRefs(
            shX: pick { $0.shX }!, shY: pick { $0.shY }!, sw: pick { $0.sw }!, tilt: pick { $0.tilt }!,
            headNose: pick { g in g.noseY.flatMap { n in scale(g).map { (g.shY! - n) / $0 } } },
            headEar: headEar,
            faceH: faceRatio == nil ? nil : pick { $0.faceH },
            roll: pick { $0.roll }, yaw: pick { $0.yaw }, pitch: pick { $0.pitch }
        )
        base.calibrated = base.refs
        if kind == .rebaseline, let previous {
            base.lines = previous.lines
            return base
        }
        for p in Posture.allCases {
            let calm = comfortable.compactMap { PostureMeter.read($0, base: base).values[p] }
            let slouch = slouched.compactMap { PostureMeter.read($0, base: base).values[p] }
            base.lines[p] = Self.line(p, calm: calm, slouch: slouch)
        }
        return base
    }

    /// Never tighter than 3× the Wobble (the floor). Halfway to the slouch if the slouch moved this
    /// Posture clearly past the floor (≥ 1.25×), so the user's own slouch always crosses the Line;
    /// otherwise the default.
    static func line(_ p: Posture, calm: [Double], slouch: [Double]) -> Double {
        var floor = p.minLine
        if calm.count >= 5 {
            let m = median(calm)
            floor = max(floor, 3 * 1.4826 * median(calm.map { abs($0 - m) }))
        }
        if slouch.count >= 5 {
            let d = median(slouch)
            if d >= 1.25 * floor { return min(p.maxLine, max(floor, d / 2)) }
        }
        return min(p.maxLine, max(floor, p.defaultLine))
    }
}

/// The middle value (upper middle for an even count). 0 for an empty array.
func median(_ a: [Double]) -> Double {
    guard !a.isEmpty else { return 0 }
    let s = a.sorted()
    return s[s.count / 2]
}
