import CoreVideo
import Foundation
import UnturtleCore
import Vision

/// Vision body pose → Landmarks, on the capture queue. Not thread-safe; one queue only.
nonisolated final class PoseEstimator {
    private let request = VNDetectHumanBodyPoseRequest()

    private static let joints: [(Landmarks.Joint, VNHumanBodyPoseObservation.JointName)] = [
        (.nose, .nose), (.leftEar, .leftEar), (.rightEar, .rightEar),
        (.leftShoulder, .leftShoulder), (.rightShoulder, .rightShoulder),
        (.leftElbow, .leftElbow), (.rightElbow, .rightElbow),
        (.leftWrist, .leftWrist), (.rightWrist, .rightWrist),
    ]

    func estimate(_ buffer: CVPixelBuffer) -> Landmarks? {
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        guard let observations = request.results, !observations.isEmpty else { return nil }
        // Several people: keep the one with the widest shoulders.
        let best = observations.max { Self.shoulderWidth($0) < Self.shoulderWidth($1) }!
        guard let points = try? best.recognizedPoints(.all) else { return nil }
        var mapped: [Landmarks.Joint: Landmarks.Point] = [:]
        for (joint, name) in Self.joints {
            guard let p = points[name] else { continue }
            // Vision's origin is lower-left; Landmarks are top-left (y' = 1 − y).
            mapped[joint] = Landmarks.Point(x: Double(p.location.x), y: 1 - Double(p.location.y), confidence: Double(p.confidence))
        }
        return Landmarks(mapped)
    }

    private static func shoulderWidth(_ o: VNHumanBodyPoseObservation) -> Double {
        guard let l = try? o.recognizedPoint(.leftShoulder), let r = try? o.recognizedPoint(.rightShoulder),
              l.confidence > 0, r.confidence > 0 else { return 0 }
        return hypot(Double(l.location.x - r.location.x), Double(l.location.y - r.location.y))
    }
}
