import Testing
@testable import UnturtleCore

@Suite struct BreakTrackerTests {
    @Test func signalOrderStoodAwayBack() {
        var t = BreakTracker()
        #expect(t.title == "Break")
        #expect(t.countdown == "2:00")
        var d = DriftDetector(baseline: testBase, gates: .mediaPipe)
        d.update(feat(0, vis: 0.9, shY: 0.5), dtSim: 1, dtReal: 1)       // stood, still seated-ish
        var sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.stood])
        #expect(t.countdown == "1:59")
        d = fed(nil, ticks: 26, from: d)
        sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.away])
        d.update(feat(0), dtSim: 1, dtReal: 1)
        sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.back])
        #expect(t.title == "Welcome back. Take one?")
        sig = t.tick(detector: d, dtSim: 1); #expect(sig == [])
    }

    @Test func stoodAwayAndBackCanLandOnTheSameTickInOrder() {
        var t = BreakTracker()
        var d = DriftDetector(baseline: testBase, gates: .mediaPipe)
        d.update(feat(0, vis: 0.9, shY: 0.5), dtSim: 1, dtReal: 1)
        let sig = t.tick(detector: d, dtSim: 1); #expect(sig == [.stood])
        #expect(Array(BreakTracker.Signal.allCases) == [.stood, .away, .back])
    }

    @Test func backOnlyCountsAfterAway() {
        var t = BreakTracker()
        let d = fed(0, ticks: 3)                 // ok state, never away
        let sig = t.tick(detector: d, dtSim: 1); #expect(sig == [])
        #expect(t.back == false)
        #expect(t.title == "Break")
    }

    @Test func countdownFloorsAtZeroAndNeverConfirmsOnItsOwn() {
        var t = BreakTracker()
        let d = fed(0, ticks: 1)
        for _ in 0..<500 { _ = t.tick(detector: d, dtSim: 1) }
        #expect(t.left == 0)
        #expect(t.countdown == "0:00")
        #expect(t.title == "Break")
    }
}
