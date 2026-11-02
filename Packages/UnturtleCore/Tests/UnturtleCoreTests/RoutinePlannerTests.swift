import Testing
@testable import UnturtleCore

@Suite struct RoutinePlannerTests {
    private func ids(_ c: RoutineContext) -> [MoveID] { RoutinePlanner.plan(c).routine.moves.map(\.id) }
    private let head = RoutineContext(reason: .posture(.headDrop))

    @Test func breakLengthSetsTheMoveCount() {
        var c = head
        c.prefs.length = .quick
        #expect(ids(c) == [.neckTiltLeft, .neckTiltRight, .standAndReach])
        c.prefs.length = .long
        #expect(ids(c).count == 7)
        #expect(Array(ids(c).prefix(4)) == [.neckTiltLeft, .neckTiltRight, .headTurnLeft, .headTurnRight])
        #expect(ids(c).last == .standAndReach)
    }

    @Test func aLongSitAddsAMoveAndPutsStandingFirst() {
        var c = head
        c.sit = 55 * 60
        let moves = ids(c)
        #expect(moves.count == 6)
        #expect(moves.first == .standAndReach)
        #expect(moves.filter { Move.library($0).standing }.count == 1)
    }

    @Test func aVeryLongSitAddsTwoMovesAndBothStandingMoves() {
        var c = head
        c.sit = 80 * 60                                        // 1.6 × the 50-minute limit
        let moves = ids(c)
        #expect(moves.count == 7)
        #expect(moves.first == .standAndReach)
        #expect(moves.last == .standUp)
    }

    @Test func aLongSitReasonCarriesItsMinutes() {
        let moves = ids(RoutineContext(reason: .longSit(minutes: 52)))
        #expect(moves == [.standUp, .reachOverhead, .sideBendLeft, .sideBendRight, .shoulderRolls, .shoulderShrugs])
    }

    @Test func beingUpRecentlyMeansOneFewerAndAllSeated() {
        var c = RoutineContext(reason: .manual)
        c.recentlyUp = true
        let moves = ids(c)
        #expect(moves.count == 4)
        #expect(moves.allSatisfy { !Move.library($0).standing })
    }

    @Test func neverFewerThanTwoMoves() {
        var c = head
        c.prefs.length = .quick
        c.recentlyUp = true
        #expect(ids(c).count == 2)
    }

    @Test func seatedOnlyNeverPicksAStandingMove() {
        for reason: InviteReason in [.posture(.sink), .longSit(minutes: 90), .endurance, .manual] {
            var c = RoutineContext(reason: reason)
            c.prefs.seatedOnly = true
            let moves = ids(c)
            #expect(moves.allSatisfy { !Move.library($0).standing }, "\(reason)")
            #expect(moves.count >= 4, "\(reason)")
        }
    }

    @Test func movesTurnedOffAreNeverPicked() {
        var c = head
        c.prefs.off = [.neckTilts, .standAndReach]
        let moves = ids(c)
        #expect(!moves.contains(.neckTiltLeft) && !moves.contains(.neckTiltRight) && !moves.contains(.standAndReach))
        #expect(Array(moves.prefix(2)) == [.headTurnLeft, .headTurnRight])
        #expect(moves.last == .standUp)
        #expect(moves.count == 5)
    }

    @Test func sidesStayPairedAndInOrder() {
        for reason: InviteReason in Posture.allCases.map({ .posture($0) }) + [.manual] {
            for length in BreakPrefs.Length.allCases {
                var c = RoutineContext(reason: reason)
                c.prefs.length = length
                let moves = ids(c)
                for (i, m) in moves.enumerated() {
                    let g = MoveGroup.of(m)
                    guard g.moves.count == 2 else { continue }
                    if m == g.moves[0] { #expect(i + 1 < moves.count && moves[i + 1] == g.moves[1], "\(reason) \(length)") }
                    else { #expect(i > 0 && moves[i - 1] == g.moves[0], "\(reason) \(length)") }
                }
                #expect(Set(moves).count == moves.count, "no repeats")
            }
        }
    }

    @Test func varietyRotatesTheSupportingMovesButKeepsTheTarget() {
        var c = head
        let first = ids(c)
        c.earlier = [first]
        let second = ids(c)
        #expect(second != first)
        #expect(second.contains(.neckTiltLeft) || second.contains(.headTurnLeft))
        c.earlier = [first, second]
        let third = ids(c)
        #expect(third != second)
    }

    @Test func varietyAlsoSwapsTheStandingMove() {
        var c = head
        c.earlier = [[.neckTiltLeft, .standAndReach]]
        #expect(ids(c).last == .standUp)
    }

    @Test func todaysSlouchMixBringsInMovesForTheOtherPosture() {
        var c = head
        c.driftToday = [.headDrop: 300, .leanIn: 600]
        let moves = ids(c)
        #expect(moves.contains(.handsBehindHead))
        #expect(Array(moves.prefix(2)) == [.neckTiltLeft, .neckTiltRight])
    }

    @Test func aTinyMixIsIgnored() {
        var c = head
        c.driftToday = [.leanIn: 30]
        #expect(ids(c) == ids(head))
    }

    @Test func holdLengthScalesEveryHoldButTheFirst() {
        var c = head
        c.prefs.hold = .longer
        let moves = RoutinePlanner.plan(c).routine.moves
        #expect(moves[0].kind == .hold(seconds: 10))
        #expect(moves[1].kind == .hold(seconds: 15))
        c.prefs.hold = .shorter
        let short = RoutinePlanner.plan(c).routine.moves
        #expect(short[0].kind == .hold(seconds: 10))
        #expect(short[1].kind == .hold(seconds: 7))
        var lean = RoutineContext(reason: .posture(.leanIn))
        lean.prefs.hold = .shorter
        let reps = RoutinePlanner.plan(lean).routine.moves.first { $0.id == .shoulderRolls }
        #expect(reps?.kind == .reps(5))
    }

    @Test func thePlanIsTheSameForTheSameContext() {
        var c = head
        c.driftToday = [.sink: 400, .sideLean: 200]
        c.sit = 70 * 60
        c.earlier = [[.reachOverhead, .shoulderShrugs]]
        #expect(RoutinePlanner.plan(c) == RoutinePlanner.plan(c))
    }

    @Test func theWhyNamesEachInput() {
        var c = head
        c.driftToday = [.headDrop: 300, .leanIn: 600]
        c.sit = 55 * 60
        c.earlier = [[.neckTiltLeft]]
        let why = RoutinePlanner.plan(c).why
        #expect(why.contains("head drop"))
        #expect(why.contains("leaning in"))
        #expect(why.contains("55-min sit"))
        #expect(why.contains("earlier break"))
        #expect(why.contains("stand and reach"))
    }

    @Test func atLeastThreeGroupsStayOn() {
        var p = BreakPrefs()
        p.off = Set(MoveGroup.allCases.prefix(7))
        #expect(p.available.count == 3)
        #expect(p.isLocked(p.available[0]))
        #expect(!p.isLocked(MoveGroup.allCases[0]))            // already off: turning it back on is fine
        var q = BreakPrefs()
        q.off = [.neckTilts, .headTurns, .shoulderShrugs, .shoulderRolls, .handsBehindHead, .crossBodyReach]
        #expect(!q.canGoSeatedOnly)                            // only overhead and side bends would remain
        q.off.remove(.neckTilts)
        #expect(q.canGoSeatedOnly)
        q.seatedOnly = true
        #expect(!q.isLocked(.standUp))                         // not in use while seated only
        #expect(q.isLocked(.neckTilts))
    }
}
