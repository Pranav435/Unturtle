import Foundation

// Phase 3 (DECISIONS 49, 51): how long you've sat. Off-seat time isn't sitting; 2 min off
// the seat in a row, or a confirmed Break, ends the current sit.

public enum Presence: Sendable, Equatable {
    /// Detector ok, drift or unsure, and not stood.
    case seated
    /// Away, or stood.
    case offSeat
    /// Someone else, paused, calibrating or the camera off: nothing is counted.
    case unknown
}

public struct SittingClock: Sendable, Equatable {
    public static let resetAfter = 120.0
    /// Seconds; Settings, 20–90 min, default 50.
    public var limit: Double
    /// The current sit, excluding off-seat time.
    public private(set) var current: Double = 0
    public private(set) var today: Double
    public private(set) var longest: Double
    /// Seconds off the seat in a row.
    public private(set) var offSeatFor: Double = 0

    public var due: Bool { current >= limit }

    public init(limit: Double = 50 * 60, today: Double = 0, longest: Double = 0) {
        self.limit = limit; self.today = today; self.longest = longest
    }

    public mutating func advance(dtSim: Double, presence: Presence) {
        switch presence {
        case .seated:
            offSeatFor = 0
            current += dtSim
            today += dtSim
            longest = max(longest, current)
        case .offSeat:
            offSeatFor += dtSim
            if offSeatFor >= Self.resetAfter { current = 0 }
        case .unknown:
            break
        }
    }

    public mutating func breakTaken() {
        current = 0
        offSeatFor = 0
    }

    /// Today's totals start over; a sit in progress (across midnight, or through Delete my history) goes on.
    public mutating func newDay() {
        today = 0; longest = 0
    }
}
