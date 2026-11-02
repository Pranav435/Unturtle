import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct BaselineCalibratorTests {
    @Test func stepsAreComfortableGetReadySlouchDone() {
        var c = BaselineCalibrator()
        var steps: [BaselineCalibrator.Step] = []
        for _ in 0..<340 { if let s = c.add(geometry(me), dtSim: 0.1) { steps.append(s) } }
        #expect(steps == [.getReady, .slouch, .done])
        #expect(c.total == 33)
    }

    @Test func tooFewSteadySamplesFails() {
        var c = BaselineCalibrator()
        for i in 0..<330 { _ = c.add(i < 9 ? geometry(me) : nil, dtSim: 0.1) }
        #expect(c.baseline() == nil)
    }

    @Test func handNearFaceAndRaisedArmsDontCount() {
        var c = BaselineCalibrator()
        for _ in 0..<200 { _ = c.add(geometry(me.with { $0.wristNearFace = true }), dtSim: 0.1) }
        #expect(c.steady == 0)
    }

    @Test func baselineIsTheComfortablePosture() {
        let b = testBase
        #expect(abs(b.refs.shY - me.shY) < 1e-9)
        #expect(abs(b.refs.faceH! - me.faceH) < 1e-9)
        #expect(abs(b.faceRatio! - 1 / me.build) < 1e-9)
        #expect(abs(b.refs.headNose! - 1.15) < 1e-9)   // nose 1.15 face heights above the shoulders
        #expect(b.refs.headEar[.both] != nil)
    }

    @Test func aClearSlouchPlacesTheLineHalfwayToIt() {
        let b = calibrated(slouch: me.with { $0.headDrop = 0.3 })
        #expect(abs(b.line(.headDrop) - 0.15) < 1e-9)
        #expect(b.line(.leanIn) == Posture.leanIn.defaultLine)   // the slouch didn't move it
    }

    @Test func aSlouchJustPastTheFloorStillCrossesTheLine() {
        // 0.10 is past 1.25 × the 7% floor, so the Line is the floor, below the slouch.
        let b = calibrated(slouch: me.with { $0.headDrop = 0.10 })
        #expect(b.line(.headDrop) == Posture.headDrop.minLine)
    }

    @Test func linesStayWithinTheirLimits() {
        let b = calibrated(slouch: me.with { $0.headDrop = 0.95; $0.sideLean = 60 })
        #expect(b.line(.headDrop) == Posture.headDrop.maxLine)
        #expect(b.line(.sideLean) == Posture.sideLean.maxLine)
    }

    @Test func aWobblyCalibrationLoosensTheFloor() {
        let calm = (0..<200).map { Double($0 % 2 == 0 ? 0.05 : -0.05) }
        #expect(BaselineCalibrator.line(.headDrop, calm: calm, slouch: []) > 0.2)
        #expect(BaselineCalibrator.line(.headDrop, calm: Array(repeating: 0, count: 200), slouch: []) == 0.12)
    }

    @Test func rebaselineIsTenSecondsAndKeepsTheLines() {
        let old = calibrated(slouch: me.with { $0.headDrop = 0.3 })
        var c = BaselineCalibrator(kind: .rebaseline)
        var steps: [BaselineCalibrator.Step] = []
        let moved = me.with { $0.shY = 0.86 }
        for _ in 0..<101 { if let s = c.add(geometry(moved), dtSim: 0.1) { steps.append(s) } }
        #expect(steps == [.done])
        let b = c.baseline(previous: old)!
        #expect(b.lines == old.lines)
        #expect(abs(b.refs.shY - 0.86) < 1e-9)
        #expect(b.calibrated == b.refs)
    }
}
