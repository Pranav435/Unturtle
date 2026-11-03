import Foundation
import Testing
@testable import UnturtleCore
import UnturtleReplay

// Phase 5: Settings' timings reach the detector and the Ladder; the Session feeds the Routine
// planner today's slouch mix, earlier breaks, the current sit and recent time off the seat.

@Suite struct SessionPhase5Tests {
    private let standing = me.with { $0.shY = 0.55 }
    private let headLow = me.with { $0.headDrop = 0.18 }

    private func ready(_ config: SessionConfig = Rig.config()) -> Rig {
        var r = Rig(config)
        r.calibrate()
        r.run(5, me)
        return r
    }

    @Test func persistentNudgesSoonerThanBalanced() {
        var balanced = ready()
        #expect(!balanced.run(12, headLow).prompts.contains(1))
        var persistent = ready()
        _ = persistent.perform(.setTiming(.persistent))
        #expect(persistent.run(12, headLow).prompts.contains(1))
        #expect(texts(persistent.s.policy).contains { $0.hasPrefix("How often \u{2192} persistent: nudge after 10 s") })
    }

    @Test func theConfiguredTimingAppliesFromLaunch() {
        var c = Rig.config()
        c.timing = .persistent
        c.enduranceInvites = false
        var r = ready(c)
        #expect(r.s.policy.timing == .persistent && !r.s.policy.enduranceInvites)
        #expect(r.run(12, headLow).prompts.contains(1))
    }

    @Test func driftTimeIsKeptForToday() {
        var r = ready()
        r.run(40, headLow)
        let drifted = r.s.driftToday[.headDrop] ?? 0
        #expect(drifted > 15 && drifted < 30)
        #expect(r.s.dayRecord().driftToday?[.headDrop] == drifted)
        _ = r.perform(.clearToday)
        #expect(r.s.driftToday.isEmpty)
    }

    @Test func driftTimeStopsWhileTheUserIsAway() {
        var r = ready()
        r.run(40, headLow)
        let drifted = r.s.driftToday[.headDrop] ?? 0
        r.run(60, nil)
        #expect(r.s.detector?.drifting == true)  // still latched: only calm samples clear it
        #expect(r.s.driftToday[.headDrop] == drifted)
    }

    @Test func aBreaksReachedMovesShapeTheNextBreak() {
        var r = ready()
        _ = r.perform(.takeBreakNow)
        #expect(r.s.guided?.routine.moves.first?.id == .standUp)
        r.run(6.5, standing)
        r.run(12, standing)
        _ = r.perform(.enough)
        _ = r.perform(.endBreak(took: true))
        #expect(r.s.breakMoves == [[.standUp]])
        #expect(r.s.dayRecord().breakMoves == [[.standUp]])
        r.run(5, me)
        _ = r.perform(.takeBreakNow)
        #expect(r.s.guided?.routine.moves.first?.id == .standAndReach)
        #expect(texts(r.s.policy).last!.contains("varied from the earlier break"))
    }

    @Test func breakPrefsShapeTheRoutine() {
        var r = ready()
        _ = r.perform(.setBreakPrefs(BreakPrefs(length: .quick, hold: .longer, seatedOnly: true)))
        _ = r.perform(.takeBreakNow)
        let moves = r.s.guided?.routine.moves ?? []
        #expect(moves.map(\.id) == [.reachOverhead, .sideBendLeft, .sideBendRight])
        #expect(moves[1].kind == .hold(seconds: 15))
    }

    @Test func comingBackFromTimeAwayMakesTheNextBreakShorterAndSeated() {
        var r = ready()
        r.run(150, nil)                                        // 25 s to read as away, then 2 min off the seat
        r.run(5, me)
        _ = r.perform(.takeBreakNow)
        let moves = r.s.guided?.routine.moves ?? []
        #expect(moves.count == 4)
        #expect(moves.allSatisfy { !$0.standing })
    }

    @Test func todaysMixAndBreaksComeBackWithTodaysRecord() throws {
        var c = Rig.config()
        let key = c.clock.dayKey(0)
        c.today = DayRecord(day: key, driftToday: [.leanIn: 300], breakMoves: [[.standUp, .reachOverhead]])
        let s = Session(config: c)
        #expect(s.driftToday == [.leanIn: 300])
        #expect(s.breakMoves == [[.standUp, .reachOverhead]])
        // A record written before Phase 5 still decodes.
        let old = #"{"day":"\#(key)","events":[],"segments":[],"stats":{"prompts":0,"breaks":0,"snoozed":0,"dismissed":0,"wrong":0,"corrected":0},"sittingToday":0,"longestSit":0}"#
        let decoded = try JSONDecoder().decode(DayRecord.self, from: Data(old.utf8))
        #expect(decoded.driftToday == nil && decoded.breakMoves == nil)
    }
}
