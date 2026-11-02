import Foundation

// DECISIONS 24 and the launch check (ADR 0006): is the camera still where the Baseline was taken?
// A background shift ≥ 4% of the width on three checks in a row means it moved. With a saved
// Baseline, the first 5 s of steady samples after launch must also look like it.

public struct SceneCheck: Sendable {
    public enum Prompt: String, Sendable, Equatable {
        /// The background moved.
        case moved
        /// The first seconds after launch don't match the saved Baseline.
        case looksDifferent
    }

    public enum Launch: Sendable, Equatable {
        case matches, different
    }

    public static let shiftLimit = 0.04
    public static let inARow = 3
    public static let launchSeconds = 5.0
    /// Give up on the launch check after this much monitoring without enough samples.
    public static let launchGiveUp = 60.0

    public private(set) var prompt: Prompt?
    private var over = 0
    private var launchPending: Bool
    private var launchSamples: [Geometry] = []
    private var launchSeen = 0.0
    private var launchElapsed = 0.0

    public init(launchCheck: Bool = false) {
        launchPending = launchCheck
    }

    public var checkingLaunch: Bool { launchPending }

    /// One background check. Returns true when it raises the prompt.
    public mutating func background(_ c: BackgroundCheck) -> Bool {
        guard prompt == nil else { return false }
        over = c.shift >= Self.shiftLimit ? over + 1 : 0
        guard over >= Self.inARow else { return false }
        prompt = .moved
        return true
    }

    /// Feeds the launch check. Returns its verdict once, then nil.
    public mutating func launch(_ g: Geometry?, base: Baseline, dtSim: Double) -> Launch? {
        guard launchPending else { return nil }
        launchElapsed += dtSim
        if let g, g.sw != nil, !g.wristNearFace, !g.armsUp {
            launchSamples.append(g)
            launchSeen += dtSim
        }
        if launchSeen < Self.launchSeconds {
            guard launchElapsed >= Self.launchGiveUp else { return nil }
            launchPending = false
            return .matches
        }
        launchPending = false
        let r = base.calibrated
        let x = median(launchSamples.compactMap(\.shX)), y = median(launchSamples.compactMap(\.shY))
        let faces = launchSamples.compactMap(\.faceH)
        let size = r.faceH != nil && faces.count * 2 >= launchSamples.count
            ? median(faces) / r.faceH! : median(launchSamples.compactMap(\.sw)) / r.sw
        if abs(x - r.shX) > 0.15 || abs(y - r.shY) > 0.12 || !(0.75...1.33).contains(size) {
            prompt = .looksDifferent
            return .different
        }
        return .matches
    }

    /// The user answered the prompt (or re-baselined).
    public mutating func clear() {
        prompt = nil
        over = 0
        launchPending = false
    }
}
