import Testing
@testable import UnturtleCore

@Suite struct RoutineTests {
    private func ids(_ r: InviteReason) -> [MoveID] { Routines.make(for: r).moves.map(\.id) }

    @Test func eachReasonGetsItsMoves() {
        #expect(ids(.posture(.headDrop)) == [.neckTiltLeft, .neckTiltRight, .headTurnLeft, .headTurnRight, .standAndReach])
        #expect(ids(.posture(.leanIn)) == [.handsBehindHead, .crossBodyLeft, .crossBodyRight, .shoulderRolls, .standAndReach])
        #expect(ids(.posture(.sink)) == [.reachOverhead, .shoulderShrugs, .sideBendLeft, .sideBendRight, .standUp])
        #expect(ids(.posture(.sideLean)) == [.sideBendLeft, .sideBendRight, .neckTiltLeft, .neckTiltRight, .standAndReach])
        let general: [MoveID] = [.standUp, .reachOverhead, .sideBendLeft, .sideBendRight, .shoulderRolls]
        // Phase 5: a long sit is past the sit limit, so it gets one more move.
        #expect(ids(.longSit(minutes: 52)) == general + [.shoulderShrugs])
        #expect(ids(.endurance) == general)
        #expect(ids(.manual) == general)
    }

    @Test func routinesAreShortAndPlaceTheStandingMoveCorrectly() {
        let reasons: [InviteReason] = Posture.allCases.map { .posture($0) } + [.endurance, .longSit(minutes: 60), .manual]
        for reason in reasons {
            let moves = Routines.make(for: reason).moves
            #expect((4...6).contains(moves.count), "\(reason)")
            let standing = moves.indices.filter { moves[$0].standing }
            #expect(standing.count == 1, "\(reason)")
            switch reason {
            case .posture: #expect(standing == [moves.count - 1], "\(reason): standing move last")
            default: #expect(standing == [0], "\(reason): standing move first")
            }
        }
    }

    @Test func theRoutineKeepsItsReasonAndLibraryMoves() {
        let r = Routines.make(for: .longSit(minutes: 52))
        #expect(r.reason == .longSit(minutes: 52))
        #expect(r.moves == r.moves.map { Move.library($0.id) })
    }

    @Test func libraryWordingIsGentleAndComplete() {
        for id in MoveID.allCases {
            let m = Move.library(id)
            #expect(m.id == id)
            #expect(!m.name.isEmpty)
            #expect(m.instruction.hasSuffix("Gently."), "\(id)")
        }
        #expect(Move.library(.neckTiltLeft).kind == .hold(seconds: 10))
        #expect(Move.library(.handsBehindHead).kind == .hold(seconds: 15))
        #expect(Move.library(.crossBodyRight).kind == .hold(seconds: 15))
        #expect(Move.library(.shoulderShrugs).kind == .reps(5))
        #expect(Move.library(.shoulderRolls).kind == .reps(5))
        #expect(Set(MoveID.allCases.filter { Move.library($0).standing }) == [.standUp, .standAndReach])
    }
}
