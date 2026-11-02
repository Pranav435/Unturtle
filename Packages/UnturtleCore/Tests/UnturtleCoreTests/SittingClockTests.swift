import Testing
@testable import UnturtleCore

@Suite struct SittingClockTests {
    private func sit(_ c: inout SittingClock, _ seconds: Int, _ p: Presence = .seated) {
        for _ in 0..<seconds { c.advance(dtSim: 1, presence: p) }
    }

    @Test func seatedTimeCountsTowardTheCurrentSitTodayAndLongest() {
        var c = SittingClock()
        sit(&c, 90)
        #expect(c.current == 90 && c.today == 90 && c.longest == 90)
    }

    @Test func unknownCountsNothing() {
        var c = SittingClock()
        sit(&c, 30)
        sit(&c, 600, .unknown)
        #expect(c.current == 30 && c.today == 30)
    }

    @Test func offSeatTimeIsNotSittingAndAShortAbsenceKeepsTheSit() {
        var c = SittingClock()
        sit(&c, 300)
        sit(&c, 119, .offSeat)
        #expect(c.current == 300 && c.today == 300)
        sit(&c, 10)
        #expect(c.current == 310 && c.offSeatFor == 0)
    }

    @Test func twoMinutesOffTheSeatEndsTheSitButKeepsTodayAndLongest() {
        var c = SittingClock()
        sit(&c, 300)
        sit(&c, 120, .offSeat)
        #expect(c.current == 0)
        #expect(c.today == 300 && c.longest == 300)
        sit(&c, 60)
        #expect(c.current == 60 && c.longest == 300)
    }

    @Test func longestUpdatesLiveAndKeepsTheBestSit() {
        var c = SittingClock()
        sit(&c, 100)
        sit(&c, 130, .offSeat)
        sit(&c, 40)
        #expect(c.longest == 100)
        sit(&c, 70)
        #expect(c.longest == 110)
    }

    @Test func aConfirmedBreakEndsTheSit() {
        var c = SittingClock()
        sit(&c, 500)
        c.breakTaken()
        #expect(c.current == 0 && c.today == 500 && c.longest == 500)
    }

    @Test func dueAtTheLimit() {
        var c = SittingClock(limit: 20 * 60)
        sit(&c, 20 * 60 - 1)
        #expect(!c.due)
        sit(&c, 1)
        #expect(c.due)
    }

    @Test func newDayResetsTodaysTotalsButKeepsTheSitInProgress() {
        var c = SittingClock(limit: 1800, today: 100, longest: 50)
        sit(&c, 10)
        c.newDay()
        #expect(c.current == 10 && c.today == 0 && c.longest == 0 && c.limit == 1800)
    }
}
