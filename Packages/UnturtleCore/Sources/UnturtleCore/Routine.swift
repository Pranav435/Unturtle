import Foundation

// Phase 3 (DECISIONS 39, 52): why a Break invite came, and the moves that answer it.
// Seated moves first and the standing move last (a laptop camera loses your head once you
// stand), except for a long sit, Endurance or a manual break, where the tiny ask is to stand.
// At most 5 moves (decision 39).

public enum InviteReason: Sendable, Equatable {
    case posture(Posture)
    case endurance
    case longSit(minutes: Int)
    case manual
}

public struct Routine: Sendable, Equatable {
    public let reason: InviteReason
    public let moves: [Move]

    public init(reason: InviteReason, moves: [Move]) {
        self.reason = reason; self.moves = moves
    }
}

public enum Routines {
    public static func make(for reason: InviteReason) -> Routine {
        let ids: [MoveID]
        switch reason {
        case .posture(.headDrop): ids = [.neckTiltLeft, .neckTiltRight, .headTurnLeft, .headTurnRight, .standAndReach]
        case .posture(.leanIn): ids = [.handsBehindHead, .crossBodyLeft, .crossBodyRight, .shoulderRolls, .standAndReach]
        case .posture(.sink): ids = [.reachOverhead, .shoulderShrugs, .sideBendLeft, .sideBendRight, .standUp]
        case .posture(.sideLean): ids = [.sideBendLeft, .sideBendRight, .neckTiltLeft, .neckTiltRight, .standAndReach]
        case .endurance, .longSit, .manual: ids = [.standUp, .reachOverhead, .sideBendLeft, .sideBendRight, .shoulderRolls]
        }
        return Routine(reason: reason, moves: ids.map(Move.library))
    }
}
