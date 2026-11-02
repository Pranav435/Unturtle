// FeatureExtractor: pose.js features(), with confidences in place of MediaPipe visibility.

/// Confidence gates, chosen from docs/spike-vision.md for Vision.
public struct Gates: Sendable, Equatable {
    /// A steady sample / a confident detector frame needs `vis > steady` (MediaPipe used 0.6).
    public var steady: Double
    /// "Stood" needs `vis > stood` (MediaPipe used 0.5).
    public var stood: Double
    /// If exactly one ear has confidence >= this, `earY` uses that ear alone (Mac change).
    public var singleEar: Double

    public init(steady: Double, stood: Double, singleEar: Double) {
        self.steady = steady
        self.stood = stood
        self.singleEar = singleEar
    }

    public static let vision = Gates(steady: 0.4, stood: 0.3, singleEar: 0.4)
    /// The prototype's gates. Used by the JS parity tests. `singleEar` above 1 disables the fallback.
    public static let mediaPipe = Gates(steady: 0.6, stood: 0.5, singleEar: 2)
}

public struct Features: Sendable, Equatable {
    public var neck: Double
    public var nose: Double
    public var tilt: Double
    public var sw: Double
    public var shY: Double
    public var vis: Double
    public var plausible: Bool

    public init(neck: Double, nose: Double, tilt: Double, sw: Double, shY: Double, vis: Double, plausible: Bool) {
        self.neck = neck; self.nose = nose; self.tilt = tilt; self.sw = sw; self.shY = shY; self.vis = vis; self.plausible = plausible
    }
}

public enum FeatureExtractor {
    /// nil in, nil out. Otherwise pose.js:42-56 exactly, plus the single-ear fallback.
    public static func features(_ landmarks: Landmarks?, gates: Gates = .vision) -> Features? {
        fatalError("Track A")
    }
}
