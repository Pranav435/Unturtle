import Foundation

// Phase 3 (DECISIONS 39, 47): the camera-checkable moves a guided Break is made of.
// "Left" and "right" are the user's own sides; the App mirrors the image to match.
// Wording follows CCOHS / NHS (docs/research/break-psychology.md §3); no outcome claims.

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
        let name: String, text: String, kind: Kind
        switch id {
        case .neckTiltLeft:
            (name, text, kind) = ("Neck tilt, left", "Sit tall and tilt your left ear toward your left shoulder, keeping the shoulder down.", .hold(seconds: 10))
        case .neckTiltRight:
            (name, text, kind) = ("Neck tilt, right", "Sit tall and tilt your right ear toward your right shoulder, keeping the shoulder down.", .hold(seconds: 10))
        case .headTurnLeft:
            (name, text, kind) = ("Head turn, left", "Keep your shoulders level and slowly look over your left shoulder.", .hold(seconds: 10))
        case .headTurnRight:
            (name, text, kind) = ("Head turn, right", "Keep your shoulders level and slowly look over your right shoulder.", .hold(seconds: 10))
        case .shoulderShrugs:
            (name, text, kind) = ("Shoulder shrugs", "Lift both shoulders toward your ears, then let them drop.", .reps(5))
        case .shoulderRolls:
            (name, text, kind) = ("Shoulder rolls", "Roll your shoulders back in slow circles.", .reps(5))
        case .handsBehindHead:
            (name, text, kind) = ("Hands behind head", "Put your hands behind your head with your elbows wide.", .hold(seconds: 15))
        case .crossBodyLeft:
            (name, text, kind) = ("Cross-body reach, left", "Bring your left arm across your chest and hold it with your right hand.", .hold(seconds: 15))
        case .crossBodyRight:
            (name, text, kind) = ("Cross-body reach, right", "Bring your right arm across your chest and hold it with your left hand.", .hold(seconds: 15))
        case .reachOverhead:
            (name, text, kind) = ("Reach overhead", "Reach both arms up overhead with your elbows straight.", .hold(seconds: 10))
        case .sideBendLeft:
            (name, text, kind) = ("Side bend, left", "Lean slowly to your left from the waist, keeping your hips still.", .hold(seconds: 10))
        case .sideBendRight:
            (name, text, kind) = ("Side bend, right", "Lean slowly to your right from the waist, keeping your hips still.", .hold(seconds: 10))
        case .standUp:
            (name, text, kind) = ("Stand up", "Stand up tall and walk a few steps away from your desk.", .hold(seconds: 10))
        case .standAndReach:
            (name, text, kind) = ("Stand and reach", "Stand up tall and reach both arms up overhead.", .hold(seconds: 10))
        }
        return Move(id: id, name: name, instruction: text + " Gently.", kind: kind,
                    standing: id == .standUp || id == .standAndReach, ghost: GhostLibrary.clip(for: id))
    }
}
