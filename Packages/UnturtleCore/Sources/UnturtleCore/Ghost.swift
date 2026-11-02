import Foundation

// Phase 3 (DECISIONS 43): the Ghost guide as pure data. The App maps it through the user's
// live shoulders and draws it. STUB: track A1 writes the clips and the interpolation.

public struct GhostPose: Sendable, Equatable {
    /// Joint positions in shoulder-width units, origin at the shoulder midpoint, +y down.
    public var joints: [Landmarks.Joint: SIMD2<Double>]
    /// Degrees.
    public var headRoll: Double
    /// Degrees; drawn as a horizontal squash of the head.
    public var headYaw: Double

    public init(joints: [Landmarks.Joint: SIMD2<Double>], headRoll: Double = 0, headYaw: Double = 0) {
        self.joints = joints; self.headRoll = headRoll; self.headYaw = headYaw
    }
}

public struct GhostKey: Sendable, Equatable {
    /// Seconds into the clip.
    public var t: Double
    public var pose: GhostPose

    public init(t: Double, pose: GhostPose) {
        self.t = t; self.pose = pose
    }
}

public struct GhostClip: Sendable, Equatable {
    public var keys: [GhostKey]
    /// The clip loops over this many seconds.
    public var duration: Double

    public init(keys: [GhostKey], duration: Double) {
        self.keys = keys; self.duration = duration
    }

    /// Eased interpolation between keys, looping.
    public func pose(at t: Double) -> GhostPose { keys.first?.pose ?? Self.neutral }

    public static let neutral = GhostPose(joints: [:])
}
