// The seam between the App target and UnturtleCore.
// Points are normalised to [0, 1] with a TOP-LEFT origin (Vision's y already
// flipped by the App), so the prototype's pose.js math ports unchanged.
// Pixel buffers never cross this seam; only this value does.

public struct Landmarks: Sendable, Equatable {
    public enum Joint: Int, CaseIterable, Sendable {
        case nose, leftEar, rightEar, leftShoulder, rightShoulder, leftElbow, rightElbow, leftWrist, rightWrist
    }

    public struct Point: Sendable, Equatable {
        public var x: Double
        public var y: Double
        /// 0...1. A joint Vision didn't find has confidence 0.
        public var confidence: Double

        public init(x: Double, y: Double, confidence: Double) {
            self.x = x
            self.y = y
            self.confidence = confidence
        }

        public static let missing = Point(x: 0, y: 0, confidence: 0)
    }

    /// Indexed by `Joint.rawValue`; always `Joint.allCases.count` long.
    public private(set) var points: [Point]

    public init(_ points: [Joint: Point]) {
        self.points = Joint.allCases.map { points[$0] ?? .missing }
    }

    public subscript(_ joint: Joint) -> Point {
        get { points[joint.rawValue] }
        set { points[joint.rawValue] = newValue }
    }
}
