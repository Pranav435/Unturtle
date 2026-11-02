import Foundation
import Testing
@testable import UnturtleCore

@Suite struct HistoryStoreTests {
    private func tmp() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("unturtle-\(UUID().uuidString)/nested/events.json")
    }
    private let e = EventSummary(bucket: "10:45", level: 3, action: .confirmedByYou)

    @Test func disabledWritesNothingAndAppendsNothing() {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: false)
        s.add(e)
        #expect(s.events.isEmpty)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
    }

    @Test func enabledPersistsAndReloads() throws {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: true)
        s.add(e)
        s.add(EventSummary(bucket: "10:50", level: 1, action: .markedWrong))
        let raw = try String(contentsOf: url, encoding: .utf8)
        #expect(raw.contains("\"marked wrong\"") && raw.contains("\"confirmed by you\""))
        let again = HistoryStore(fileURL: url, enabled: true)
        #expect(again.events == s.events)
        #expect(again.events.count == 2)
    }

    @Test func deleteAllRemovesFileAndClearsMemory() {
        let url = tmp()
        var s = HistoryStore(fileURL: url, enabled: true)
        s.add(e)
        #expect(FileManager.default.fileExists(atPath: url.path))
        s.deleteAll()
        #expect(s.events.isEmpty)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
    }

    @Test func defaultURLIsUnderApplicationSupport() {
        let u = HistoryStore.defaultURL()
        #expect(u.path.hasSuffix("Application Support/Unturtle/events.json"))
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
}
