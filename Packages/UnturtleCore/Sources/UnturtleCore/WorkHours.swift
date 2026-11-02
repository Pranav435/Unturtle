import Foundation

// Phase 3 (DECISION 50): outside work hours the camera is off. STUB: track A2 implements.

public struct WorkHours: Codable, Sendable, Equatable {
    public var enabled = false
    /// Calendar weekdays, 1 = Sunday.
    public var weekdays: Set<Int> = [2, 3, 4, 5, 6]
    /// Minutes after midnight.
    public var start = 9 * 60
    public var end = 18 * 60

    public init() {}

    /// Always true when disabled. An end before the start spans midnight.
    public func isWorking(_ date: Date, calendar: Calendar = .current) -> Bool { true }
}
