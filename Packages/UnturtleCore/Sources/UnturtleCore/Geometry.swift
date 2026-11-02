import Foundation

// What one smoothed frame of the tracked user looks like. Lengths are in frame-height
// units (x is multiplied by the frame's aspect), so distances and angles are true.

/// Confidence gates (ADR 0001, Phase 2 update).
public struct Gates: Sendable, Equatable {
    /// A joint counts at confidence ≥ this.
    public var joint: Double
    /// An ear counts at confidence ≥ this.
    public var ear: Double

    public init(joint: Double, ear: Double) {
        self.joint = joint; self.ear = ear
    }

    public static let vision = Gates(joint: 0.35, ear: 0.4)
}

/// Which ear the head height is read from (DECISIONS 18: sticky).
public enum EarSource: String, Codable, Sendable, CaseIterable, CodingKeyRepresentable {
    case both, left, right
}

public struct Geometry: Sendable, Equatable {
    /// Shoulder midpoint and width. nil unless both shoulders are seen.
    public var shX: Double?
    public var shY: Double?
    public var sw: Double?
    /// Shoulder line, degrees in −90...90.
    public var tilt: Double?
    public var noseY: Double?
    /// Ear height for every source seen this frame.
    public var earY: [EarSource: Double] = [:]
    /// The sticky choice among `earY`'s sources.
    public var ear: EarSource = .both
    /// The tracked face: centre and height.
    public var faceX: Double?
    public var faceY: Double?
    public var faceH: Double?
    /// Degrees.
    public var roll: Double?
    public var yaw: Double?
    public var pitch: Double?
    public var wristNearFace = false
    public var armsUp = false
    /// Lowest confidence of the nose and shoulders, for display.
    public var confidence: Double = 0
    /// Frame width ÷ height; x values run 0…aspect.
    public var aspect: Double = 4.0 / 3.0

    public init() {}
}

/// Landmarks + face → Geometry. Stateful only for the sticky ear.
public struct GeometryReader: Sendable {
    public let gates: Gates
    /// How long a different ear source must be wanted before switching to it.
    public static let earHold = 0.5
    public private(set) var ear: EarSource = .both
    private var wanted: EarSource = .both
    private var wantedFor: Double = 0

    public init(gates: Gates = .vision) {
        self.gates = gates
    }

    public mutating func reset() { ear = .both; wanted = .both; wantedFor = 0 }

    /// `dt` is the real time since the previous frame.
    public mutating func read(_ lm: Landmarks, face: FaceBox?, aspect: Double, dt: Double) -> Geometry {
        var g = Geometry()
        g.aspect = aspect
        func ok(_ j: Landmarks.Joint) -> Bool { lm[j].confidence >= gates.joint }
        func x(_ j: Landmarks.Joint) -> Double { lm[j].x * aspect }
        let lS = Landmarks.Joint.leftShoulder, rS = Landmarks.Joint.rightShoulder
        if ok(lS) && ok(rS) {
            let dx = x(rS) - x(lS), dy = lm[rS].y - lm[lS].y
            g.shX = (x(lS) + x(rS)) / 2
            g.shY = (lm[lS].y + lm[rS].y) / 2
            g.sw = hypot(dx, dy)
            var tilt = atan2(dy, dx) * 180 / Double.pi
            if tilt > 90 { tilt -= 180 }
            if tilt < -90 { tilt += 180 }
            g.tilt = tilt
        }
        if ok(.nose) { g.noseY = lm[.nose].y }
        let lE = lm[.leftEar].confidence >= gates.ear, rE = lm[.rightEar].confidence >= gates.ear
        if lE { g.earY[.left] = lm[.leftEar].y }
        if rE { g.earY[.right] = lm[.rightEar].y }
        if lE && rE { g.earY[.both] = (lm[.leftEar].y + lm[.rightEar].y) / 2 }
        g.ear = pickEar(lE && rE ? .both : lE ? .left : rE ? .right : nil, dt: dt)
        if let face {
            g.faceX = face.midX * aspect
            g.faceY = face.midY
            g.faceH = face.h
            g.roll = face.roll; g.yaw = face.yaw; g.pitch = face.pitch
        }
        // Hand and arm positions, in face heights (or ~0.55 shoulder widths).
        if let s = g.faceH ?? g.sw.map({ $0 * 0.55 }) {
            let head: (Double, Double)? = g.faceX.flatMap { fx in g.faceY.map { (fx, $0) } }
                ?? (ok(.nose) ? (x(.nose), lm[.nose].y) : nil)
            for w in [Landmarks.Joint.leftWrist, .rightWrist] where ok(w) {
                // A hand at the face is above the shoulder line; one on the keyboard isn't.
                let raised = g.shY.map { lm[w].y < $0 } ?? true
                if let head, raised, hypot(x(w) - head.0, lm[w].y - head.1) < 1.2 * s { g.wristNearFace = true }
                if let shY = g.shY, lm[w].y < shY - 1.0 * s { g.armsUp = true }
            }
            for e in [Landmarks.Joint.leftElbow, .rightElbow] where ok(e) {
                if let shY = g.shY, lm[e].y < shY - 0.3 * s { g.armsUp = true }
            }
        }
        g.confidence = min(lm[.nose].confidence, lm[lS].confidence, lm[rS].confidence)
        return g
    }

    private mutating func pickEar(_ seen: EarSource?, dt: Double) -> EarSource {
        guard let seen, seen != ear else { wantedFor = 0; return ear }
        if seen == wanted { wantedFor += dt } else { wanted = seen; wantedFor = dt }
        if wantedFor >= Self.earHold { ear = seen; wantedFor = 0 }
        return ear
    }
}
