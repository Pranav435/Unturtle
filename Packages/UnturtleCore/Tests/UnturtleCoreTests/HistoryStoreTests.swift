import Foundation
import Testing
@testable import UnturtleCore

@Suite struct HistoryStoreTests {
    private func tmp() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("unturtle-\(UUID().uuidString)/nested/events.json")
    }
    private let e = EventSummary(bucket: "10:45", level: 3, action: .confirmedByYou)
    private let today = "2026-11-02"

    private func record(_ day: String) -> DayRecord {
        var r = DayRecord(day: day, events: [e], segments: [DaySegment(kind: .sitting, start: 100, end: 400)],
                          sittingToday: 300, longestSit: 300)
        r.stats.breaks = 1
        return r
    }

    @Test func disabledWritesNothingAndKeepsNothing() {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: false, today: today)
        s.add(e)
        s.save(record(today))
        #expect(s.events.isEmpty && s.record == nil)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
    }

    @Test func enabledPersistsAndReloadsTodaysRecord() throws {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: true, today: today)
        s.add(e)
        s.add(EventSummary(bucket: "10:50", level: 1, action: .markedWrong))
        let raw = try String(contentsOf: url, encoding: .utf8)
        #expect(raw.contains("\"marked wrong\"") && raw.contains("\"confirmed by you\""))
        let again = HistoryStore(fileURL: url, enabled: true, today: today)
        #expect(again.record == s.record)
        #expect(again.events.count == 2)
    }

    @Test func saveKeepsTheWholeDay() {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: true, today: today)
        s.save(record(today))
        let again = HistoryStore(fileURL: url, enabled: true, today: today)
        #expect(again.record == record(today))
        #expect(again.record?.segments.count == 1 && again.record?.sittingToday == 300 && again.record?.stats.breaks == 1)
    }

    @Test func aRecordFromAnotherDayIsDiscardedOnLoad() {
        let url = tmp()
        var yesterday = HistoryStore(fileURL: url, enabled: true, today: "2026-11-01")
        yesterday.save(record("2026-11-01"))
        let s = HistoryStore(fileURL: url, enabled: true, today: today)
        #expect(s.record == nil && s.events.isEmpty)
    }

    @Test func anOldEventsArrayFileIsIgnored() throws {
        let url = tmp()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode([e]).write(to: url)
        #expect(HistoryStore(fileURL: url, enabled: true, today: today).record == nil)
    }

    @Test func deleteAllRemovesFileAndClearsMemory() {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: true, today: today)
        s.add(e)
        #expect(FileManager.default.fileExists(atPath: url.path))
        s.deleteAll()
        #expect(s.events.isEmpty && s.record == nil)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
    }

    @Test func defaultURLIsUnderApplicationSupport() {
        let u = HistoryStore.defaultURL()
        #expect(u.path.hasSuffix("Application Support/Unturtle/events.json"))
    }

    @Test func oldEventJSONStillDecodesAndNewFieldsRoundTrip() throws {
        let old = #"{"bucket":"10:45","level":4,"action":"confirmed by you"}"#.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(EventSummary.self, from: old)
        #expect(decoded.matched == nil && decoded.total == nil)
        let fresh = EventSummary(bucket: "11:00", level: 4, action: .confirmedByYou, matched: 4, total: 5)
        #expect(try JSONDecoder().decode(EventSummary.self, from: JSONEncoder().encode(fresh)) == fresh)
        #expect(EventSummary.Action.longSitInvite.rawValue == "long sit invite")
    }

    @Test func bucketsAreFiveMinuteFloors() {
        let demo = SimClock(demo: true)
        #expect(demo.bucket(0) == "10:40")
        #expect(demo.bucket(299) == "10:40")
        #expect(demo.bucket(300) == "10:45")
        #expect(demo.bucket(1234) == "11:00")
        #expect(demo.label(1234) == "11:00")
        #expect(demo.label(86400 + 60) == "10:41")
        #expect(SimClock.demoLabel(3600 * 14) == "0:40")
        #expect(SimClock.demoLabel(-5) == "10:39")

        let utc = TimeZone(identifier: "UTC")!
        let start = Date(timeIntervalSince1970: 9 * 3600 + 3 * 60 + 30)   // 09:03:30 UTC
        let real = SimClock(demo: false, startWall: start, timeZone: utc)
        #expect(real.label(0) == "09:03")
        #expect(real.label(60 * 60) == "10:03")
        #expect(real.bucket(0) == "09:00")
        #expect(real.bucket(150) == "09:05")      // 09:06:00 floors to 09:05
        let ist = SimClock(demo: false, startWall: start, timeZone: TimeZone(identifier: "Asia/Kolkata")!)
        #expect(ist.label(0) == "14:33")
        #expect(ist.bucket(0) == "14:30")
    }

    @Test func secondsOfDayAndDayKey() {
        let demo = SimClock(demo: true)
        #expect(demo.secondsOfDay(0) == 10 * 3600 + 40 * 60)
        #expect(demo.secondsOfDay(60) == 10 * 3600 + 41 * 60)
        #expect(demo.secondsOfDay(14 * 3600) == 40 * 60)               // wraps past midnight
        #expect(demo.dayKey(0) == demo.dayKey(30 * 3600))              // one fixed demo day

        let utc = TimeZone(identifier: "UTC")!
        let start = Date(timeIntervalSince1970: 1_793_577_600 + 23 * 3600 + 59 * 60 + 30)   // 2026-11-02 23:59:30 UTC
        let real = SimClock(demo: false, startWall: start, timeZone: utc)
        #expect(real.dayKey(0) == "2026-11-02")
        #expect(real.dayKey(30) == "2026-11-03")
        #expect(real.secondsOfDay(0) == 23 * 3600 + 59 * 60 + 30)
        #expect(real.secondsOfDay(30) == 0)
        let ist = SimClock(demo: false, startWall: start, timeZone: TimeZone(identifier: "Asia/Kolkata")!)
        #expect(ist.dayKey(0) == "2026-11-03")
    }
}
