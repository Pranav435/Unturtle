import Foundation

// DECISIONS 55: Calibration counts only while it can see the user, and says the one thing
// stopping it. Read from the same Geometry the count uses, so the reason is the real one.
//
// Layout: the camera image is not mirrored, so the user's own left is at larger x. Someone at
// the image's small-x edge gets back to the middle by moving toward their own left.

/// Why Calibration isn't counting this moment, most fixable first.
public enum FramingIssue: String, Sendable, Equatable, CaseIterable {
    /// Nobody in view.
    case notSeen
    /// A hand near the face, or arms raised.
    case handsUp
    /// Near the edge of the picture: move toward your own left or right.
    case moveLeft, moveRight
    /// The face fills a big part of the picture.
    case tooClose
    /// The face is seen and the shoulders would sit below the picture.
    case shouldersLow
    /// Seen, but the shoulders aren't clear (light, or a top that blends into the background).
    case unclear

    /// The face (or shoulder) centre in the outer 20% of the width counts as off to the side.
    static let edge = 0.2
    /// Matches `SetupHint.closeFaceH`.
    static let closeFaceH = 0.42
    /// The shoulder line sits about this many face heights below the face centre (`SubjectTracker`).
    static let shoulderDrop = 1.6

    /// The reason a frame doesn't count. Call it only for a frame that doesn't.
    public static func of(_ g: Geometry?) -> FramingIssue {
        guard let g, g.faceH != nil || g.sw != nil || g.noseY != nil else { return .notSeen }
        if g.wristNearFace || g.armsUp { return .handsUp }
        if let cx = g.faceX ?? g.shX {
            let f = cx / g.aspect
            if f < edge { return .moveLeft }
            if f > 1 - edge { return .moveRight }
        }
        if let h = g.faceH, h >= closeFaceH { return .tooClose }
        if g.sw == nil, let h = g.faceH, let fy = g.faceY, fy + shoulderDrop * h > 0.95 { return .shouldersLow }
        return .unclear
    }
}
