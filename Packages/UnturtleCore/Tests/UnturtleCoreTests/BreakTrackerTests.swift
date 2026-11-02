import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct BreakTrackerTests {
    @Test func signalOrderStoodAwayBack() {
        var t = BreakTracker()
        #expect(t.title == "Break")
        #expect(t.countdown == "2:00")
        var d = calm()
        feed(&d, me.with { $0.shY = 0.6 }, seconds: 0.1)
        var sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.stood])
        #expect(t.countdown == "1:59")
        feed(&d, nil, seconds: 26)
        sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.away])
        feed(&d, me, seconds: 0.1)
        sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.back])
        #expect(t.title == "Welcome back. Take one?")
        sig = t.tick(detector: d, dtSim: 1); #expect(sig == [])
    }

    @Test func backOnlyCountsAfterAway() {
        var t = BreakTracker()
        let sig = t.tick(detector: calm(), dtSim: 1); #expect(sig == [])
        #expect(t.back == false)
        #expect(t.title == "Break")
        #expect(Array(BreakTracker.Signal.allCases) == [.stood, .away, .back])
    }

    @Test func countdownFloorsAtZeroAndNeverConfirmsOnItsOwn() {
        var t = BreakTracker()
        let d = calm()
        for _ in 0..<500 { _ = t.tick(detector: d, dtSim: 1) }
        #expect(t.left == 0)
        #expect(t.countdown == "0:00")
        #expect(t.title == "Break")
    }
}
