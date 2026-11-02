// The Phase 2 seam: one analysed camera frame, as values only.
// Points and boxes are normalised to [0, 1] with a TOP-LEFT origin (the App flips Vision's y).
// `aspect` (width / height) lets Core turn x into height units, so distances and angles are true.
// Pixel buffers never cross this seam (ADR 0006: the background check sends a number, not an image).

/// One face from `VNDetectFaceRectanglesRequest`.
public struct FaceBox: Sendable, Equatable {
    /// Top-left corner and size, normalised, top-left origin.
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double
    /// Degrees (Vision reports radians; the App converts). nil when Vision gave none.
    public var roll: Double?
    public var yaw: Double?
    public var pitch: Double?
    public var confidence: Double

    public init(x: Double, y: Double, w: Double, h: Double, roll: Double? = nil, yaw: Double? = nil, pitch: Double? = nil, confidence: Double = 1) {
        self.x = x; self.y = y; self.w = w; self.h = h
        self.roll = roll; self.yaw = yaw; self.pitch = pitch
        self.confidence = confidence
    }

    public var midX: Double { x + w / 2 }
    public var midY: Double { y + h / 2 }
}

/// Everything Vision found in one analysed frame.
public struct PoseFrame: Sendable, Equatable {
    /// Host time in seconds (CACurrentMediaTime) when the frame was analysed. Increases.
    public var t: Double
    /// Frame width / height.
    public var aspect: Double
    /// Every body Vision found, in no particular order.
    public var people: [Landmarks]
    /// Every face Vision found, in no particular order.
    public var faces: [FaceBox]

    public init(t: Double, aspect: Double = 4.0 / 3.0, people: [Landmarks], faces: [FaceBox] = []) {
        self.t = t; self.aspect = aspect; self.people = people; self.faces = faces
    }
}

/// One camera-moved check (ADR 0006): where the background lines up best with the reference,
/// people masked out, and how well. Correlations are zero-mean normalised, −1…1.
public struct BackgroundCheck: Sendable, Equatable {
    /// Host time in seconds.
    public var t: Double
    /// Translation of the best match, as fractions of the frame width (x right, y down).
    public var dx: Double
    public var dy: Double
    /// How well the background lines up at that translation.
    public var match: Double
    /// How well it lines up with no translation.
    public var still: Double

    public init(t: Double, dx: Double, dy: Double, match: Double, still: Double) {
        self.t = t; self.dx = dx; self.dy = dy; self.match = match; self.still = still
    }

    /// Translation magnitude as a fraction of the frame width.
    public var shift: Double { (dx * dx + dy * dy).squareRoot() }
}
