import Foundation

// Phase 3 (DECISIONS 49, 51): how long you've sat. Off-seat time isn't sitting; 2 min off
// the seat in a row, or a confirmed Break, ends the current sit. STUB: track A2 implements.

public enum Presence: Sendable, Equatable {
    case seated, offSeat, unknown
}

public struct SittingClock: Sendable, Equatable {
    public static let resetAfter = 120.0
    /// Seconds; Settings, 20–90 min, default 50.
    public var limit: Double
    /// The current sit, excluding off-seat time.
    public private(set) var current: Double = 0
    public private(set) var today: Double
    public private(set) var longest: Double
    public private(set) var offSeatFor: Double = 0

    public var due: Bool { current >= limit }

    public init(limit: Double = 50 * 60, today: Double = 0, longest: Double = 0) {
        self.limit = limit; self.today = today; self.longest = longest
    }

    public mutating func advance(dtSim: Double, presence: Presence) {}
    public mutating func breakTaken() { current = 0 }
    public mutating func newDay() { current = 0; today = 0; longest = 0; offSeatFor = 0 }
}
