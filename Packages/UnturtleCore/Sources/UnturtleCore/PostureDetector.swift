import Foundation

// DECISIONS 17, 18, 29, 30: sliding windows over counted (not Frozen) time.
// A Posture triggers once it has been past its Line for 14 of the last 20 counted seconds,
// or twice past it for 3.5 of the last 5. Drifting clears once every Posture has sat under
// half its Line for 80% of the last 3 seconds. Phase 5 (DECISION 67): the two Trigger windows
// follow the Nudge delay in Settings (`PromptTiming.nudgeAfter`, `farAfter`).

public enum DetectorState: String, Sendable, Equatable, Codable {
    case ok, drift, unsure, away, someoneElse
}

public struct PostureDetector: Sendable {
    public static let clearWindow = 3.0
    public static let fill = 0.7
    public static let clearFill = 0.8
    public static let awayAfter = 25.0
    /// Each "Not slouching" adds a quarter of the calibrated Line, up to double.
    public static let loosenStep = 0.25
    public static let maxLoosenSteps = 4

    /// The Trigger window, and the short one for twice past a Line (Balanced: 20 s and 5 s).
    public var window = PromptTiming.balanced.nudgeAfter
    public var farWindow = PromptTiming.balanced.farAfter

    public private(set) var base: Baseline
    /// Postures loosened by "Not slouching", oldest first. A Posture may appear more than once.
    public private(set) var loosening: [Posture]

    public private(set) var state: DetectorState = .ok
    public private(set) var drifting = false
    /// Postures that have filled their Trigger window now, furthest past first.
    public private(set) var triggered: [Posture] = []
    /// The Posture that started the current drift.
    public private(set) var lead: Posture?
    /// The latest frame's values and scores (values ÷ Line).
    public private(set) var reading: Reading?
    public private(set) var scores: [Posture: Double] = [:]
    public private(set) var freeze: Freeze?
    /// Sim seconds without anything measurable.
    public private(set) var lost: Double = 0
    /// Latched once the shoulders rise well above seated height. The Break flow resets it.
    public var stood = false
    public private(set) var conf: Double = 0

    private struct Sample: Sendable {
        var dt: Double
        var scores: [Posture: Double]
        var geometry: Geometry
    }
    private var samples: [Sample] = []

    public init(baseline: Baseline, loosening: [Posture] = []) {
        self.base = baseline
        self.loosening = loosening
    }

    /// The Line in force: calibrated, plus Loosening.
    public func line(_ p: Posture) -> Double {
        let steps = min(Self.maxLoosenSteps, loosening.filter { $0 == p }.count)
        return base.line(p) * (1 + Self.loosenStep * Double(steps))
    }

    /// The Posture furthest toward its Line right now, and how far (1 = at the Line).
    public var furthest: (posture: Posture, score: Double)? {
        scores.max { $0.value < $1.value }.map { ($0.key, $0.value) }
    }

    public mutating func update(_ g: Geometry?, someoneElse: Bool = false, dtSim: Double) {
        freeze = nil
        if someoneElse {
            state = .someoneElse
            scores = [:]
            return
        }
        guard let g else { return missing(dtSim) }
        conf = g.confidence
        if let shY = g.shY, shY < base.refs.shY - 0.08 { stood = true }
        let r = PostureMeter.read(g, base: base)
        reading = r
        if let f = r.freeze {
            freeze = f
            state = .unsure
            return
        }
        guard !r.values.isEmpty else { return missing(dtSim) }
        lost = 0
        scores = r.values.reduce(into: [:]) { $0[$1.key] = $1.value / line($1.key) }
        samples.append(Sample(dt: dtSim, scores: scores, geometry: g))
        var kept = 0.0
        var i = samples.count
        while i > 0 && kept < max(window, Self.clearWindow) { i -= 1; kept += samples[i].dt }
        samples.removeFirst(i)

        triggered = Posture.allCases
            .filter { p in
                time(over: window) { ($0[p] ?? 0) >= 1 } >= Self.fill * window
                    || time(over: farWindow) { ($0[p] ?? 0) >= 2 } >= Self.fill * farWindow
            }
            .sorted { mean($0, over: farWindow) > mean($1, over: farWindow) }
        if !drifting, let p = triggered.first {
            drifting = true
            lead = p
        } else if drifting, time(over: Self.clearWindow, { calm($0) && (lead == nil || $0[lead!] != nil) }) >= Self.clearFill * Self.clearWindow {
            drifting = false
            lead = nil
            triggered = []
            // A new episode needs a fresh window; the last 3 s stay for a Good moment.
            keepLast(Self.clearWindow)
        }
        state = drifting ? .drift : .ok
    }

