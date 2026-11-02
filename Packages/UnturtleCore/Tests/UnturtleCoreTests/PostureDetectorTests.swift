import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct PostureDetectorTests {
    /// Seconds of `p` until the detector drifts (nil if it never does within `limit`).
    private func timeToDrift(_ p: SyntheticPerson, limit: Double = 60) -> Double? {
        var d = PostureDetector(baseline: testBase)
        var reader = GeometryReader()
        for i in 1...Int(limit * 10) {
            d.update(geometry(p, reader: &reader), dtSim: 0.1)
            if d.drifting { return Double(i) / 10 }
        }
        return nil
    }

    @Test func aPostureJustPastItsLineTakesFourteenOfTwentySeconds() {
        let t = timeToDrift(me.with { $0.headDrop = 0.15 })!   // 1.25 × the 12% Line
        #expect(abs(t - 14) < 0.2)
    }

    @Test func twicePastTheLineTakesUnderFiveSeconds() {
        let t = timeToDrift(me.with { $0.leanIn = 0.35 })!     // 2.3 × the 15% Line
        #expect(abs(t - 3.5) < 0.2)
    }

    @Test func underTheLineNeverDrifts() {
        #expect(timeToDrift(me.with { $0.headDrop = 0.10; $0.leanIn = 0.12; $0.sideLean = 6 }, limit: 300) == nil)
    }

    @Test func driftingNamesThePostureAndItsState() {
        let d = drifting(me.with { $0.sink = 0.7 })
        #expect(d.drifting && d.state == .drift)
        #expect(d.lead == .sink)
        #expect(d.triggered == [.sink])
        #expect(d.furthest?.posture == .sink)
    }

    @Test func frozenTimeCountsNothingAndResetsNothing() {
        var d = PostureDetector(baseline: testBase)
        let low = me.with { $0.headDrop = 0.15 }
        feed(&d, low, seconds: 10)
        feed(&d, low.with { $0.wristNearFace = true }, seconds: 30)   // drinking: frozen
        #expect(!d.drifting)
        #expect(d.state == .unsure && d.freeze == .handNearFace)
        feed(&d, low, seconds: 4.1)                                   // 14 counted seconds in all
        #expect(d.drifting)
    }

    @Test func threeCalmSecondsClearAndTheNextEpisodeStartsFresh() {
        var d = drifting()
        feed(&d, me, seconds: 2)
        #expect(d.drifting)
        feed(&d, me, seconds: 0.5)
        #expect(!d.drifting)
        #expect(d.state == .ok)
        // Old past-the-line time is gone: 10 more seconds aren't enough.
        feed(&d, me.with { $0.headDrop = 0.15 }, seconds: 10)
        #expect(!d.drifting)
    }

    @Test func unsureThenAwayAfterTwentyFiveSeconds() {
        var d = calm()
        feed(&d, nil, seconds: 24.9)
        #expect(d.state == .unsure)
        feed(&d, nil, seconds: 0.3)
        #expect(d.state == .away)
        feed(&d, me, seconds: 0.1)
        #expect(d.state == .ok)
    }

    @Test func someoneElseIsItsOwnState() {
        var d = calm()
        feed(&d, me.with { $0.headDrop = 0.4 }, seconds: 20, someoneElse: true)
        #expect(d.state == .someoneElse)
        #expect(!d.drifting)
    }

    @Test func stoodLatchesWhenShouldersRise() {
        var d = calm()
        feed(&d, me.with { $0.shY = 0.6 }, seconds: 0.1)
        #expect(d.stood)
    }

    @Test func looseningAddsAQuarterUpToDoubleAndUndoes() {
        var d = PostureDetector(baseline: testBase)
        let (from, to) = d.loosen(.headDrop)
        #expect(abs(from - 0.12) < 1e-12 && abs(to - 0.15) < 1e-12)
        for _ in 0..<6 { d.loosen(.headDrop) }
        #expect(abs(d.line(.headDrop) - 0.24) < 1e-12)
        #expect(d.line(.leanIn) == 0.15)                  // other Postures untouched
        d.loosen(.leanIn)
        let undone = d.undoLoosening()
        #expect(undone == .leanIn)
        d.resetLoosening()
        #expect(d.line(.headDrop) == 0.12)
    }

    @Test func aLoosenedLineStopsThatPostureOnly() {
        var d = PostureDetector(baseline: testBase, loosening: [.headDrop, .headDrop])   // 18%
        feed(&d, me.with { $0.headDrop = 0.15 }, seconds: 30)
        #expect(!d.drifting)
    }

    @Test func goodMomentsMoveTheBaselineATenthAndNoFurtherThanHalfALine() {
        var d = PostureDetector(baseline: testBase)
        let ref = testBase.refs.headNose!
        feed(&d, me.with { $0.headDrop = 0.05 }, seconds: 3)     // calm: under half the Line
        let learned = d.learnGoodMoment()
        #expect(learned)
        #expect(abs(d.base.refs.headNose! - (ref - 0.1 * 0.05 * ref)) < 1e-9)
        // A slow creep, each step calm against the moving reference, stops at half the 12% Line.
        for k in 1...300 {
            feed(&d, me.with { $0.headDrop = min(0.2, 0.001 * Double(k)) }, seconds: 3)
            d.learnGoodMoment()
        }
        #expect(abs(d.base.refs.headNose! - ref * (1 - 0.06)) < 1e-6)
        #expect(d.base.calibrated == testBase.calibrated)
    }

    @Test func noGoodMomentWithoutCalmSamples() {
        var d = drifting()
        let learned = d.learnGoodMoment()
        #expect(!learned)
    }
}
