import Foundation

// Phase 3 (DECISION 50): outside work hours the camera is off.

public struct WorkHours: Codable, Sendable, Equatable {
    public var enabled = false
    /// Calendar weekdays, 1 = Sunday.
    public var weekdays: Set<Int> = [2, 3, 4, 5, 6]
    /// Minutes after midnight.
    public var start = 9 * 60
    public var end = 18 * 60

    public init() {}

    /// Always true when disabled. An end before the start spans midnight.
    public func isWorking(_ date: Date, calendar: Calendar = .current) -> Bool {
        guard enabled else { return true }
        let c = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        let day = c.weekday ?? 1, minute = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        if start == end { return weekdays.contains(day) }
        if start < end { return weekdays.contains(day) && minute >= start && minute < end }
        // Overnight: the evening belongs to the day it starts, the small hours to the day before.
        if minute >= start { return weekdays.contains(day) }
        return minute < end && weekdays.contains(day == 1 ? 7 : day - 1)
    }
}
