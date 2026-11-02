import Foundation
import UnturtleCore

// A parametric seated person: what Vision would report for someone at a laptop.
// Proportions follow docs/spike-vision-2.md (face height ≈ 0.57 × shoulder width).
// Lengths below are in frame-height units; x is divided by the aspect on the way out.

public struct SyntheticPerson: Sendable, Equatable {
    /// Shoulder midpoint, x as a fraction of the frame width, y of its height.
    public var x = 0.5
    public var shY = 0.78
    /// Face box height at the Baseline.
    public var faceH = 0.22
    /// Shoulder width ÷ face height (another person has other proportions).
    public var build = 1.75
    public var aspect = 4.0 / 3.0
    public var confidence = 0.8

    /// Fraction the head sits lower over the shoulders.
    public var headDrop = 0.0
    /// Fraction bigger in frame (closer to the camera), scaled about the shoulders.
    public var leanIn = 0.0
    /// Shoulders lower, in face heights.
    public var sink = 0.0
    /// Shoulder tilt in degrees; the head rolls half as much.
    public var sideLean = 0.0
    /// Degrees. Pitch rises with the chin going down.
    public var yaw = -10.0
    public var pitch = 2.0
    public var roll = 0.0
    public var wristNearFace = false
    public var armsUp = false
    /// No face box (Vision missed it).
    public var faceHidden = false

    public init() {}

    /// The same person, some other way.
    public func with(_ change: (inout SyntheticPerson) -> Void) -> SyntheticPerson {
        var p = self
        change(&p)
        return p
    }

    public func landmarks<R: RandomNumberGenerator>(noise sigma: Double = 0, using rng: inout R) -> Landmarks {
        let k = 1 + leanIn, f = faceH * k
        let sw = build * f
        let cx = x * aspect, cy = shY + sink * faceH
        let th = sideLean * Double.pi / 180
        let ear = 1.4 * f * (1 - headDrop), nose = 1.15 * f * (1 - headDrop)
        let elbowsY = armsUp ? cy - 0.8 * f : cy + 0.9 * f
        let wristsY = armsUp ? cy - 2.0 * f : cy + 1.0 * f
        var pts: [Landmarks.Joint: (Double, Double)] = [
            .leftShoulder: (cx - sw / 2 * cos(th), cy - sw / 2 * sin(th)),
            .rightShoulder: (cx + sw / 2 * cos(th), cy + sw / 2 * sin(th)),
            .leftEar: (cx - 0.35 * f, cy - ear),
            .rightEar: (cx + 0.35 * f, cy - ear),
            .nose: (cx, cy - nose),
            .leftElbow: (cx - 0.6 * sw, elbowsY),
            .rightElbow: (cx + 0.6 * sw, elbowsY),
            .leftWrist: (cx - (armsUp ? 0.9 : 0.4) * sw, wristsY),
            .rightWrist: (cx + (armsUp ? 0.9 : 0.4) * sw, wristsY),
        ]
        if wristNearFace { pts[.rightWrist] = (cx + 0.3 * f, cy - nose + 0.5 * f) }
        func n() -> Double { sigma > 0 ? Self.gaussian(using: &rng) * sigma : 0 }
        var out: [Landmarks.Joint: Landmarks.Point] = [:]
        for (j, p) in pts {
            out[j] = Landmarks.Point(x: p.0 / aspect + n(), y: p.1 + n(), confidence: confidence)
        }
        return Landmarks(out)
    }

    public func face<R: RandomNumberGenerator>(noise sigma: Double = 0, using rng: inout R) -> FaceBox? {
        guard !faceHidden else { return nil }
        let k = 1 + leanIn, f = faceH * k
        let cx = x * aspect, cy = shY + sink * faceH - 1.25 * f * (1 - headDrop)
        let w = 0.8 * f
        func n() -> Double { sigma > 0 ? Self.gaussian(using: &rng) * sigma : 0 }
        return FaceBox(x: (cx - w / 2) / aspect + n(), y: cy - f / 2 + n(), w: w / aspect, h: f + n(),
                       roll: roll + sideLean / 2 + n() * 300, yaw: yaw + n() * 300, pitch: pitch + n() * 300, confidence: 0.9)
    }

    /// Box-Muller.
    static func gaussian<R: RandomNumberGenerator>(using rng: inout R) -> Double {
        let u = Double.random(in: Double.ulpOfOne..<1, using: &rng), v = Double.random(in: 0..<1, using: &rng)
        return sqrt(-2 * log(u)) * cos(2 * Double.pi * v)
    }
}

/// A small seeded generator, so replays are repeatable.
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
