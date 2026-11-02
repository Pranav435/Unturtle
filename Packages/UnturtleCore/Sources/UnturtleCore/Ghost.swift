import Foundation

// Phase 3 (DECISIONS 43): the Ghost guide as pure data. The App maps it through the user's
// live shoulders and draws it.
//
// Frame: the CAMERA frame, like `Landmarks`, not mirrored. The user's left shoulder is at
// x = +0.5, the right at −0.5; the origin is the shoulder midpoint (at rest); +y is down;
// units are shoulder widths. The App mirrors what it draws.

public struct GhostPose: Sendable, Equatable {
    /// Joint positions in shoulder-width units, origin at the shoulder midpoint, +y down.
    public var joints: [Landmarks.Joint: SIMD2<Double>]
    /// Degrees; positive = the head's top leans toward the user's left (clockwise in the camera frame).
    public var headRoll: Double
    /// Degrees; positive = turned toward the user's left. Drawn as a horizontal squash of the head.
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

    /// The held pose (the clip's peak), for Reduce Motion.
    public var target: GhostPose { Self.peak(keys) }

    /// Eased (smoothstep) interpolation between keys, looping over `duration`.
    public func pose(at t: Double) -> GhostPose {
        guard let first = keys.first else { return Self.neutral }
        guard keys.count > 1, duration > 0 else { return first.pose }
        var u = t.truncatingRemainder(dividingBy: duration)
        if u < 0 { u += duration }
        if u <= first.t { return first.pose }
        for i in 1..<keys.count where u < keys[i].t {
            let a = keys[i - 1], b = keys[i]
            let f = (u - a.t) / (b.t - a.t)
            return Self.lerp(a.pose, b.pose, f * f * (3 - 2 * f))
        }
        return keys[keys.count - 1].pose
    }

    /// The key farthest from neutral.
    private static func peak(_ keys: [GhostKey]) -> GhostPose {
        keys.max { distance($0.pose) < distance($1.pose) }?.pose ?? neutral
    }

    private static func distance(_ p: GhostPose) -> Double {
        var d = abs(p.headRoll) / 100 + abs(p.headYaw) / 100
        for (j, v) in p.joints { if let n = neutral.joints[j] { d += abs(v.x - n.x) + abs(v.y - n.y) } }
        return d
    }

    private static func lerp(_ a: GhostPose, _ b: GhostPose, _ f: Double) -> GhostPose {
        var joints: [Landmarks.Joint: SIMD2<Double>] = [:]
        for j in Set(a.joints.keys).union(b.joints.keys) {
            switch (a.joints[j], b.joints[j]) {
            case let (p?, q?): joints[j] = p + (q - p) * f
            case let (p?, nil): joints[j] = p
            case let (nil, q?): joints[j] = q
            default: break
            }
        }
        return GhostPose(joints: joints, headRoll: a.headRoll + (b.headRoll - a.headRoll) * f, headYaw: a.headYaw + (b.headYaw - a.headYaw) * f)
    }

    /// A person sitting at a laptop: head ≈ 0.40 wide × 0.50 tall shoulder widths, centred on the ears, hands in the lap.
    public static let neutral = GhostPose(joints: [
        .nose: [0, -0.65], .leftEar: [0.2, -0.72], .rightEar: [-0.2, -0.72],
        .leftShoulder: [0.5, 0], .rightShoulder: [-0.5, 0],
        .leftElbow: [0.6, 0.8], .rightElbow: [-0.6, 0.8],
        .leftWrist: [0.35, 1.3], .rightWrist: [-0.35, 1.3],
    ])
}

/// The targets and clips of the 14 moves.
enum GhostLibrary {
    typealias J = Landmarks.Joint

    /// Neutral → target in 0.8 s, held, back in 0.8 s, then a rest before the loop.
    static func hold(_ target: GhostPose) -> GhostClip {
        GhostClip(keys: [
            GhostKey(t: 0, pose: GhostClip.neutral), GhostKey(t: 0.8, pose: target),
            GhostKey(t: 3.2, pose: target), GhostKey(t: 4.0, pose: GhostClip.neutral),
            GhostKey(t: 4.5, pose: GhostClip.neutral),
        ], duration: 4.5)
    }

    /// One up-and-down per second (2 beats at 120 BPM).
    static func reps(_ up: GhostPose) -> GhostClip {
        GhostClip(keys: [GhostKey(t: 0, pose: GhostClip.neutral), GhostKey(t: 0.5, pose: up), GhostKey(t: 1, pose: GhostClip.neutral)], duration: 1)
    }

