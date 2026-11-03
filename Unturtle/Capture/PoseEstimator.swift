import CoreVideo
import Foundation
import UnturtleCore
import Vision

/// Vision body pose + face rectangles → values, on the capture queue. Not thread-safe; one queue only.
nonisolated final class PoseEstimator {
    private let bodyRequest = VNDetectHumanBodyPoseRequest()
    private let faceRequest: VNDetectFaceRectanglesRequest = {
        let r = VNDetectFaceRectanglesRequest()
        r.revision = VNDetectFaceRectanglesRequestRevision3  // has pitch
        return r
    }()

    private static let joints: [(Landmarks.Joint, VNHumanBodyPoseObservation.JointName)] = [
        (.nose, .nose), (.leftEar, .leftEar), (.rightEar, .rightEar),
        (.leftShoulder, .leftShoulder), (.rightShoulder, .rightShoulder),
        (.leftElbow, .leftElbow), (.rightElbow, .rightElbow),
        (.leftWrist, .leftWrist), (.rightWrist, .rightWrist),
    ]

    /// Every body and face in one frame. Bodies are in no particular order. nil if Vision failed:
    /// that frame says nothing, which isn't the same as nobody in it.
    func analyse(_ buffer: CVPixelBuffer) -> (people: [Landmarks], faces: [FaceBox])? {
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        do { try handler.perform([bodyRequest, faceRequest]) } catch { return nil }
        let people = (bodyRequest.results ?? []).compactMap(Self.landmarks)
        let faces = (faceRequest.results ?? []).map(Self.faceBox)
        return (people, faces)
    }

    private static func landmarks(_ o: VNHumanBodyPoseObservation) -> Landmarks? {
        guard let points = try? o.recognizedPoints(.all) else { return nil }
        var mapped: [Landmarks.Joint: Landmarks.Point] = [:]
        for (joint, name) in joints {
            guard let p = points[name] else { continue }
            // Vision's origin is lower-left; Landmarks are top-left (y' = 1 − y).
            mapped[joint] = Landmarks.Point(x: Double(p.location.x), y: 1 - Double(p.location.y), confidence: Double(p.confidence))
        }
        return Landmarks(mapped)
    }

    private static func faceBox(_ o: VNFaceObservation) -> FaceBox {
        let b = o.boundingBox
        func degrees(_ n: NSNumber?) -> Double? { n.map { $0.doubleValue * 180 / .pi } }
        return FaceBox(
            x: Double(b.minX), y: 1 - Double(b.minY + b.height), w: Double(b.width), h: Double(b.height),
            roll: degrees(o.roll), yaw: degrees(o.yaw), pitch: degrees(o.pitch),
            confidence: Double(o.confidence)
        )
    }
}
