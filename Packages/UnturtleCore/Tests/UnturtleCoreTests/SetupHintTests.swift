import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct SetupHintTests {
    @Test func aComfortablePoseNeedsNoHint() {
        #expect(SetupHint.from(testBase) == nil)
    }

    @Test func facingWellDownMeansScreenLow() {
        #expect(SetupHint.from(calibrated(me.with { $0.pitch = 20 })) == .screenLow)
    }

    @Test func noseInTheBottomFortyPercentMeansScreenLow() {
        #expect(SetupHint.from(calibrated(me.with { $0.shY = 0.95 })) == .screenLow)
    }

    @Test func aBigFaceMeansSittingClose() {
        #expect(SetupHint.from(calibrated(me.with { $0.faceH = 0.44; $0.shY = 0.9 })) == .sittingClose)
    }

    @Test func screenLowWinsWhenBothApply() {
        #expect(SetupHint.from(calibrated(me.with { $0.faceH = 0.44; $0.pitch = 20 })) == .screenLow)
    }
}
