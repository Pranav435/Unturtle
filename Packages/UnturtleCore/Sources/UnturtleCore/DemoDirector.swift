// demo.js, minus the cursor: which part of the stock clip plays in each phase.

public struct DemoCue: Sendable, Equatable {
    /// Seek here now (nil = keep playing from where it is).
    public var seek: Double?
    /// Loop [lowerBound, upperBound]: on reaching the upper bound, jump to the lower. nil = no loop.
    public var loop: ClosedRange<Double>?
    /// The on-screen camera label for this segment.
    public var label: String

    public init(seek: Double?, loop: ClosedRange<Double>?, label: String) {
        self.seek = seek; self.loop = loop; self.label = label
    }
}

public struct DemoDirector: Sendable {
    public static let calibrationStart = 0.3
    public static let leanLoop: ClosedRange<Double> = 11.2...18.2
    public static let standAt = 18.2
    public static let seatedLoop: ClosedRange<Double> = 0.3...9.0

    public init() {}

    private enum Phase: Equatable { case calibrating, slouchStep, monitoring, breaking }
    private var phase: Phase?
    private var hadBreak = false
    /// The standing move is playing her standing up and leaving.
    private var leaving = false
    private var leanLabelSent = false

    /// Call every tick. Returns a cue only when the clip should change.
    /// - Calibrating, comfortable step: seek 0.3, no loop, "stock clip (Pexels 7279471) used as the camera feed".
    /// - Calibrating, get-ready and slouch steps: seek 11.2, loop [11.2, 18.2], "stock clip · leaning-in section stands in for your slouch".
    /// - Monitoring before the first break: loop [11.2, 18.2] (no seek; it plays into it);
    ///   label "stock clip · leaning-in section looped to stand in for minutes" once clipTime > 11.2.
    /// - Break, seated move: seek 0.3, loop [0.3, 9.0], "stock clip · seated section stands in for you following the moves",
    ///   so the Ghost guide has someone to sit on.
    /// - Break, standing move: seek 18.2, no loop, "stock clip · she stands up and leaves".
    /// - Monitoring after a break that ended while she was leaving: seek 0.3, loop [0.3, 9.0], "stock clip restarted · back at the desk".
    /// - Monitoring after any other break: keep the seated loop (no cue).
    public mutating func update(mode: SessionMode, calibrationStep: BaselineCalibrator.Step? = nil, standingMove: Bool = false,
                                detectorState: DetectorState?, clipTime: Double, dtReal: Double) -> DemoCue? {
        let now: Phase
        switch mode {
        case .calibrating: now = [.getReady, .slouch, .slouchUnclear].contains(calibrationStep) ? .slouchStep : .calibrating
        case .monitoring: now = .monitoring
        case .breaking: now = .breaking
        default: return nil
        }
        let entered = phase != now
        phase = now
        switch now {
        case .calibrating:
            guard entered else { return nil }
            leanLabelSent = false
            // A recalibration starts the story over: lean loop next, not the post-break seated loop.
            hadBreak = false
            leaving = false
            return DemoCue(seek: Self.calibrationStart, loop: nil, label: "stock clip (Pexels 7279471) used as the camera feed")
        case .slouchStep:
            guard entered else { return nil }
            leanLabelSent = true
            return DemoCue(seek: Self.leanLoop.lowerBound, loop: Self.leanLoop,
                           label: "stock clip \u{00B7} leaning-in section stands in for your slouch")
        case .breaking:
            if entered { hadBreak = true; leaving = false }
            if standingMove && !leaving {
                leaving = true
                return DemoCue(seek: Self.standAt, loop: nil, label: "stock clip \u{00B7} she stands up and leaves")
            }
            if !standingMove && (entered || leaving) {
                leaving = false
                return DemoCue(seek: Self.calibrationStart, loop: Self.seatedLoop,
                               label: "stock clip \u{00B7} seated section stands in for you following the moves")
            }
            return nil
        case .monitoring:
            if hadBreak {
                // Post-break: keep the seated loop. If the break ended while she was leaving, restart the desk.
                if entered && leaving { leaving = false; return seatedCue() }
                return nil
            }
            let lean = clipTime > Self.leanLoop.lowerBound
            if entered || (lean && !leanLabelSent) {
                if lean { leanLabelSent = true }
                return DemoCue(seek: nil, loop: Self.leanLoop,
                               label: lean ? "stock clip \u{00B7} leaning-in section looped to stand in for minutes"
                                           : "stock clip (Pexels 7279471) used as the camera feed")
            }
            return nil
        }
    }

    private func seatedCue() -> DemoCue {
        DemoCue(seek: Self.calibrationStart, loop: Self.seatedLoop, label: "stock clip restarted \u{00B7} back at the desk")
    }
}
