import Foundation

// DECISIONS 23, 55, 56: a framing check, then 20 s comfortable, 6 s to get ready and 10 s of the
// user's usual slouch. The comfortable and slouch steps count only while Unturtle can see the
// user; while it can't, it names the reason (`FramingIssue`), and after a minute it gives up.
// The comfortable step sets the Baseline and each Posture's Wobble; the slouch step places each
// Line halfway to the slouch, where the slouch moved that Posture clearly. A slouch that moved
// nothing clearly is offered once more.

public struct BaselineCalibrator: Sendable {
    public enum Step: String, Sendable, Equatable {
        /// Waiting to see the user clearly for a moment.
        case framing
        case comfortable, getReady, slouch
        /// The slouch moved no Posture clearly: waiting for Try again or Use standard lines.
        case slouchUnclear
        case done
        /// A minute without a usable view: waiting for Try again.
        case failed
    }

    public enum Kind: Sendable, Equatable {
        /// Both steps (first run, Recalibrate).
        case full
        /// 10 s comfortable only; Lines carry over (Camera moved).
        case rebaseline
    }

    /// Spoken as counted time passes.
    public enum Cue: Sendable, Equatable {
        case halfway
        /// Counted seconds left in the step: 3, 2, 1.
        case countdown(Int)
    }

    public enum Event: Sendable, Equatable {
        /// A step began.
        case step(Step)
        /// What's holding the count, said again every `issueRepeat` while it lasts; nil once counting again.
        case issue(FramingIssue?)
        case cue(Cue)
    }

    /// Seen clearly this long in a row ends the framing step.
    public static let framingSeconds = 1.0
    public static let comfortableSeconds = 20.0
    /// Long enough to hear what a slouch is before doing it.
    public static let getReadySeconds = 6.0
    public static let slouchSeconds = 10.0
    public static let rebaselineSeconds = 10.0
    /// Nothing counted for this long in a row and Calibration fails.
    public static let giveUpAfter = 60.0
    /// An issue is reported once it has lasted this long, so a blink doesn't interrupt.
    public static let issueAfter = 1.0
    /// Counting this long clears a reported issue.
    public static let clearAfter = 0.5
    public static let issueRepeat = 8.0
    /// Fewer comfortable samples than this and Calibration fails.
    public static let minSamples = 10

    public let kind: Kind
    /// Sim seconds elapsed.
    public private(set) var t: Double = 0
    public private(set) var step: Step = .framing
    /// Sim seconds counted in this step (framing: seen in a row; get ready: elapsed).
    public private(set) var counted: Double = 0
    /// Sim seconds in a row without counting.
    public private(set) var stalled: Double = 0
    /// What's holding the count, once reported.
    public private(set) var issue: FramingIssue?
    /// Why Calibration gave up.
    public private(set) var failure: FramingIssue?
    /// The Postures the slouch moved clearly, strongest first. Set when a slouch step ends.
    public private(set) var slouchSeen: [Posture] = []
    /// The slouch step has been offered a second time.
    public private(set) var retried = false
    private var comfortable: [Geometry] = []
    private var slouched: [Geometry] = []
    private var pending: FramingIssue?
    private var pendingFor = 0.0
    private var countingFor = 0.0
    private var sinceReport = 0.0

    public init(kind: Kind = .full) {
        self.kind = kind
    }

    /// Counted seconds needed in all: comfortable plus slouch (get ready isn't counted).
    public var total: Double {
        kind == .full ? Self.comfortableSeconds + Self.slouchSeconds : Self.rebaselineSeconds
    }

    /// The current step's length in seconds (0 for steps that wait on the user).
    public var stepSeconds: Double {
        switch step {
        case .framing: Self.framingSeconds
        case .comfortable: kind == .full ? Self.comfortableSeconds : Self.rebaselineSeconds
        case .getReady: Self.getReadySeconds
        case .slouch: Self.slouchSeconds
        case .slouchUnclear, .done, .failed: 0
        }
    }

    /// Counted seconds so far, out of `total`.
    public var progress: Double {
        switch step {
        case .framing: 0
        case .comfortable: counted
        case .getReady, .slouchUnclear: Self.comfortableSeconds
        case .slouch: Self.comfortableSeconds + counted
        case .done: total
        case .failed: 0
        }
    }

    /// Steady samples in the comfortable step.
    public var steady: Int { comfortable.count }

    /// Counts toward the Baseline: both shoulders seen, hands down.
    public static func steady(_ g: Geometry?) -> Bool {
        guard let g else { return false }
        return g.sw != nil && !g.wristNearFace && !g.armsUp
    }

    /// Counts toward the slouch: something to measure (a slouch may lose the shoulders), hands down.
    public static func readable(_ g: Geometry?) -> Bool {
        guard let g else { return false }
        return (g.sw != nil || g.faceH != nil) && !g.wristNearFace && !g.armsUp
    }

    /// Adds one tick. Returns what changed, in order.
    public mutating func add(_ g: Geometry?, dtSim: Double) -> [Event] {
        t += dtSim
        let counts: Bool
        switch step {
        case .framing, .comfortable: counts = Self.steady(g)
        case .slouch: counts = Self.readable(g)
        case .getReady, .slouchUnclear, .done, .failed: return step == .getReady ? getReady(dtSim) : []
        }
        var out = watch(g, counts: counts, dtSim: dtSim)
        guard counts else {
            if step == .framing { counted = 0 }
            stalled += dtSim
            if stalled >= Self.giveUpAfter {
                failure = issue ?? pending ?? .notSeen
                step = .failed
                out.append(.step(.failed))
            }
            return out
        }
        stalled = 0
        let before = counted
        counted += dtSim
        if let g {
            if step == .comfortable { comfortable.append(g) }
            if step == .slouch { slouched.append(g) }
        }
        if step == .comfortable || step == .slouch { out += cues(from: before, to: counted) }
        if counted >= stepSeconds - 1e-9 { out += next() }
        return out
    }

