import Foundation

// Phase 3 (DECISIONS 39, 47): the camera-checkable moves a guided Break is made of.
// "Left" and "right" are the user's own sides; the App mirrors the image to match.
// STUB: interfaces fixed by docs/phase3-design.md; track A1 fills the library.

public enum MoveID: String, Sendable, CaseIterable, Codable {
    case neckTiltLeft, neckTiltRight, headTurnLeft, headTurnRight
    case shoulderShrugs, shoulderRolls, handsBehindHead
    case crossBodyLeft, crossBodyRight, reachOverhead
    case sideBendLeft, sideBendRight, standUp, standAndReach
}

public struct Move: Sendable, Equatable {
    public enum Kind: Sendable, Equatable {
        case hold(seconds: Double)
        case reps(Int)
    }

    public let id: MoveID
    /// "Neck tilt, left".
    public let name: String
    /// One line, CCOHS/NHS wording, ending "Gently."
    public let instruction: String
    public let kind: Kind
    public let standing: Bool
    public let ghost: GhostClip

    public init(id: MoveID, name: String, instruction: String, kind: Kind, standing: Bool, ghost: GhostClip) {
        self.id = id; self.name = name; self.instruction = instruction
        self.kind = kind; self.standing = standing; self.ghost = ghost
    }

    public static func library(_ id: MoveID) -> Move {
        Move(id: id, name: id.rawValue, instruction: "", kind: .hold(seconds: 10), standing: false, ghost: GhostClip(keys: [], duration: 1))
    }
}
