import Foundation
import Testing
@testable import UnturtleCore

@Suite struct DayLogTests {
    @Test func sameKindNeighboursCoalesce() {
        var d = DayLog()
        d.record(.sitting, from: 100, to: 130)
        d.record(.sitting, from: 130, to: 160)
        #expect(d.segments == [DaySegment(kind: .sitting, start: 100, end: 160)])
    }

    @Test func gapsUpToAMinuteAreBridged() {
        var d = DayLog()
        d.record(.sitting, from: 0, to: 100)
        d.record(.sitting, from: 160, to: 200)
        #expect(d.segments.count == 1 && d.segments[0].end == 200)
        d.record(.sitting, from: 261, to: 300)
        #expect(d.segments.count == 2)
    }

    @Test func aDifferentKindStartsANewSegment() {
        var d = DayLog()
        d.record(.sitting, from: 0, to: 100)
        d.record(.away, from: 100, to: 200)
        d.record(.sitting, from: 200, to: 250)
        #expect(d.segments.map(\.kind) == [.sitting, .away, .sitting])
        #expect(d.segments[1] == DaySegment(kind: .away, start: 100, end: 200))
    }

    @Test func emptyAndBackwardsSpansAreIgnored() {
        var d = DayLog()
        d.record(.sitting, from: 10, to: 10)
        d.record(.sitting, from: 20, to: 10)
        #expect(d.segments.isEmpty)
    }

    @Test func codableRoundTrip() throws {
        var d = DayLog()
        d.record(.breakTime, from: 5, to: 50)
        let back = try JSONDecoder().decode(DayLog.self, from: JSONEncoder().encode(d))
        #expect(back == d)
    }
}
