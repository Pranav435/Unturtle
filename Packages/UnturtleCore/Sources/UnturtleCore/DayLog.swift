import Foundation

// Phase 3 (DECISION 54): today's Day strip.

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
    public mutating func record(_ kind: DaySegment.Kind, from: Double, to: Double) {
        guard to > from else { return }
        if let last = segments.last {
            if last.kind == kind, from - last.end <= Self.resolution {
                segments[segments.count - 1].end = max(last.end, to)
                return
            }
            // A different kind never overlaps the one before it.
            let start = max(from, last.end)
            guard to > start else { return }
            segments.append(DaySegment(kind: kind, start: start, end: to))
            return
        }
        segments.append(DaySegment(kind: kind, start: from, end: to))
    }

    /// Same-kind segments closer than this join up.
    public static let resolution = 60.0
}
