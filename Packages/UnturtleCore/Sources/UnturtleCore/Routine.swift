import Foundation

// Phase 3 (DECISIONS 39, 52): why a Break invite came, and the moves that answer it.
// STUB: track A1 fills Routines.make from the table in docs/phase3-design.md.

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
        Routine(reason: reason, moves: [.library(.standUp)])
    }
}
