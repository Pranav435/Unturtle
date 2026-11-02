import Testing
@testable import UnturtleCore

@Suite struct BaselineCalibratorTests {
    private func f(neck: Double = 0.8, vis: Double = 0.95) -> Features {
        Features(neck: neck, nose: 0.6, tilt: 2, sw: 0.3, shY: 0.7, vis: vis, plausible: true)
    }

    @Test func finishesAtTwentySimSeconds() {
        var c = BaselineCalibrator(gates: .mediaPipe)
        for _ in 0..<19 { let done = c.add(f(), dtSim: 1); #expect(done == false) }
        let last = c.add(f(), dtSim: 1)
        #expect(last)
        #expect(c.steady == 20)
    }

    @Test func nilWithFewerThanTenSteadySamples() {
        var c = BaselineCalibrator(gates: .mediaPipe)
        for i in 0..<20 { _ = c.add(i < 9 ? f() : nil, dtSim: 1) }
        #expect(c.steady == 9)
        #expect(c.baseline() == nil)
        _ = c.add(f(), dtSim: 1)
        #expect(c.baseline() != nil)
    }

    @Test func medianIsSortedFloorHalf() throws {
        var c = BaselineCalibrator(gates: .mediaPipe)
        for v in [3, 1, 11, 5, 9, 7, 2, 10, 4, 8, 6] { _ = c.add(f(neck: Double(v)), dtSim: 1) }
        #expect(try #require(c.baseline()).neck == 6)
        // Even count: sorted[floor(10/2)] = the upper middle.
        var e = BaselineCalibrator(gates: .mediaPipe)
        for v in 1...10 { _ = e.add(f(neck: Double(v)), dtSim: 1) }
        let b = try #require(e.baseline())
        #expect(b.neck == 6)
        #expect(b.n == 10)
        #expect(b.nose == 0.6 && b.tilt == 2 && b.shY == 0.7)
    }

    @Test func visibilityGateExcludesLowConfidenceFrames() {
        var vision = BaselineCalibrator(gates: .vision)
        _ = vision.add(f(vis: 0.4), dtSim: 1)   // not > 0.4
        _ = vision.add(f(vis: 0.41), dtSim: 1)
        #expect(vision.steady == 1)
        var mp = BaselineCalibrator(gates: .mediaPipe)
        _ = mp.add(f(vis: 0.5), dtSim: 1)
        _ = mp.add(Features(neck: 0.8, nose: 0.6, tilt: 0, sw: 0.3, shY: 0.7, vis: 0.95, plausible: false), dtSim: 1)
        #expect(mp.steady == 0)
        mp.reset()
        #expect(mp.t == 0)
    }
}
