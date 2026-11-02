import Testing
@testable import UnturtleCore

/// What the camera sees: nobody, the neutral pose, or someone doing a move.
private enum View { case rest, absent, doing(MoveID) }

private struct Driver {
    var gb: GuidedBreak
    var all: [BreakEvent] = []

    init(_ ids: [MoveID]) {
        gb = GuidedBreak(routine: Routine(reason: .manual, moves: ids.map(Move.library)))
    }

    private static func render(_ view: View) -> MoveRig.Rendered? {
        switch view {
        case .absent: return nil
        case .rest: return MoveRig.render(GhostClip.neutral.joints)
        case .doing(let id):
            let t = Move.library(id).ghost.target
            return MoveRig.render(t.joints, tiltLeft: t.headRoll, turnLeft: t.headYaw)
        }
    }

    /// Runs `seconds` at 10 Hz.
    @discardableResult
    mutating func run(_ seconds: Double, _ view: View = .rest, stood: Bool = false, away: Bool = false) -> [BreakEvent] {
        let r = Self.render(view)
        var out: [BreakEvent] = []
        for _ in 0..<Int((seconds * 10).rounded()) {
            out += gb.tick(g: r?.geometry, lm: r?.landmarks, base: MoveRig.base, stood: stood, away: away, dtSim: 0.1)
        }
        all += out
        return out
    }

    /// Gets through the 6 s watch into the move.
    mutating func startMove() { run(GuidedBreak.watchSeconds) }
}

