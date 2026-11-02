import Foundation
@testable import UnturtleCore

/// Renders a GhostPose (camera frame, user's left at +x, shoulder-width units) into the values the
/// App hands Core, via the same GeometryReader path, so tests can ask "would the camera see this?".
enum MoveRig {
    static let aspect = 4.0 / 3.0
    /// Shoulder width and shoulder height in frame-height units; face height ≈ 0.57 shoulder widths.
    static let sw = 0.40
    static let shY = 0.75
    static let faceH = 0.57 * sw
    /// The camera sits off-axis, so the neutral yaw is not zero.
    static let neutralYaw = -10.0

    typealias J = Landmarks.Joint

    /// A hand-written seated neutral pose, independent of the Ghost library.
    static var neutral: [J: SIMD2<Double>] {
        [.nose: [0, -0.66], .leftEar: [0.22, -0.8], .rightEar: [-0.22, -0.8],
         .leftShoulder: [0.5, 0], .rightShoulder: [-0.5, 0],
         .leftElbow: [0.6, 0.8], .rightElbow: [-0.6, 0.8],
         .leftWrist: [0.35, 1.3], .rightWrist: [-0.35, 1.3]]
    }

    struct Rendered {
        var landmarks: Landmarks
        var face: FaceBox
        var geometry: Geometry
    }

    static func render(_ joints: [J: SIMD2<Double>], roll: Double = 0, yaw: Double = 0, confidence: Double = 0.8) -> Rendered {
        var pts: [J: Landmarks.Point] = [:]
        for (j, p) in joints {
            pts[j] = Landmarks.Point(x: (0.5 * aspect + p.x * sw) / aspect, y: shY + p.y * sw, confidence: confidence)
        }
        let lm = Landmarks(pts)
        let nose = joints[.nose] ?? [0, -0.66], earY = ((joints[.leftEar]?.y ?? -0.8) + (joints[.rightEar]?.y ?? -0.8)) / 2
        let cx = 0.5 * aspect + nose.x * sw, cy = shY + (nose.y + earY) / 2 * sw
        let face = FaceBox(x: (cx - 0.4 * faceH) / aspect, y: cy - faceH / 2, w: 0.8 * faceH / aspect, h: faceH,
                           roll: roll, yaw: neutralYaw + yaw, pitch: 2, confidence: 0.9)
        var reader = GeometryReader()
        return Rendered(landmarks: lm, face: face, geometry: reader.read(lm, face: face, aspect: aspect, dt: 1))
    }

    /// Roll and yaw for a user turning `degrees` toward their own left (negative = right), through the sign constants.
    static func render(_ joints: [J: SIMD2<Double>], tiltLeft: Double = 0, turnLeft: Double = 0) -> Rendered {
        render(joints, roll: tiltLeft * MoveCheck.rollSignLeft, yaw: turnLeft * MoveCheck.yawSignLeft)
    }

    /// A Baseline calibrated on the neutral pose.
    static let base: Baseline = {
        var c = BaselineCalibrator(kind: .rebaseline)
        let g = render(neutral).geometry
        while c.step != .done { _ = c.add(g, dtSim: 0.1) }
        return c.baseline()!
    }()

    static func fit(_ id: MoveID, _ r: Rendered?, stood: Bool = false, away: Bool = false) -> MoveFit {
        MoveCheck.fit(id, g: r?.geometry, lm: r?.landmarks, base: base, stood: stood, away: away)
    }

    /// The neutral pose with some joints replaced.
    static func neutral(_ edits: [J: SIMD2<Double>]) -> [J: SIMD2<Double>] {
        neutral.merging(edits) { $1 }
    }
}
