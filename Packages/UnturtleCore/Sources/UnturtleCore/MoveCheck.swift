import Foundation

// Phase 3 (DECISIONS 37): does this smoothed frame match the move? Relative to the user's
// Baseline and scale. STUB: track A1 implements the signals in docs/phase3-design.md.

public struct MoveFit: Sendable, Equatable {
    public var matched: Bool
    /// 0…1 toward the target, for the hold ring's colour.
    public var progress: Double
    /// Joints drawn green.
    public var onTarget: Set<Landmarks.Joint>

    public init(matched: Bool, progress: Double, onTarget: Set<Landmarks.Joint> = []) {
        self.matched = matched; self.progress = progress; self.onTarget = onTarget
    }
}

public enum MoveCheck {
    public static func fit(_ id: MoveID, g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool) -> MoveFit {
        MoveFit(matched: false, progress: 0)
    }
}
