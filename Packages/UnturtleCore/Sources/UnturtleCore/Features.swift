import Foundation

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
        guard let lm = landmarks else { return nil }
        let nose = lm[.nose], lE = lm[.leftEar], rE = lm[.rightEar], lS = lm[.leftShoulder], rS = lm[.rightShoulder]
        let vis = min(nose.confidence, lS.confidence, rS.confidence, max(lE.confidence, rE.confidence))
        let sw = hypot(lS.x - rS.x, lS.y - rS.y)
        let shY = (lS.y + rS.y) / 2
        let lOK = lE.confidence >= gates.singleEar, rOK = rE.confidence >= gates.singleEar
        let earY: Double
        if lOK && !rOK { earY = lE.y } else if rOK && !lOK { earY = rE.y } else { earY = (lE.y + rE.y) / 2 }
        let denom = max(sw, 1e-3)
        let neck = (shY - earY) / denom
        let noseF = (shY - nose.y) / denom
        var tilt = atan2(rS.y - lS.y, rS.x - lS.x) * 180 / Double.pi
        if tilt > 90 { tilt -= 180 }
        if tilt < -90 { tilt += 180 }
        let plausible = sw > 0.04 && neck > 0.15 && neck < 2.5 && noseF > 0.05 && shY < 0.97
        return Features(neck: neck, nose: noseF, tilt: tilt, sw: sw, shY: shY, vis: vis, plausible: plausible)
    }
}
