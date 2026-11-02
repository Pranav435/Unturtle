import Testing
@testable import UnturtleCore

@Suite struct SmoothingTests {
    @Test func medianDropsAOneFrameSpike() {
        var m = MedianFilter()
        let out = [1.0, 1, 1, 10, 1, 1].map { m($0) }
        #expect(out.max() == 1)
    }

    @Test func oneEuroHoldsStillInputAndFollowsAStep() {
        var f = OneEuroFilter(minCutoff: 0.6, beta: 4)
        for i in 0..<20 { #expect(f(0.5, at: Double(i) * 0.1) == 0.5) }
        var last = 0.5
        for i in 20..<60 { last = f(0.7, at: Double(i) * 0.1) }
        #expect(abs(last - 0.7) < 0.001)
    }

    @Test func oneEuroCutsJitterWhileStill() {
        var f = OneEuroFilter(minCutoff: 0.6, beta: 4)
        var outs: [Double] = []
        for i in 0..<100 { outs.append(f(0.5 + (i % 2 == 0 ? 0.004 : -0.004), at: Double(i) * 0.1)) }
        let tail = outs.suffix(50)
        #expect(tail.max()! - tail.min()! < 0.004)
    }

    @Test func oneEuroIgnoresARepeatedTimestamp() {
        var f = OneEuroFilter(minCutoff: 0.6, beta: 4)
        _ = f(1, at: 1)
        #expect(f(5, at: 1) == 1)
    }

    @Test func smoothedValueRestartsAfterASecondGap() {
        var v = SmoothedValue.position()
        for i in 0..<10 { v(0.2, at: Double(i) * 0.1) }
        #expect(v(0.9, at: 3) == 0.9)
    }
}
