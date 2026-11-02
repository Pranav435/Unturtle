import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct SessionTests {
    private let low = me.with { $0.headDrop = 0.18 }

    @Test func startsInConsentAndTicksNothing() {
        var s = Session(config: Rig.config())
        #expect(s.mode == .consent)
        #expect(s.tick(dtReal: 0.03) == [])
        #expect(s.sim == 0)
    }

    @Test func calibrationSpeaksEachStepThenMonitors() {
        var r = Rig()
        let fx = r.calibrate()
        let steps = fx.compactMap { if case .calibrationStep(let s) = $0 { s } else { nil } }
        #expect(steps == [.comfortable, .getReady, .slouch, .done])
        #expect(r.s.mode == .monitoring)
        #expect(fx.has(.backgroundReference))
        #expect(fx.contains { if case .persist = $0 { true } else { false } })
        // Slouch was a 25% head drop: the Line sits halfway.
        #expect(abs(r.s.detector!.line(.headDrop) - 0.125) < 0.01)
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Lines from your slouch: head drop 1") })
    }

    @Test func nobodyInViewFailsCalibrationAndStartsOver() {
        var r = Rig()
        _ = r.perform(.consent)
        let fx = r.run(34, nil)
        #expect(fx.has(.toast("Couldn't see you clearly. Try more light or move the Mac back.")))
        #expect(r.s.mode == .calibrating)
    }

    @Test func slouchNudgesThenSittingUpSaysBack() {
        var r = Rig()
        r.calibrate()
        var fx = r.run(30, low)
        #expect(fx.prompts.first == 1)
        #expect(fx.postures.first == .headDrop)
        fx = r.run(5, me)
        #expect(fx.has(.backToBaseline))
        #expect(r.s.shownLevel == 0)
        #expect(r.s.stats.corrected == 1)
        #expect(fx.contains { if case .event(let e) = $0 { e.action == .corrected } else { false } })
    }

    @Test func notSlouchingLoosensThatLineAndSaves() {
        var r = Rig()
        r.calibrate()
        r.run(30, low)
        let fx = r.perform(.falseAlert)
        #expect(r.s.detector!.loosening == [.headDrop])
        #expect(fx.contains { if case .persist(_, let l) = $0 { l == [.headDrop] } else { false } })
        #expect(r.s.policy.log.last!.text.contains("head drop line loosened from 1"))
        #expect(r.s.stats.wrong == 1)
        _ = r.perform(.undoLoosening)
        #expect(r.s.detector!.loosening.isEmpty)
    }

    @Test func cameraMovedAsksToRebaselineAndKeepsTheLines() {
        var r = Rig()
        r.calibrate()
        let lines = r.s.detector!.base.lines
        r.run(20, me)
        let moved = me.with { $0.shY = 0.84 }
        let fx = r.run(16, [moved], shift: 0.08)
        #expect(fx.has(.scenePrompt(.moved)))
        #expect(r.s.promptsHeld)
        let re = r.perform(.rebaseline)
        #expect(re.has(.scenePrompt(nil)))
        #expect(r.s.calibrator.kind == .rebaseline)
        r.run(11, moved)
        #expect(r.s.mode == .monitoring)
        #expect(r.s.detector!.base.lines == lines)
        #expect(abs(r.s.detector!.base.refs.shY - 0.84) < 0.01)
    }

    @Test func itsFineKeepsTheBaselineAndTakesANewReference() {
        var r = Rig()
        r.calibrate()
        r.run(16, [me], shift: 0.08)
        let fx = r.perform(.keepBaseline)
        #expect(fx == [.scenePrompt(nil), .backgroundReference])
        #expect(!r.s.promptsHeld)
    }

    @Test func aSavedBaselineIsCheckedAtLaunch() {
        let saved = calibrated()
        var same = Rig(Rig.config(saved: saved))
        _ = same.perform(.consent)
        #expect(same.s.mode == .monitoring)
        do { let ok = same.run(6, me).has(.backgroundReference); #expect(ok) }

        var moved = Rig(Rig.config(saved: saved))
        _ = moved.perform(.consent)
        do { let ok = moved.run(6, me.with { $0.shY = 0.95; $0.x = 0.7 }).has(.scenePrompt(.looksDifferent)); #expect(ok) }
    }

    @Test func someoneNearHoldsPromptsUnlessTurnedOff() {
        let colleague = SyntheticPerson().with { $0.x = 0.85; $0.faceH = 0.24; $0.shY = 0.7 }
        var r = Rig()
        r.calibrate()
        var fx = r.run(20, [me, colleague])
        #expect(fx.has(.someoneNear(true)))
        fx = r.run(60, [low, colleague])
        #expect(fx.prompts.isEmpty)
        fx = r.run(10, [low])
        #expect(fx.has(.someoneNear(false)))
        #expect(fx.prompts.first == 1)

        var off = Rig()
        off.calibrate()
        _ = off.perform(.setHoldWhenSomeoneNear(false))
        off.run(20, [me, colleague])
        do { let ok = off.run(30, [low, colleague]).prompts.first == 1; #expect(ok) }
    }

    @Test func someoneElseInTheSeatPausesMeasuring() {
        var r = Rig()
        r.calibrate()
        r.run(5, me)
        r.run(15, nil)
        let other = SyntheticPerson().with { $0.build = 2.5; $0.faceH = 0.19; $0.headDrop = 0.3 }
        let fx = r.run(60, other)
        #expect(fx.has(.someoneElse(true)))
        #expect(r.s.detector!.state == .someoneElse)
        #expect(fx.prompts.isEmpty)
    }

    @Test func breakFlowFreshensEnduranceAndLearns() {
        var r = Rig()
        r.calibrate()
        r.run(10, me)
        // Two dismissals, then the Break suggestion.
        for _ in 0..<2 {
            r.run(30, low)
            _ = r.perform(.dismissNudge)
            r.run(301, me)
        }
        r.run(30, low)
        #expect(r.s.shownLevel == 3)
        _ = r.perform(.startBreak)
        #expect(r.s.mode == .breaking)
        r.run(30, nil)
        r.run(5, me)
        #expect(r.s.breakTracker!.back)
        let fx = r.perform(.endBreak(took: true))
        #expect(fx.has(.toast("Nice. Back to it.")))
        #expect(r.s.mode == .monitoring)
        #expect(r.s.endurance.timing && r.s.endurance.since == 0)
        r.run(5, me)
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Back after the break and sitting easy") })
    }

    @Test func theFirstDriftAfterAFreshStartIsAHold() {
        var r = Rig()
        r.calibrate()
        r.run(60, me)
        let fx = r.run(30, low)
        #expect(fx.contains { if case .persistHolds(let h) = $0 { h.count == 1 && h[0] > 60 } else { false } })
    }

    @Test func meetingModeHoldsAndPauseStops() {
        var r = Rig()
        r.calibrate()
        r.run(30, low)
        do { let ok = r.perform(.toggleMeeting) == [.hidePrompts]; #expect(ok) }
        #expect(r.s.shownLevel == 0)
        do { let ok = r.run(60, low).prompts.isEmpty; #expect(ok) }
        _ = r.perform(.toggleMeeting)
        _ = r.perform(.togglePause)
        #expect(r.s.mode == .paused)
        let sim = r.s.sim
        do { let ok = r.run(5, low) == []; #expect(ok) }
        #expect(r.s.sim == sim)
        _ = r.perform(.togglePause)
        #expect(r.s.mode == .monitoring)
    }

    @Test func staleButtonsDoNothing() {
        var r = Rig()
        r.calibrate()
        do { let ok = r.perform(.dismissNudge) == []; #expect(ok) }
        do { let ok = r.perform(.startBreak) == []; #expect(ok) }
        do { let ok = r.perform(.keepBaseline) == []; #expect(ok) }
    }

    @Test func idleKeepsTheRealClockAndHoldsTheLadder() {
        var c = Rig.config()
        c.clock = SimClock(demo: false)
        var s = Session(config: c)
        s.idle(seconds: 100)
        #expect(s.sim == 100)
        var d = Session(config: Rig.config())
        d.idle(seconds: 100)
        #expect(d.sim == 0)
    }
}
