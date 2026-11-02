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
    /// Real seconds after "away" before the clip jumps back to the desk.
    public static let awayHold = 2.6

    public init() {}

    /// Call every tick. Returns a cue only when the clip should change.
    /// - Calibrating: seek 0.3, no loop, "stock clip (Pexels 7279471) used as the camera feed".
    /// - Monitoring before the first break: loop [11.2, 18.2] (no seek; it plays into it);
    ///   label "stock clip · leaning-in section looped to stand in for minutes" once clipTime > 11.2.
    /// - Break: seek 18.2, no loop, "stock clip · she stands up and leaves".
    /// - Break with detector away for 2.6 s real: seek 0.3, loop [0.3, 9.0], "stock clip restarted · back at the desk".
    /// - Monitoring after a break: keep the [0.3, 9.0] loop (no cue).
    public mutating func update(mode: SessionMode, detectorState: DetectorState?, clipTime: Double, dtReal: Double) -> DemoCue? {
        fatalError("Track A")
    }
}
