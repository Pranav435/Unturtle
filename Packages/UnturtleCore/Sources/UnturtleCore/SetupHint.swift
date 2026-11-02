import Foundation

// Phase 3 (DECISION 49): a one-time hint on the Calibration Done step, from the comfortable pose.
// Starting values (docs/phase3-design.md); screenLow wins when both apply.

public enum SetupHint: String, Sendable, Equatable, Codable {
    case screenLow, sittingClose

    /// Comfortable face pitch at or beyond this many degrees chin-down. The code's convention
    /// (PostureMeter's chin down) is that pitch rises with the chin going down.
    static let lowPitch = 15.0
    /// The nose in the bottom 40% of the frame.
    static let lowNoseY = 0.6
    /// Face height as a fraction of the frame height.
    static let closeFaceH = 0.42

    public static func from(_ b: Baseline) -> SetupHint? {
        let r = b.calibrated
        if let pitch = r.pitch, pitch >= lowPitch { return .screenLow }
        // The nose's frame height from the shoulders: shY - headNose × scale (face height when seen).
        if let nose = r.headNose, nose > 0, nose * b.unit <= r.shY, r.shY - nose * b.unit >= lowNoseY { return .screenLow }
        if let h = r.faceH, h >= closeFaceH { return .sittingClose }
        return nil
    }
}
