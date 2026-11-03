import Foundation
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
        #expect(steps == [.framing, .comfortable, .getReady, .slouch, .done])
        #expect(r.s.mode == .monitoring)
        #expect(fx.has(.backgroundReference))
        #expect(fx.contains { if case .persist = $0 { true } else { false } })
        // Slouch was a 25% head drop: the Line sits halfway.
        #expect(abs(r.s.detector!.line(.headDrop) - 0.125) < 0.01)
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Lines from your slouch: head drop 1") })
    }

    @Test func nobodyInViewSaysSoThenStopsAfterAMinuteUntilTryAgain() {
        var r = Rig()
        _ = r.perform(.consent)
        var fx = r.run(5, nil)
        #expect(fx.has(.calibrationIssue(.notSeen)))
        fx = r.run(56, nil)
        #expect(fx.has(.calibrationStep(.failed)))
        #expect(r.s.mode == .calibrating && r.s.calibrator.failure == .notSeen)
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Couldn't see you clearly for a minute") })
        // It waits; Try again starts over.
        #expect(!r.run(30, me).contains { if case .calibrationStep = $0 { true } else { false } })
        #expect(r.perform(.retryCalibration).has(.calibrationStep(.framing)))
        r.run(3, me)
        #expect(r.s.calibrator.step == .comfortable)
    }

    @Test func calibrationSpeaksHalfwayAndTheCountdown() {
        var r = Rig()
        let fx = r.calibrate()
        let cues = fx.compactMap { if case .calibrationCue(let c) = $0 { c } else { nil } }
        // Comfortable, then slouch: each halfway, 3, 2, 1.
        #expect(cues == [.halfway, .countdown(3), .countdown(2), .countdown(1), .halfway, .countdown(3), .countdown(2), .countdown(1)])
    }

    @Test func anUnclearSlouchAsksThenRetriesOnce() {
        var r = Rig()
        var fx = r.s.perform(.consent)
        while r.s.mode == .calibrating && r.s.calibrator.step != .slouchUnclear { fx += r.run(0.5, me) }
        #expect(fx.has(.calibrationStep(.slouchUnclear)))
        #expect(r.perform(.slouchAgain).has(.calibrationStep(.getReady)))
        while r.s.mode == .calibrating { fx += r.run(0.5, r.s.calibrator.step == .slouch ? low : me) }
        #expect(r.s.mode == .monitoring)
        #expect(r.s.calibrator.slouchSeen == [.headDrop])
    }

    @Test func standardLinesFinishCalibration() {
        var r = Rig()
        _ = r.s.perform(.consent)
        while r.s.calibrator.step != .slouchUnclear { r.run(0.5, me) }
        let fx = r.perform(.useStandardLines)
        #expect(fx.has(.calibrationStep(.done)))
        #expect(r.s.mode == .monitoring)
        #expect(r.s.detector!.line(.headDrop) == Posture.headDrop.defaultLine)
    }

    @Test func keepMyOldBaselineLeavesARecalibration() {
        var r = Rig()
        r.calibrate()
        let old = r.s.detector!.base
        _ = r.perform(.recalibrate)
        r.run(4, me.with { $0.shY = 0.9 })
        #expect(r.s.mode == .calibrating)
        _ = r.perform(.cancelCalibration)
        #expect(r.s.mode == .monitoring)
        #expect(r.s.detector!.base == old)
        // With no Baseline to go back to, there's nothing to keep.
        var first = Rig()
        _ = first.perform(.consent)
        #expect(first.perform(.cancelCalibration).isEmpty)
        #expect(first.s.mode == .calibrating)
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
        do { let ok = moved.run(33, me.with { $0.shY = 0.95; $0.x = 0.7 }).has(.scenePrompt(.looksDifferent)); #expect(ok) }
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

        // Turned back on while they're still here: the Nudge goes, as if they had just arrived.
        #expect(off.perform(.setHoldWhenSomeoneNear(true)) == [.hidePrompts])
        #expect(off.s.shownLevel == 0)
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

    /// Two dismissed nudges, then the next slouch is the Break invite.
    private func reachInvite(_ r: inout Rig) -> [SessionEffect] {
        r.calibrate()
        r.run(10, me)
        for _ in 0..<2 {
            r.run(30, low)
            _ = r.perform(.dismissNudge)
            r.run(301, me)
        }
        return r.run(30, low)
    }

    @Test func theInviteStartsABreakThatAnyEndConfirms() {
        var r = Rig()
        let fx = reachInvite(&r)
        #expect(fx.invites == [.posture(.headDrop)])
        #expect(!fx.contains { if case .showPrompt(3, _) = $0 { true } else { false } })
        #expect(r.s.shownLevel == 3)
        let start = r.perform(.startBreak)
        #expect(start.has(.hidePrompts))
        #expect(r.s.guided?.phase == .watch(0))
        #expect(r.s.mode == .breaking)
        #expect(r.s.guided?.routine.reason == .posture(.headDrop))
        // Valid at once, whatever the phase.
        r.run(5, me)
        let fx2 = r.perform(.endBreak(took: true))
        #expect(fx2.has(.toast("Nice. Back to it.")))
        #expect(fx2.contains { if case .persistDay = $0 { true } else { false } })
        #expect(r.s.mode == .monitoring && r.s.guided == nil)
        #expect(r.s.endurance.timing && r.s.endurance.since == 0)
        #expect(r.s.sitting.current == 0 && r.s.sitting.today > 0)
        #expect(r.s.stats.breaks == 1)
        r.run(5, me)
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Back after the break and sitting easy") })
    }

    @Test func closingTheSummaryWithoutDoneCountsAsSkipped() {
        var r = Rig()
        r.calibrate()
        r.run(5, me)
        _ = r.perform(.takeBreakNow)
        r.run(2, me)
        let fx = r.perform(.endBreak(took: false))
        #expect(fx.contains { if case .event(let e) = $0 { e.action == .skipped && e.level == 4 } else { false } })
        #expect(r.s.stats.breaks == 0)
        #expect(r.s.sitting.current > 0)
    }

    @Test func takeBreakNowUsesTheLeadPostureWhenDriftingElseManual() {
        var calm = Rig()
        calm.calibrate()
        calm.run(5, me)
        _ = calm.perform(.takeBreakNow)
        #expect(calm.s.guided?.phase == .watch(0))   // `.watch(0)` itself comes with the first tick
        #expect(calm.s.mode == .breaking)
        #expect(calm.s.guided?.routine.reason == .manual)
        do { let ok = calm.perform(.takeBreakNow) == []; #expect(ok) }       // one break at a time

        var slouching = Rig()
        slouching.calibrate()
        slouching.run(30, low)
        _ = slouching.perform(.takeBreakNow)
        #expect(slouching.s.guided?.routine.reason == .posture(.headDrop))
        #expect(slouching.s.shownLevel == 4)
    }

    @Test func breakRoomActionsOnlyActInABreak() {
        var r = Rig()
        r.calibrate()
        for a in [SessionAction.skipMove, .keepGoing, .enough, .leaveBreak, .endBreak(took: true)] {
            let ok = r.perform(a) == []
            #expect(ok)
        }
    }

    @Test func sittingTimeCountsWhileSeatedAndDrawsTheDayStrip() {
        var r = Rig()
        r.calibrate()
        r.run(120, me)
        #expect(abs(r.s.sitting.current - 120) < 2)
        #expect(r.s.day.segments.map(\.kind) == [.sitting])
        let seg = r.s.day.segments[0]
        #expect(abs((seg.end - seg.start) - 120) < 2)
        #expect(seg.end <= r.s.config.clock.secondsOfDay(r.s.sim) + 0.01)
    }

    @Test func twoMinutesAwayEndsTheSitAndShowsAsAway() {
        var r = Rig()
        r.calibrate()
        r.run(60, me)
        r.run(200, nil)
        #expect(r.s.sitting.current == 0)
        #expect(r.s.sitting.longest > 60)
        #expect(r.s.day.segments.contains { $0.kind == .away })
    }

    @Test func standingIsOffTheSeatAndSittingBackDownResumes() {
        var r = Rig()
        r.calibrate()
        r.run(30, me)
        let before = r.s.sitting.current
        r.run(60, me.with { $0.shY = 0.6 })
        #expect(r.s.sitting.current < before + 3)       // smoothing lets the first moment through
        #expect(r.s.day.segments.last?.kind == .away)
        r.run(10, me)
        #expect(r.s.sitting.current > before)
    }

    @Test func someoneElseCountsNothing() {
        var r = Rig()
        r.calibrate()
        r.run(5, me)
        r.run(15, nil)
        let other = SyntheticPerson().with { $0.build = 2.5; $0.faceH = 0.19 }
        r.run(30, other)
        let sitting = r.s.sitting.today, segments = r.s.day.segments
        r.run(60, other)
        #expect(r.s.sitting.today == sitting)
        #expect(r.s.day.segments == segments)
    }

    @Test func aLongSitOffersTheSameInviteOnce() {
        var c = Rig.config()
        c.sitLimit = 20
        var r = Rig(c)
        r.calibrate()
        let fx = r.run(21 * 60, me)
        #expect(fx.invites == [.longSit(minutes: 20)])
        #expect(fx.contains { if case .event(let e) = $0 { e.action == .longSitInvite } else { false } })
        #expect(r.s.inviteReason == .longSit(minutes: 20))
        // Starting it opens a Break for that reason.
        _ = r.perform(.startBreak)
        #expect(r.s.guided?.routine.reason == .longSit(minutes: 20))
    }

    @Test func setSitLimitClampsToTwentyToNinety() {
        var s = Session(config: Rig.config())
        _ = s.perform(.setSitLimit(minutes: 5))
        #expect(s.sitting.limit == 20 * 60)
        _ = s.perform(.setSitLimit(minutes: 500))
        #expect(s.sitting.limit == 90 * 60)
        _ = s.perform(.setSitLimit(minutes: 45))
        #expect(s.sitting.limit == 45 * 60)
    }

    @Test func aCallHoldsPromptsLogsCallTimeAndDelaysInvitesAfterwards() {
        var r = Rig()
        r.calibrate()
        r.run(30, low)
        #expect(r.s.shownLevel == 1)
        let fx = r.perform(.setOnCall(true))
        #expect(fx.has(.hidePrompts))
        #expect(r.s.promptsHeld && r.s.shownLevel == 0)
        do { let ok = r.run(60, low).prompts.isEmpty; #expect(ok) }
        #expect(r.s.day.segments.last?.kind == .call)
        r.run(60, me)
        _ = r.perform(.setOnCall(false))
        #expect(r.s.policy.inviteHeldUntil == r.s.sim + 60)
        do { let ok = r.perform(.setOnCall(false)) == []; #expect(ok) }
    }

    @Test func persistDayEveryMinuteWhileLive() {
        var r = Rig()
        r.calibrate()
        let fx = r.run(125, me)
        let saves = fx.compactMap { if case .persistDay(let d) = $0 { d } else { nil } }
        #expect(saves.count == 2)
        #expect(saves.last!.day == "demo" && saves.last!.sittingToday > 100)
    }

    @Test func newDayResetsSittingDayAndCounts() {
        var r = Rig()
        r.calibrate()
        r.run(30, low)
        _ = r.perform(.dismissNudge)
        r.run(60, me)
        #expect(r.s.stats.dismissed == 1 && r.s.sitting.today > 0)
        let fx = r.perform(.newDay)
        #expect(r.s.stats == TodayStats())
        #expect(r.s.sitting.today == 0 && r.s.sitting.longest == 0 && r.s.day.segments.isEmpty)
        let saved = fx.compactMap { if case .persistDay(let d) = $0 { d } else { nil } }
        #expect(saved.count == 1 && saved[0].events.isEmpty && saved[0].segments.isEmpty)
    }

    @Test func todaysRecordIsRestoredOnlyForTheSameDay() {
        var rec = DayRecord(day: "demo", sittingToday: 900, longestSit: 600)
        rec.stats.breaks = 2
        rec.segments = [DaySegment(kind: .sitting, start: 38_400, end: 39_300)]
        var c = Rig.config()
        c.today = rec
        let same = Session(config: c)
        #expect(same.sitting.today == 900 && same.sitting.longest == 600)
        #expect(same.stats.breaks == 2 && same.day.segments.count == 1)
        rec.day = "2020-01-01"
        c.today = rec
        let old = Session(config: c)
        #expect(old.sitting.today == 0 && old.stats.breaks == 0 && old.day.segments.isEmpty)
    }

    @Test func aPauseShowsAsOffTimeWhenRealTimePasses() {
        var c = Rig.config(saved: calibrated())
        c.clock = SimClock(demo: false, startWall: Date(timeIntervalSince1970: 36_000), timeZone: TimeZone(identifier: "UTC")!)
        var s = Session(config: c)
        _ = s.perform(.consent)
        _ = s.perform(.togglePause)
        s.idle(seconds: 600)
        #expect(s.day.segments == [DaySegment(kind: .off, start: 36_000, end: 36_600)])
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
