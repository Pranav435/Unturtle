import Testing
@testable import UnturtleCore
import UnturtleReplay

/// Feeds `g` at 10 Hz for `seconds`; returns every event.
@discardableResult
private func feed(_ c: inout BaselineCalibrator, _ g: Geometry?, _ seconds: Double) -> [BaselineCalibrator.Event] {
    var out: [BaselineCalibrator.Event] = []
    for _ in 0..<Int((seconds * 10).rounded()) { out += c.add(g, dtSim: 0.1) }
    return out
}

private func steps(_ e: [BaselineCalibrator.Event]) -> [BaselineCalibrator.Step] {
    e.compactMap { if case .step(let s) = $0 { s } else { nil } }
}

private func issues(_ e: [BaselineCalibrator.Event]) -> [FramingIssue?] {
    e.compactMap { if case .issue(let i) = $0 { .some(i) } else { nil } }
}

/// The face seen, both shoulders not.
private func faceOnly(faceY: Double? = nil) -> Geometry {
    var g = geometry(me)
    g.sw = nil; g.shX = nil; g.shY = nil; g.tilt = nil
    if let faceY { g.faceY = faceY }
    return g
}

/// Through framing and the comfortable step on `me`.
private func comfortableDone() -> BaselineCalibrator {
    var c = BaselineCalibrator()
    feed(&c, geometry(me), 21.2)
    return c
}

@Suite struct BaselineCalibratorTests {
    @Test func stepsAreFramingComfortableGetReadySlouchDone() {
        var c = BaselineCalibrator()
        #expect(c.step == .framing)
        var e = feed(&c, geometry(me), 21.0)
        e += feed(&c, geometry(me), 6.0)
        e += feed(&c, geometry(me.with { $0.headDrop = 0.3 }), 10.2)
        #expect(steps(e) == [.comfortable, .getReady, .slouch, .done])
        #expect(c.total == 30)
        #expect(c.progress == 30)
    }

    @Test func framingWaitsForASecondSeenInARow() {
        var c = BaselineCalibrator()
        feed(&c, geometry(me), 0.7)
        feed(&c, nil, 0.3)
        #expect(c.step == .framing && c.counted == 0)
        #expect(steps(feed(&c, geometry(me), 1.0)) == [.comfortable])
    }

    @Test func theCountHoldsWhileTheUserIsntSeen() {
        var c = BaselineCalibrator()
        feed(&c, geometry(me), 6.0)                 // 1 s framing, 5 s counted
        let at = c.counted
        feed(&c, faceOnly(), 10)
        #expect(c.counted == at && c.step == .comfortable)
        feed(&c, geometry(me), 5)
        #expect(abs(c.counted - at - 5) < 1e-6)
    }

    @Test func handsUpDoesntCountAndSaysSo() {
        var c = BaselineCalibrator()
        let e = feed(&c, geometry(me.with { $0.wristNearFace = true }), 5)
        #expect(c.steady == 0 && c.step == .framing)
        #expect(issues(e) == [.handsUp])
    }

    @Test func anIssueIsSaidAfterASecondRepeatedAndClearedOnceCounting() {
        var c = BaselineCalibrator()
        feed(&c, geometry(me), 3)
        let first = feed(&c, faceOnly(faceY: 0.7), 0.9)
        #expect(issues(first).isEmpty)
        #expect(issues(feed(&c, faceOnly(faceY: 0.7), 0.2)) == [.shouldersLow])
        #expect(c.issue == .shouldersLow)
        // Said again after 8 s, not before.
        #expect(issues(feed(&c, faceOnly(faceY: 0.7), 7.5)).isEmpty)
        #expect(issues(feed(&c, faceOnly(faceY: 0.7), 1.0)) == [.shouldersLow])
        // Counting again clears it after half a second.
        #expect(issues(feed(&c, geometry(me), 0.4)).isEmpty)
        #expect(issues(feed(&c, geometry(me), 0.2)) == [nil])
        #expect(c.issue == nil)
    }

    @Test func aBlinkIsntReported() {
        var c = BaselineCalibrator()
        feed(&c, geometry(me), 3)
        var e: [BaselineCalibrator.Event] = []
        for _ in 0..<10 { e += feed(&c, nil, 0.5) + feed(&c, geometry(me), 0.5) }
        #expect(issues(e).isEmpty)
    }

    @Test func itGivesUpAfterAMinuteWithoutCounting() {
        var c = BaselineCalibrator()
        feed(&c, geometry(me), 5)
        #expect(!steps(feed(&c, nil, 59.8)).contains(.failed))
        #expect(steps(feed(&c, nil, 0.3)) == [.failed])
        #expect(c.failure == .notSeen)
        // Nothing more happens until the user tries again.
        #expect(feed(&c, geometry(me), 30).isEmpty)
    }