@Suite struct GuidedBreakTests {
    @Test func startsWithAWatchPhaseWhereNothingCounts() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        #expect(d.gb.phase == .watch(0))
        let first = d.run(0.1, .doing(.neckTiltLeft))
        #expect(first == [.watch(0)])
        let rest = d.run(5.8, .doing(.neckTiltLeft))
        #expect(rest.isEmpty)
        #expect(d.gb.held == 0 && d.gb.phase == .watch(0))
        #expect(d.run(0.1, .rest) == [.go(0)])
        #expect(d.gb.phase == .move(0))
    }

    @Test func aHoldCountsOnlyWhileMatchedThenAdvancesToKeepGoing() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        #expect(d.run(0.1, .doing(.neckTiltLeft)) == [.matched(0)])
        d.run(4.9, .doing(.neckTiltLeft))
        #expect(abs(d.gb.held - 5.0) < 1e-6)
        // A 2 s break in the hold: the debounce (under a second) counts as a dropout, the rest doesn't.
        d.run(2, .rest)
        #expect(abs(d.gb.held - 5.9) < 1e-6)
        let end = d.run(4.1, .doing(.neckTiltLeft))
        #expect(end.contains(.held(0)))
        #expect(end.suffix(2) == [.held(0), .keepGoingAsked])
        #expect(d.gb.phase == .keepGoing)
        #expect(d.gb.outcomes == [.matched, .notReached])
        #expect(d.gb.matchedCount == 1)
    }

    @Test func aLossNeedsASecondAndDoesNotFlap() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        d.run(1, .doing(.neckTiltLeft))
        // A 0.8 s dropout is not a loss.
        let blip = d.run(0.8, .rest) + d.run(0.5, .doing(.neckTiltLeft))
        #expect(!blip.contains(.lost(0)) && !blip.contains(.matched(0)))
        // A longer one is, once.
        let gone = d.run(1.2, .rest)
        #expect(gone == [.lost(0)])
        #expect(d.run(0.1, .doing(.neckTiltLeft)) == [.matched(0)])
        #expect(d.all.filter { $0 == .matched(0) }.count == 2)
    }

    @Test func holdsKeepCountingThroughAShortDropout() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        d.run(2, .doing(.neckTiltLeft))
        d.run(0.5, .rest)
        #expect(abs(d.gb.held - 2.5) < 1e-6)
        d.run(1, .doing(.neckTiltLeft))
        #expect(abs(d.gb.held - 3.5) < 1e-6)
    }

    @Test func theLastThreeSecondsOfAHoldAreCountedDown() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        let e = d.run(10.1, .doing(.neckTiltLeft))
        let downs = e.filter { if case .countdown = $0 { true } else { false } }
        #expect(downs == [.countdown(0, left: 3), .countdown(0, left: 2), .countdown(0, left: 1)])
        let i = e.firstIndex(of: .countdown(0, left: 1))!, h = e.firstIndex(of: .held(0))!
        #expect(i < h)
    }

    @Test func thirtySecondsWithoutAMatchMovesOn() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        d.run(29.8, .rest)
        #expect(d.gb.unmatchedFor > 29.7 && d.gb.phase == .move(0))
        let ev = d.run(0.2, .rest).filter { if case .hint = $0 { false } else { true } }
        #expect(ev == [.movedOn(0), .keepGoingAsked])
        #expect(d.gb.outcomes == [.timedOut, .notReached])
        #expect(d.gb.phase == .keepGoing)
    }

    @Test func aMatchResetsTheNoMatchClock() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        d.run(25, .rest)
        d.run(0.1, .doing(.neckTiltLeft))
        #expect(d.gb.unmatchedFor == 0)
        d.run(25, .rest)
        #expect(d.gb.phase == .move(0))
    }

    @Test func repsCountOnUpThenDown() {
        var d = Driver([.shoulderShrugs, .reachOverhead])
        d.startMove()
        // Up and stay up: no rep yet.
        d.run(1, .doing(.shoulderShrugs))
        #expect(d.gb.reps == 0)
        let r1 = d.run(0.5, .rest)
        #expect(r1.contains(.rep(0, done: 1, of: 5)))
        #expect(d.gb.reps == 1)
        // Resting again without going up counts nothing.
        d.run(2, .rest)
        #expect(d.gb.reps == 1)
        var last: [BreakEvent] = []
        for _ in 0..<4 { d.run(0.5, .doing(.shoulderShrugs)); last = d.run(0.5, .rest) }
        #expect(last.suffix(3) == [.rep(0, done: 5, of: 5), .held(0), .keepGoingAsked])
        #expect(d.gb.outcomes[0] == .matched)
    }

    @Test func standMovesCountWhileStoodOrAway() {
        var d = Driver([.standUp, .reachOverhead])
        d.startMove()
        d.run(3, .rest, stood: true)
        d.run(2, .absent, away: true)
        #expect(abs(d.gb.held - 5.0) < 1e-6)
        d.run(2, .rest)                         // sat back down: under a second of grace, then nothing
        #expect(abs(d.gb.held - 5.9) < 1e-6)
        let end = d.run(4.1, .absent, away: true)
        #expect(end.contains(.held(0)))
    }

    @Test func keepGoingWaitsThenContinuesWithTheNextMove() {
        var d = Driver([.headTurnLeft, .reachOverhead, .standUp])
        d.startMove()
        d.run(10.1, .doing(.headTurnLeft))
        #expect(d.gb.phase == .keepGoing && d.gb.current == nil)
        #expect(d.gb.keepGoing() == [.watch(1)])
        #expect(d.gb.phase == .watch(1) && d.gb.held == 0 && d.gb.reps == 0 && d.gb.unmatchedFor == 0)
        #expect(d.gb.current?.id == .reachOverhead)
        d.startMove()
        #expect(d.gb.phase == .move(1))
        // Later moves name the next one, then flow on without asking again.
        let done = d.run(10.1, .doing(.reachOverhead))
        #expect(done.suffix(2) == [.held(1), .upNext(2)])
        #expect(d.gb.phase == .upNext(2) && d.gb.current == nil && d.gb.upcoming?.id == .standUp)
        #expect(d.run(1.8).isEmpty)
        #expect(d.run(0.2) == [.watch(2)])
        #expect(d.gb.phase == .watch(2))
        #expect(!d.all.suffix(3).contains(.keepGoingAsked))
        #expect(d.all.filter { $0 == .keepGoingAsked }.count == 1)
    }

    @Test func keepGoingTimesOutIntoTheSummary() {
        var d = Driver([.headTurnLeft, .reachOverhead])
        d.startMove()
        d.run(10.1, .doing(.headTurnLeft))
        #expect(d.run(59, .rest).isEmpty)
        #expect(d.run(1.1, .rest) == [.summary])
        #expect(d.gb.phase == .summary)
        #expect(d.gb.outcomes == [.matched, .notReached])
        #expect(d.run(5).isEmpty)
    }

    @Test func enoughAndLeaveEndInTheSummaryWithUnreachedMovesMarked() {
        var d = Driver([.headTurnLeft, .reachOverhead, .standUp])
        d.startMove()
        d.run(10.1, .doing(.headTurnLeft))
        #expect(d.gb.enough() == [.summary])
        #expect(d.gb.phase == .summary)
        #expect(d.gb.outcomes == [.matched, .notReached, .notReached])
        #expect(d.gb.enough().isEmpty)

        var e = Driver([.headTurnLeft, .reachOverhead])
        e.startMove()
        e.run(2, .doing(.headTurnLeft))
        #expect(e.gb.leave() == [.summary])
        #expect(e.gb.outcomes == [.notReached, .notReached])
        #expect(e.gb.matchedCount == 0)
    }

    @Test func skippingMarksTheMoveAndAdvances() {
        var d = Driver([.headTurnLeft, .reachOverhead, .standUp])
        d.run(0.1)
        #expect(d.gb.skipMove() == [.skipped(0), .keepGoingAsked])
        #expect(d.gb.phase == .keepGoing)
        _ = d.gb.keepGoing()
        d.startMove()
        #expect(d.gb.skipMove() == [.skipped(1), .upNext(2)])
        #expect(d.gb.outcomes == [.skipped, .skipped, .notReached])
        // Skipping the last move ends the break.
        #expect(d.gb.skipMove() == [.skipped(2), .summary])
        #expect(d.gb.phase == .summary)
        #expect(d.gb.skipMove().isEmpty)
    }

    @Test func skippingDuringUpNextSkipsTheMoveItNames() {
        var d = Driver([.headTurnLeft, .reachOverhead, .standUp, .shoulderShrugs])
        d.run(0.1)
        _ = d.gb.skipMove()
        _ = d.gb.keepGoing()
        d.startMove()
        _ = d.gb.skipMove()
        #expect(d.gb.phase == .upNext(2))
        #expect(d.gb.skipMove() == [.skipped(2), .upNext(3)])
        #expect(d.gb.outcomes == [.skipped, .skipped, .skipped, .notReached])
    }

    @Test func aFixHintShowsAfterTheSameProblemLastsAndClearsOnAMatch() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        #expect(d.run(1.4, .rest).isEmpty)
        #expect(d.run(0.2, .rest) == [.hint(0, .tiltFurther)])
        #expect(d.gb.hint == .tiltFurther)
        #expect(d.run(3, .rest).isEmpty)               // not repeated
        let e = d.run(0.1, .doing(.neckTiltLeft))
        #expect(e == [.matched(0), .hint(0, nil)])
        #expect(d.gb.hint == nil)
    }

    @Test func theWrongWaySaysOtherWay() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.startMove()
        d.run(2, .doing(.neckTiltRight))
        #expect(d.gb.hint == .tiltOtherWay)
    }

    @Test func noHintDuringTheWatch() {
        var d = Driver([.neckTiltLeft, .reachOverhead])
        d.run(5.9, .rest)
        #expect(d.gb.hint == nil && !d.all.contains { if case .hint = $0 { true } else { false } })
    }

    @Test func aOneMoveRoutineGoesStraightToTheSummary() {
        var d = Driver([.standUp])
        d.startMove()
        let end = d.run(10.1, .rest, stood: true)
        #expect(end.suffix(2) == [.held(0), .summary])
    }

    @Test func onFeetAndElapsedAccumulate() {
        var d = Driver([.standUp, .reachOverhead])
        d.run(4, .rest)
        #expect(d.gb.onFeet == 0)
        d.run(3, .rest, stood: true)
        d.run(2, .absent, away: true)
        d.run(1, .rest)
        #expect(abs(d.gb.onFeet - 5.0) < 1e-6)
        #expect(abs(d.gb.elapsed - 10.0) < 1e-6)
    }

    @Test func fitIsExposedForTheGreenJoints() {
        var d = Driver([.reachOverhead, .standUp])
        d.startMove()
        d.run(0.5, .doing(.reachOverhead))
        #expect(d.gb.fit?.matched == true)
        #expect(d.gb.fit?.onTarget.contains(.leftWrist) == true)
    }
}