    static func clip(for id: MoveID) -> GhostClip {
        switch id {
        case .shoulderShrugs, .shoulderRolls: reps(target(for: id))
        default: hold(target(for: id))
        }
    }

    /// Rotates the head joints about the neck: `roll` toward the user's left (degrees), `yaw` the same way.
    static func head(_ joints: inout [J: SIMD2<Double>], roll: Double, yaw: Double) {
        let pivot = SIMD2<Double>(0, -0.3)
        let r = roll * .pi / 180, y = yaw * .pi / 180
        // x, depth (toward the camera) for each head point.
        let local: [J: (Double, Double)] = [.nose: (0, 0.22), .leftEar: (0.2, 0), .rightEar: (-0.2, 0)]
        for (j, (x, z)) in local {
            let ny = joints[j]?.y ?? GhostClip.neutral.joints[j]!.y
            let px = x * cos(y) + z * sin(y)
            let rel = SIMD2(px, ny - pivot.y)
            joints[j] = pivot + SIMD2(rel.x * cos(r) - rel.y * sin(r), rel.x * sin(r) + rel.y * cos(r))
        }
    }

    static func pose(_ edits: [J: SIMD2<Double>] = [:], roll: Double = 0, yaw: Double = 0, tilt: Double = 0) -> GhostPose {
        var j = GhostClip.neutral.joints.merging(edits) { $1 }
        if tilt != 0 {
            let a = tilt * .pi / 180
            for k in J.allCases where edits[k] == nil && k != .nose && k != .leftEar && k != .rightEar {
                let p = j[k]!
                j[k] = [p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)]
            }
        }
        if roll != 0 || yaw != 0 { head(&j, roll: roll, yaw: yaw) }
        return GhostPose(joints: j, headRoll: roll, headYaw: yaw)
    }

    static func target(for id: MoveID) -> GhostPose {
        switch id {
        case .neckTiltLeft: pose(roll: 22)
        case .neckTiltRight: pose(roll: -22)
        case .headTurnLeft: pose(yaw: 38)
        case .headTurnRight: pose(yaw: -38)
        case .shoulderShrugs, .shoulderRolls:
            pose([.leftShoulder: [0.5, -0.25], .rightShoulder: [-0.5, -0.25], .leftElbow: [0.6, 0.6], .rightElbow: [-0.6, 0.6]])
        case .handsBehindHead:
            pose([.leftWrist: [0.28, -0.8], .rightWrist: [-0.28, -0.8], .leftElbow: [0.85, -0.7], .rightElbow: [-0.85, -0.7]])
        // The hand well past the opposite shoulder, as people do it (docs/research/stock-clips-vision.md).
        case .crossBodyLeft:
            pose([.leftWrist: [-0.8, -0.1], .leftElbow: [0.05, 0.45], .rightWrist: [0.05, 0.4], .rightElbow: [-0.55, 0.8]])
        case .crossBodyRight:
            pose([.rightWrist: [0.8, -0.1], .rightElbow: [-0.05, 0.45], .leftWrist: [-0.05, 0.4], .leftElbow: [0.55, 0.8]])
        case .reachOverhead:
            pose([.leftWrist: [0.3, -1.9], .rightWrist: [-0.3, -1.9], .leftElbow: [0.55, -1.1], .rightElbow: [-0.55, -1.1]])
        case .sideBendLeft: pose(roll: 7, tilt: 14)
        case .sideBendRight: pose(roll: -7, tilt: -14)
        case .standUp:
            pose([.nose: [0, -1.25], .leftEar: [0.2, -1.32], .rightEar: [-0.2, -1.32],
                  .leftShoulder: [0.5, -0.6], .rightShoulder: [-0.5, -0.6],
                  .leftElbow: [0.6, 0.2], .rightElbow: [-0.6, 0.2], .leftWrist: [0.55, 0.8], .rightWrist: [-0.55, 0.8]])
        case .standAndReach:
            pose([.nose: [0, -1.25], .leftEar: [0.2, -1.32], .rightEar: [-0.2, -1.32],
                  .leftShoulder: [0.5, -0.6], .rightShoulder: [-0.5, -0.6],
                  .leftElbow: [0.55, -1.7], .rightElbow: [-0.55, -1.7], .leftWrist: [0.3, -2.5], .rightWrist: [-0.3, -2.5]])
        }
    }
}