    /// Drops samples older than `span` counted seconds.
    private mutating func keepLast(_ span: Double) {
        var seen = 0.0
        var k = samples.count
        while k > 0 && seen < span { k -= 1; seen += samples[k].dt }
        samples.removeFirst(k)
    }

    private mutating func missing(_ dtSim: Double) {
        lost += dtSim
        scores = [:]
        state = lost > Self.awayAfter ? .away : .unsure
    }

    private func calm(_ s: [Posture: Double]) -> Bool {
        !s.isEmpty && s.values.allSatisfy { $0 < 0.5 }
    }

    /// Counted seconds in the last `span` whose scores pass `pass`.
    private func time(over span: Double, _ pass: ([Posture: Double]) -> Bool) -> Double {
        var t = 0.0, seen = 0.0
        for s in samples.reversed() where seen < span {
            seen += s.dt
            if pass(s.scores) { t += s.dt }
        }
        return t
    }

    private func mean(_ p: Posture, over span: Double) -> Double {
        var sum = 0.0, seen = 0.0
        for s in samples.reversed() where seen < span {
            seen += s.dt
            sum += (s.scores[p] ?? 0) * s.dt
        }
        return seen > 0 ? sum / seen : 0
    }

    // MARK: Loosening (DECISIONS 28)

    /// "Not slouching" for `p`. Returns the Line before and after. Like Phase 1's false alert,
    /// it also ends the current drift: the user said this isn't one.
    @discardableResult
    public mutating func loosen(_ p: Posture) -> (from: Double, to: Double) {
        let from = line(p)
        if loosening.filter({ $0 == p }).count < Self.maxLoosenSteps { loosening.append(p) }
        drifting = false
        lead = nil
        triggered = []
        samples = []
        state = .ok
        return (from, line(p))
    }

    /// Undoes the latest Loosening. Returns its Posture.
    @discardableResult
    public mutating func undoLoosening() -> Posture? { loosening.popLast() }

    public mutating func resetLoosening() { loosening = [] }

    // MARK: Good moments (DECISIONS 19)

    /// Moves the Baseline 10% toward the last 3 calm seconds, never more than half a Line
    /// from what was calibrated. Returns false without 2 s of calm samples.
    @discardableResult
    public mutating func learnGoodMoment() -> Bool {
        // Only samples with shoulders: everything the Baseline holds is measured from them.
        var calmSamples: [Geometry] = []
        var seen = 0.0, calmTime = 0.0
        for s in samples.reversed() where seen < Self.clearWindow {
            seen += s.dt
            if calm(s.scores), s.geometry.shY != nil { calmSamples.append(s.geometry); calmTime += s.dt }
        }
        guard calmTime >= 2 else { return false }
        func med(_ k: (Geometry) -> Double?) -> Double? {
            let v = calmSamples.compactMap(k)
            return v.isEmpty ? nil : median(v)
        }
        let c = base.calibrated
        var r = base.refs
        func blend(_ old: Double, _ new: Double?, _ ref: Double, _ limit: Double) -> Double {
            guard let new else { return old }
            return min(ref + limit, max(ref - limit, old + 0.1 * (new - old)))
        }
        func blend(_ old: Double?, _ new: Double?, _ ref: Double?, _ limit: (Double) -> Double) -> Double? {
            guard let old, let ref else { return old }
            return blend(old, new, ref, limit(ref))
        }
        let head = 0.5 * base.line(.headDrop), lean = 0.5 * base.line(.leanIn)
        let sink = 0.5 * base.line(.sink) * base.unit, side = 0.5 * base.line(.sideLean)
        let scale: (Geometry) -> Double? = { [base] in base.scale($0) }
        r.headNose = blend(r.headNose, med { g in g.noseY.flatMap { n in scale(g).map { (g.shY! - n) / $0 } } }, c.headNose) { $0 * head }
        for (src, old) in r.headEar {
            r.headEar[src] = blend(old, med { g in g.earY[src].flatMap { e in scale(g).map { (g.shY! - e) / $0 } } }, c.headEar[src]) { $0 * head }
        }
        r.faceH = blend(r.faceH, med { $0.faceH }, c.faceH) { $0 * lean }
        r.sw = blend(r.sw, med { $0.sw }, c.sw, c.sw * lean)
        r.shX = blend(r.shX, med { $0.shX }, c.shX, 0.5 * c.sw)
        r.shY = blend(r.shY, med { $0.shY }, c.shY, sink)
        r.tilt = blend(r.tilt, med { $0.tilt }, c.tilt, side)
        r.roll = blend(r.roll, med { $0.roll }, c.roll) { _ in side }
        r.yaw = blend(r.yaw, med { $0.yaw }, c.yaw) { _ in 5 }
        r.pitch = blend(r.pitch, med { $0.pitch }, c.pitch) { _ in 5 }
        base.refs = r
        return true
    }
}