    /// Done with too few samples to build a Baseline (a guard; counted time always brings enough).
    mutating func failForTooFewSamples() -> [Event] {
        failure = .unclear
        return begin(.failed)
    }

    /// From `.slouchUnclear`: the slouch step once more.
    public mutating func slouchAgain() -> [Event] {
        guard step == .slouchUnclear else { return [] }
        retried = true
        slouched = []
        return begin(.getReady)
    }

    /// From `.slouchUnclear`: finish with the Lines as they are (defaults where the slouch didn't reach).
    public mutating func useStandardLines() -> [Event] {
        guard step == .slouchUnclear else { return [] }
        return begin(.done)
    }

    private mutating func getReady(_ dtSim: Double) -> [Event] {
        counted += dtSim
        return counted >= Self.getReadySeconds - 1e-9 ? begin(.slouch) : []
    }

    /// The step after the current one finished its count.
    private mutating func next() -> [Event] {
        switch step {
        case .framing: return begin(.comfortable)
        case .comfortable: return begin(kind == .full ? .getReady : .done)
        case .slouch:
            slouchSeen = Self.seen(calm: comfortable, slouch: slouched)
            return begin(slouchSeen.isEmpty && !retried ? .slouchUnclear : .done)
        default: return []
        }
    }

    private mutating func begin(_ s: Step) -> [Event] {
        step = s
        counted = 0
        stalled = 0
        var out: [Event] = []
        if issue != nil { issue = nil; out.append(.issue(nil)) }
        pending = nil; pendingFor = 0; countingFor = 0
        return out + [.step(s)]
    }

    /// Reports an issue once it has lasted `issueAfter`, again every `issueRepeat`, and clears it
    /// after `clearAfter` of counting.
    private mutating func watch(_ g: Geometry?, counts: Bool, dtSim: Double) -> [Event] {
        sinceReport += dtSim
        if counts {
            countingFor += dtSim
            pending = nil; pendingFor = 0
            if issue != nil && countingFor >= Self.clearAfter - 1e-9 { issue = nil; return [.issue(nil)] }
            return []
        }
        countingFor = 0
        let now = FramingIssue.of(g)
        if now == pending { pendingFor += dtSim } else { pending = now; pendingFor = dtSim }
        guard pendingFor >= Self.issueAfter - 1e-9 else { return [] }
        if now != issue || sinceReport >= Self.issueRepeat - 1e-9 {
            issue = now
            sinceReport = 0
            return [.issue(now)]
        }
        return []
    }

    private func cues(from a: Double, to b: Double) -> [Event] {
        let len = stepSeconds
        var out: [Event] = []
        if a < len / 2 && b >= len / 2 { out.append(.cue(.halfway)) }
        for n in [3, 2, 1] where len - a > Double(n) + 1e-9 && len - b <= Double(n) + 1e-9 {
            out.append(.cue(.countdown(n)))
        }
        return out
    }

    /// The Baseline, or nil with too few steady samples. A re-baseline keeps `previous`'s Lines.
    public func baseline(previous: Baseline? = nil) -> Baseline? {
        guard var base = Self.comfortableBase(comfortable) else { return nil }
        if kind == .rebaseline, let previous {
            base.lines = previous.lines
            return base
        }
        for p in Posture.allCases {
            let (calm, slouch) = Self.values(p, base: base, calm: comfortable, slouch: slouched)
            base.lines[p] = Self.line(p, calm: calm, slouch: slouch)
        }
        return base
    }

    /// The Baseline's references from the comfortable samples, before any Lines.
    private static func comfortableBase(_ comfortable: [Geometry]) -> Baseline? {
        guard comfortable.count >= minSamples else { return nil }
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
        return base
    }

    private static func values(_ p: Posture, base: Baseline, calm: [Geometry], slouch: [Geometry]) -> ([Double], [Double]) {
        (calm.compactMap { PostureMeter.read($0, base: base).values[p] },
         slouch.compactMap { PostureMeter.read($0, base: base).values[p] })
    }

    /// The Postures the slouch moved clearly past their floor, by how far (slouch ÷ floor), strongest first.
    static func seen(calm: [Geometry], slouch: [Geometry]) -> [Posture] {
        guard let base = comfortableBase(calm) else { return [] }
        let moved: [(Posture, Double)] = Posture.allCases.compactMap { p in
            let (c, s) = values(p, base: base, calm: calm, slouch: slouch)
            guard s.count >= 5 else { return nil }
            let f = floor(p, calm: c), d = median(s)
            return d >= 1.25 * f ? (p, d / f) : nil
        }
        return moved.sorted { $0.1 > $1.1 }.map(\.0)
    }

    /// Never tighter than 3× the Wobble, nor the Posture's tightest Line.
    static func floor(_ p: Posture, calm: [Double]) -> Double {
        guard calm.count >= 5 else { return p.minLine }
        let m = median(calm)
        return max(p.minLine, 3 * 1.4826 * median(calm.map { abs($0 - m) }))
    }

    /// Never tighter than 3× the Wobble (the floor). Halfway to the slouch if the slouch moved this
    /// Posture clearly past the floor (≥ 1.25×), so the user's own slouch always crosses the Line;
    /// otherwise the default.
    static func line(_ p: Posture, calm: [Double], slouch: [Double]) -> Double {
        let floor = floor(p, calm: calm)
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
