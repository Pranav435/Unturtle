import Foundation

// DECISIONS 26: how long the user's posture usually holds after a fresh start
// (monitoring starting, or a confirmed Break). After 3 holds, a Break suggestion
// comes 3 minutes before the median hold, never before 10 minutes.

public struct Endurance: Sendable, Equatable {
    public static let keep = 7
    public static let minHolds = 3
    public static let lead = 3 * 60.0
    public static let earliest = 10 * 60.0

    /// Sim seconds from a fresh start to the first drift, oldest first.
    public private(set) var holds: [Double]
    /// Measured sim seconds since the last fresh start.
    public private(set) var since: Double = 0
    /// True until the first drift after a fresh start ends the hold.
    public private(set) var timing = false

    public init(holds: [Double] = []) {
        self.holds = Array(holds.suffix(Self.keep))
    }

    /// The median hold, once there are enough of them.
    public var typical: Double? { holds.count >= Self.minHolds ? median(holds) : nil }

    /// Whether a Break suggestion is due now.
    public var due: Bool { typical.map { since >= max(Self.earliest, $0 - Self.lead) } ?? false }

    public mutating func fresh() {
        since = 0
        timing = true
    }

    /// `measuring`: the user is seen (ok or drift). Returns true when a hold was just recorded.
    public mutating func advance(dtSim: Double, measuring: Bool, drifting: Bool) -> Bool {
        if measuring { since += dtSim }
        guard timing && drifting else { return false }
        timing = false
        holds.append(since)
        if holds.count > Self.keep { holds.removeFirst(holds.count - Self.keep) }
        return true
    }
}
