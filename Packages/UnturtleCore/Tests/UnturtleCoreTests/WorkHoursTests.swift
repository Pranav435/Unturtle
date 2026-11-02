import Foundation
import Testing
@testable import UnturtleCore

@Suite struct WorkHoursTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    /// 2026-11-02 is a Monday (weekday 2).
    private func date(day: Int, _ h: Int, _ m: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 11, day: day, hour: h, minute: m))!
    }

    @Test func disabledIsAlwaysWorking() {
        #expect(WorkHours().isWorking(date(day: 1, 3), calendar: cal))
    }

    @Test func daytimeSpanOnWeekdays() {
        var w = WorkHours(); w.enabled = true
        #expect(w.isWorking(date(day: 2, 9), calendar: cal))
        #expect(w.isWorking(date(day: 2, 17, 59), calendar: cal))
        #expect(!w.isWorking(date(day: 2, 8, 59), calendar: cal))
        #expect(!w.isWorking(date(day: 2, 18), calendar: cal))
        #expect(!w.isWorking(date(day: 1, 12), calendar: cal))     // Sunday
        #expect(!w.isWorking(date(day: 7, 12), calendar: cal))     // Saturday
    }

    @Test func overnightSpanBelongsToTheDayItStarted() {
        var w = WorkHours(); w.enabled = true
        w.start = 22 * 60; w.end = 6 * 60
        #expect(w.isWorking(date(day: 2, 23), calendar: cal))      // Monday night
        #expect(w.isWorking(date(day: 3, 2), calendar: cal))       // Tuesday small hours, started Monday
        #expect(!w.isWorking(date(day: 3, 12), calendar: cal))
        #expect(!w.isWorking(date(day: 7, 23), calendar: cal))     // Saturday night
        #expect(w.isWorking(date(day: 7, 2), calendar: cal))       // Saturday small hours, started Friday
        #expect(!w.isWorking(date(day: 8, 2), calendar: cal))      // Sunday small hours, started Saturday
    }
}
