import Foundation
import Testing
@testable import UnturtleCore
import UnturtleReplay

// Phase 3 review fixes: pausing clears prompts and ends a Break; the day survives midnight and
// lunch the way people expect; Delete my history isn't undone; Later isn't stretched by the budget.

@Suite struct SessionPauseAndDayTests {
    private let slumped = me.with { $0.headDrop = 0.18 }

    @Test func pausingWithANudgeUpHidesIt() {
        var r = Rig()
        r.calibrate()
        _ = r.run(30, slumped)
        #expect(r.s.shownLevel == 1)
        let fx = r.perform(.togglePause)
        #expect(fx.has(.hidePrompts))
        #expect(r.s.shownLevel == 0)
        #expect(r.s.mode == .paused)
    }

    @Test func pausingDuringABreakEndsItAsSkippedAndResumesMonitoring() {
        var r = Rig()
        r.calibrate()
        _ = r.run(5, me)
        _ = r.perform(.takeBreakNow)
        #expect(r.s.mode == .breaking)
        let fx = r.perform(.togglePause)
        #expect(fx.contains { if case .event(let e) = $0 { e.action == .skipped && e.level == 4 } else { false } })
        #expect(r.s.guided == nil)
        #expect(r.s.mode == .paused)
        _ = r.perform(.togglePause)
        #expect(r.s.mode == .monitoring)
    }

    @Test func startingABreakLeavesTheFirstWatchToTheFirstTick() {
        var r = Rig()
        r.calibrate()
        _ = r.run(5, me)
        let fx = r.perform(.takeBreakNow)
        #expect(!fx.contains { if case .breakEvent = $0 { true } else { false } })
        let next = r.run(0.1, me)
        #expect(next.contains { if case .breakEvent(.watch(0)) = $0 { true } else { false } })
    }

    @Test func lockedAwayForTwoMinutesEndsTheSitButAPauseDoesNot() {
        var c = Rig.config()
        c.clock = SimClock(demo: false)
        var r = Rig(c)
        r.calibrate()
        _ = r.run(60, me)
        let sat = r.s.sitting.current
        #expect(sat > 50)
        r.s.idle(seconds: 30 * 60)
        #expect(r.s.sitting.current == sat)
        r.s.idle(seconds: 3 * 60, away: true)
        #expect(r.s.sitting.current == 0)
    }

    @Test func aNewDayKeepsTheSitInProgress() {
        var r = Rig()
        r.calibrate()
        _ = r.run(60, me)
        let sat = r.s.sitting.current
        _ = r.perform(.newDay)
        #expect(r.s.sitting.current == sat)
        #expect(r.s.sitting.today == 0)
        #expect(r.s.stats == TodayStats())
    }

    @Test func clearingTodayEmptiesTheRecordButKeepsTheSit() {
        var r = Rig()
        r.calibrate()
        _ = r.run(30, slumped)
        _ = r.run(5, me)
        #expect(r.s.stats.prompts > 0)
        let sat = r.s.sitting.current
        let fx = r.perform(.clearToday)
        #expect(!fx.contains { if case .persistDay = $0 { true } else { false } })
        #expect(r.s.stats == TodayStats())
        #expect(r.s.day.segments.isEmpty)
        #expect(r.s.dayRecord().events.isEmpty)
        #expect(r.s.sitting.today == 0)
        #expect(r.s.sitting.current == sat)
    }

    @Test func laterSnoozesTwentyMinutesNotTheThirtyMinuteBudget() {
        var c = Rig.config()
        c.sitLimit = 20
        var r = Rig(c)
        r.calibrate()
        var fx = r.run(21 * 60, me)
        #expect(fx.invites == [.longSit(minutes: 20)])
        _ = r.perform(.later)
        fx = r.run(19 * 60, me)
        #expect(fx.invites.isEmpty)
        fx = r.run(2 * 60, me)
        #expect(fx.invites.count == 1)
    }
}

@Suite struct HistoryStoreDayTests {
    @Test func aRecordFromAnotherDayIsDeletedOnLoad() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("unturtle-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let old = DayRecord(day: "2026-11-01")
        try JSONEncoder().encode(old).write(to: url)
        let store = HistoryStore(fileURL: url, enabled: false, today: "2026-11-02")
        #expect(store.record == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func savingANewDaysRecordMovesTheStoreToThatDay() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("unturtle-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var store = HistoryStore(fileURL: url, enabled: true, today: "2026-11-02")
        store.save(DayRecord(day: "2026-11-03"))
        store.deleteAll()
        store.add(EventSummary(bucket: "09:00", level: 1, action: .shown))
        #expect(store.record?.day == "2026-11-03")
    }
}
