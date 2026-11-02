import Testing
@testable import UnturtleCore
import UnturtleReplay

/// One test per finding from the Phase 2 review (BUILD_LOG, Notes).
@Suite struct RegressionTests {
    /// Geometry for `p` with both shoulders out of frame (leaning in close): face and nose only.
    private func faceOnly(_ p: SyntheticPerson) -> Geometry {
        var rng = SeededRandom(seed: 0)
        var lm = p.landmarks(using: &rng)
        lm[.leftShoulder].confidence = 0
        lm[.rightShoulder].confidence = 0
        var r = GeometryReader()
        return r.read(lm, face: p.face(using: &rng), aspect: p.aspect, dt: 0.1)
    }

    @Test func aGoodMomentWithoutShouldersDoesNotCrash() {
        var d = PostureDetector(baseline: testBase)
        for _ in 0..<30 { d.update(faceOnly(me), dtSim: 0.1) }
        let learned = d.learnGoodMoment()
        #expect(!learned)
    }

    @Test func clearingNeedsTheLeadPostureSeen() {
        var d = drifting()                                     // head drop
        for _ in 0..<50 { d.update(faceOnly(me), dtSim: 0.1) } // only Leaning in measurable, and calm
        #expect(d.drifting)
    }

    @Test func aPostureUnderItsLineIsNotPromptedAgainAfterItsQuiet() {
        var p = InterventionPolicy()
        let head = drifting()
        p.tick(now: 0, detector: head, held: false, dtSim: 1)
        p.respond(.dismissNudge, now: 1)
        var under = head
        feed(&under, me.with { $0.headDrop = 0.10 }, seconds: 30)   // 0.83 of the Line: still drifting, not triggered
        #expect(under.drifting && under.triggered.isEmpty)
        for t in 2...700 { p.tick(now: Double(t), detector: under, held: false, dtSim: 1) }
        #expect(p.level == 0)
    }

    @Test func notSlouchingEndsTheDrift() {
        var d = drifting()
        d.loosen(.headDrop)
        #expect(!d.drifting && d.lead == nil && d.state == .ok)
    }

    @Test func wakingDoesNotCountAsSittingUp() {
        var r = Rig()
        r.calibrate()
        r.run(30, me.with { $0.headDrop = 0.18 })
        #expect(r.s.shownLevel == 1)
        let fx = r.perform(.resetDetector)
        #expect(fx.contains(.hidePrompts))
        #expect(!r.run(2, me.with { $0.headDrop = 0.18 }).contains(.backToBaseline))
        #expect(r.s.stats.corrected == 0)
    }

    @Test func aFailedCalibrationDoesNotSayDone() {
        var r = Rig()
        _ = r.perform(.consent)
        let fx = r.run(34, nil)
        #expect(!fx.contains(.calibrationStep(.done)))
    }

    @Test func resumingAfterPauseTakesANewReference() {
        var r = Rig()
        r.calibrate()
        _ = r.perform(.togglePause)
        _ = r.perform(.togglePause)
        #expect(r.run(6, me).contains(.backgroundReference))
    }

    @Test func theCameraPromptCanBeAnsweredWhilePaused() {
        var r = Rig()
        r.calibrate()
        r.run(16, [me], shift: 0.08)
        #expect(r.s.scene.prompt == .moved)
        _ = r.perform(.togglePause)
        #expect(r.perform(.keepBaseline).contains(.scenePrompt(nil)))
    }

    @Test func meetingModeHoldsTheCameraPrompt() {
        var r = Rig()
        r.calibrate()
        _ = r.perform(.toggleMeeting)
        #expect(!r.run(20, [me], shift: 0.08).contains(.scenePrompt(.moved)))
        _ = r.perform(.toggleMeeting)
        #expect(r.run(16, [me], shift: 0.08).contains(.scenePrompt(.moved)))
    }

    @Test func recalibratingForgetsTheBreakLearningWindow() {
        var r = Rig()
        r.calibrate()
        _ = r.perform(.recalibrate)
        r.calibrate()
        r.run(5, me)
        #expect(!r.s.policy.log.contains { $0.text.hasPrefix("Back after the break") })
    }
}
