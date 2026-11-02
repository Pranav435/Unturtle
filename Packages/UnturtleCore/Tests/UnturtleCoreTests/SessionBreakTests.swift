import Testing
@testable import UnturtleCore
import UnturtleReplay

// Session's guided-Break flow against the real GuidedBreak (track A1; docs/phase3-design.md rules).
// Disabled until A1 is merged; the integrator removes `.disabled`. A "manual" Break is
// stand up, reach overhead, side bend left, side bend right, shoulder rolls, so move 0 is
// checkable with a synthetic person whose shoulders rose above seated height (`stood`).

@Suite struct SessionBreakTests {
    private let standing = me.with { $0.shY = 0.55 }

    private func manualBreak() -> Rig {
        var r = Rig()
        r.calibrate()
        r.run(5, me)
        _ = r.perform(.takeBreakNow)
        return r
    }

    private func breakEvents(_ fx: [SessionEffect]) -> [BreakEvent] {
        fx.compactMap { if case .breakEvent(let e) = $0 { e } else { nil } }
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func theFirstMoveIsWatchedThenHeldWhileYouMatchThenAsksToKeepGoing() {
        var r = manualBreak()
        #expect(r.s.guided?.phase == .watch(0))
        var events = breakEvents(r.run(3.5, standing))
        #expect(events.contains(.go(0)))
        events = breakEvents(r.run(12, standing))
        #expect(events.contains(.matched(0)))
        #expect(events.contains(.held(0)))
        #expect(events.contains(.keepGoingAsked))
        #expect(r.s.guided?.phase == .keepGoing)
        #expect(r.s.guided?.outcomes.first == .matched)
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Matched stand up") })
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func keepGoingContinuesAndThatsEnoughGoesStraightToTheSummary() {
        var r = manualBreak()
        r.run(3.5, standing)
        r.run(12, standing)
        var events = breakEvents(r.perform(.keepGoing))
        #expect(events == [.watch(1)])
        #expect(r.s.guided?.phase == .watch(1))
        events = breakEvents(r.perform(.enough))
        #expect(events.contains(.summary))
        #expect(r.s.guided?.phase == .summary)
        #expect(r.s.guided?.outcomes.suffix(4) == [.notReached, .notReached, .notReached, .notReached])
        #expect(r.s.policy.log.contains { $0.text.hasPrefix("Break over: 1 of 5 moves matched") })
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func twentySecondsWithNoMatchMovesOnAndSaysSo() {
        var r = manualBreak()
        r.run(3.2, me)
        let events = breakEvents(r.run(21, me))
        #expect(events.contains(.movedOn(0)))
        #expect(r.s.guided?.phase == .keepGoing)
        #expect(r.s.guided?.outcomes.first == .timedOut)
        #expect(r.s.policy.log.contains { $0.text.contains("moving on") })
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func skipMoveAndLeaveBreakReachTheSummary() {
        var r = manualBreak()
        r.run(3.5, me)
        let skipped = breakEvents(r.perform(.skipMove))
        #expect(skipped.contains(.skipped(0)))
        #expect(r.s.guided?.phase == .keepGoing)
        let left = breakEvents(r.perform(.leaveBreak))
        #expect(left.contains(.summary))
        #expect(r.s.guided?.phase == .summary)
        #expect(r.s.mode == .breaking)         // the summary waits for Done or Close
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func noAnswerToKeepGoingForAMinuteLandsOnTheSummary() {
        var r = manualBreak()
        r.run(3.5, me)
        _ = r.perform(.skipMove)
        let events = breakEvents(r.run(61, me))
        #expect(events.contains(.summary))
        #expect(r.s.guided?.phase == .summary)
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func doneOnTheSummaryCountsTheBreakWithItsMovesAndResetsTheSit() {
        var r = manualBreak()
        r.run(3.5, standing)
        r.run(12, standing)
        _ = r.perform(.enough)
        let fx = r.perform(.endBreak(took: true))
        #expect(fx.contains { if case .event(let e) = $0 { e.action == .confirmedByYou && e.matched == 1 && e.total == 5 } else { false } })
        #expect(fx.contains { if case .persistDay(let d) = $0 { d.stats.breaks == 1 } else { false } })
        #expect(r.s.sitting.current == 0)
        #expect(r.s.mode == .monitoring && r.s.guided == nil)
        // The break itself is on the day strip.
        #expect(r.s.day.segments.contains { $0.kind == .breakTime })
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func theBreakTicksRunTheDetectorOnTheSmoothedSubject() {
        var r = manualBreak()
        r.run(5, standing)
        #expect(r.s.guided?.fit != nil)
        #expect(r.s.detector?.stood == true)
    }

    @Test(.disabled("needs track A1's GuidedBreak"))
    func aPostureInviteBuildsThatPosturesRoutine() {
        var r = Rig()
        r.calibrate()
        r.run(30, me.with { $0.headDrop = 0.18 })
        _ = r.perform(.takeBreakNow)
        #expect(r.s.guided?.routine == Routines.make(for: .posture(.headDrop)))
    }
}