    @Test func halfwayAndThreeTwoOneFollowCountedTime() {
        var c = BaselineCalibrator()
        feed(&c, geometry(me), 1.0)
        let e = feed(&c, geometry(me), 20.0)
        let cues = e.compactMap { if case .cue(let q) = $0 { q } else { nil } }
        #expect(cues == [.halfway, .countdown(3), .countdown(2), .countdown(1)])
        #expect(steps(e) == [.getReady])
    }

    @Test func getReadyRunsOnTimeWhateverTheCameraSees() {
        var c = comfortableDone()
        #expect(c.step == .getReady)
        #expect(steps(feed(&c, nil, 6.0)) == [.slouch])
    }

    @Test func theSlouchStepCountsAFaceWithoutShoulders() {
        var c = comfortableDone()
        feed(&c, nil, 6.0)
        var close = faceOnly()
        close.faceH = me.faceH * 1.4
        #expect(steps(feed(&c, close, 10.1)) == [.done])
        #expect(c.slouchSeen.contains(.leanIn))
    }

    @Test func aClearSlouchSaysWhatMovedStrongestFirst() {
        var c = comfortableDone()
        feed(&c, nil, 6.0)
        feed(&c, geometry(me.with { $0.headDrop = 0.3; $0.sideLean = 12 }), 10.1)
        #expect(c.step == .done)
        #expect(c.slouchSeen.first == .headDrop)
        #expect(c.slouchSeen.contains(.sideLean))
        #expect(!c.slouchSeen.contains(.sink))
    }

    @Test func anUnclearSlouchIsOfferedOnceMore() {
        var c = comfortableDone()
        feed(&c, nil, 6.0)
        #expect(steps(feed(&c, geometry(me), 10.1)) == [.slouchUnclear])
        #expect(c.slouchSeen.isEmpty)
        #expect(feed(&c, geometry(me), 5).isEmpty)       // waits for the user
        #expect(steps(c.slouchAgain()) == [.getReady])
        feed(&c, nil, 6.0)
        // The retry moved nothing either: done with the default Lines, no third offer.
        #expect(steps(feed(&c, geometry(me), 10.1)) == [.done])
        #expect(c.baseline()!.line(.headDrop) == Posture.headDrop.defaultLine)
    }

    @Test func theRetryReplacesTheFirstSlouch() {
        var c = comfortableDone()
        feed(&c, nil, 6.0)
        feed(&c, geometry(me), 10.1)
        _ = c.slouchAgain()
        feed(&c, nil, 6.0)
        feed(&c, geometry(me.with { $0.headDrop = 0.3 }), 10.1)
        #expect(c.step == .done && c.slouchSeen == [.headDrop])
        #expect(abs(c.baseline()!.line(.headDrop) - 0.15) < 1e-9)
    }

    @Test func standardLinesFinishAnUnclearSlouch() {
        var c = comfortableDone()
        feed(&c, nil, 6.0)
        feed(&c, geometry(me), 10.1)
        #expect(steps(c.useStandardLines()) == [.done])
        #expect(c.slouchAgain().isEmpty)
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

    @Test func rebaselineIsFramingThenTenSecondsAndKeepsTheLines() {
        let old = calibrated(slouch: me.with { $0.headDrop = 0.3 })
        var c = BaselineCalibrator(kind: .rebaseline)
        let moved = me.with { $0.shY = 0.86 }
        #expect(steps(feed(&c, geometry(moved), 11.1)) == [.comfortable, .done])
        #expect(c.total == 10)
        let b = c.baseline(previous: old)!
        #expect(b.lines == old.lines)
        #expect(abs(b.refs.shY - 0.86) < 1e-9)
        #expect(b.calibrated == b.refs)
    }
}

@Suite struct FramingIssueTests {
    @Test func nobodyIsNotSeen() {
        #expect(FramingIssue.of(nil) == .notSeen)
        #expect(FramingIssue.of(Geometry()) == .notSeen)
    }

    @Test func handsComeFirst() {
        var g = faceOnly(faceY: 0.7)
        g.wristNearFace = true
        #expect(FramingIssue.of(g) == .handsUp)
    }

    @Test func offToTheSideNamesTheUsersOwnSide() {
        // The image isn't mirrored: someone at the small-x edge moves toward their own left.
        var g = faceOnly()
        g.faceX = 0.1 * g.aspect
        #expect(FramingIssue.of(g) == .moveLeft)
        g.faceX = 0.9 * g.aspect
        #expect(FramingIssue.of(g) == .moveRight)
    }

    @Test func aBigFaceIsTooClose() {
        var g = faceOnly()
        g.faceH = 0.5
        #expect(FramingIssue.of(g) == .tooClose)
    }

    @Test func shouldersBelowThePictureAreLowOtherwiseUnclear() {
        #expect(FramingIssue.of(faceOnly(faceY: 0.7)) == .shouldersLow)
        #expect(FramingIssue.of(faceOnly()) == .unclear)
    }
}
