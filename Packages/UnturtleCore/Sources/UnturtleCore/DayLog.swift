import Foundation

// Phase 3 (DECISION 54): today's Day strip. STUB: track A2 implements coalescing.

public struct DaySegment: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case sitting, away, breakTime, call, off
    }

    public var kind: Kind
    /// Seconds since local midnight.
    public var start: Double
    public var end: Double

    public init(kind: Kind, start: Double, end: Double) {
        self.kind = kind; self.start = start; self.end = end
    }
}

public struct DayLog: Codable, Sendable, Equatable {
    public private(set) var segments: [DaySegment] = []

    public init(segments: [DaySegment] = []) {
        self.segments = segments
    }

    /// Coalesces same-kind neighbours; 60 s resolution.
    public mutating func record(_ kind: DaySegment.Kind, from: Double, to: Double) {}
}
