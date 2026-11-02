import Testing
@testable import UnturtleCore

@Suite struct DriftDetectorTests {
    @Test func notDriftingAt89DriftingAt90() {
        let d89 = fed(0.5, ticks: 89)
        #expect(d89.drifting == false)
        #expect(d89.state == .ok)
        let d90 = fed(0.5, ticks: 1, from: d89)
        #expect(d90.drifting)
        #expect(d90.state == .drift)
    }

    @Test func accumulationDecaysAtHalfRate() {
        var d = fed(0.5, ticks: 50)
        #expect(d.acc == 50)
        d = fed(0.0, ticks: 20, from: d)
        #expect(d.acc == 40)
    }

    @Test func hysteresisKeepsDriftingUntilTwentySecondsBelowSix() {
        var d = fed(0.5, ticks: 100)
        #expect(d.drifting)
        d = fed(0.09, ticks: 200, from: d)       // d settles near 0.09: above 0.06, below the trigger
        #expect(abs(d.d - 0.09) < 0.001)
        #expect(d.drifting)
        d = fed(0.0, ticks: 19, from: d)
        #expect(d.drifting)
        d = fed(0.0, ticks: 1, from: d)
        #expect(d.drifting == false)
        #expect(d.acc == 0)
        #expect(d.state == .ok)
    }

    @Test func unsureBecomesAwayAfter25Seconds() {
        let u = fed(nil, ticks: 25)
        #expect(u.state == .unsure)
        #expect(u.conf == 0)
        #expect(fed(nil, ticks: 1, from: u).state == .away)
        // A low-confidence or implausible frame is also "not ok".
        var d = DriftDetector(baseline: testBase, gates: .mediaPipe)
        d.update(feat(0.5, vis: 0.6), dtSim: 1, dtReal: 1)
        #expect(d.state == .unsure)
        d.update(feat(0.5, plausible: false), dtSim: 1, dtReal: 1)
        #expect(d.lost == 2)
    }

    @Test func stoodLatchesWhenShouldersRise() {
        var d = DriftDetector(baseline: testBase, gates: .mediaPipe)
        d.update(feat(0, shY: 0.65), dtSim: 1, dtReal: 1)
        #expect(d.stood == false)
        d.update(feat(0, vis: 0.4, shY: 0.5), dtSim: 1, dtReal: 1)   // vis not > 0.5
        #expect(d.stood == false)
        d.update(feat(0, vis: 0.55, shY: 0.5), dtSim: 1, dtReal: 1)
        #expect(d.stood)
        d.update(feat(0), dtSim: 1, dtReal: 1)
        #expect(d.stood)
    }

    @Test func falseAlertRaisesTriggerAndCapsAtThirty() {
        var d = fed(0.5, ticks: 100)
        d.markFalseAlert()
        #expect(abs(d.trigger - 0.14) < 1e-12)
        #expect(d.drifting == false)
        #expect(d.acc == 0)
        for _ in 0..<20 { d.markFalseAlert() }
        #expect(d.trigger == 0.3)
    }
}
