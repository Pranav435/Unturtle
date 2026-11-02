import Foundation

// DECISIONS 24 and the launch check (ADR 0006): is the camera still where the Baseline was taken?
// A background shift ≥ 4% of the width on three checks in a row, to about the same place, means it
// moved, counted only where the background really lines up at that shift. With a saved Baseline,
// the user must also look like it for 5 s within the first 30 s of being seen after launch.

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
    /// The shifted background must line up this well to count. When the user leans in or slouches,
    /// little background is left and the mask can miss part of them; with the camera still, the
    /// best far shift then lined up at 0.80 or less on the stock clip. Real moves of 4–10% lined up
    /// at 0.96 or more, and an 18% pan, with much of the background gone, at 0.85–0.99.
    public static let matchFloor = 0.85
    /// ...and better than it does unshifted, so a repeating pattern or a blank wall can't count.
    public static let gainFloor = 0.05
    public static let inARow = 3
    /// A moved camera stays put: each check in a run lands within this of the last (fraction of the
    /// width). A stray match lands somewhere new each time.
    public static let runSpread = 0.03
    public static let launchSeconds = 5.0
    /// A slouch can read like a moved camera, but it comes and goes: say "different" only after
    /// this much seen time without one stretch of `launchSeconds` that matches. A slouching user
    /// is nudged first (20 s) and sits up; a moved camera is asked about before any chime.
    public static let launchPatience = 30.0
    /// Give up on the launch check after this much monitoring without enough samples.
    public static let launchGiveUp = 60.0

    public private(set) var prompt: Prompt?
    private var over = 0
    private var lastMoved: BackgroundCheck?
    private var launchPending: Bool
    /// The last `launchSeconds` of seen samples, each with the seen time it arrived at.
    private var launchSamples: [(seen: Double, g: Geometry)] = []
    private var launchSeen = 0.0
    private var launchElapsed = 0.0

    public init(launchCheck: Bool = false) {
        launchPending = launchCheck
    }

    public var checkingLaunch: Bool { launchPending }

    /// Whether one check says the camera moved: a far shift where the background lines up.
    public static func moved(_ c: BackgroundCheck) -> Bool {
        c.shift >= shiftLimit && c.match >= matchFloor && c.match - c.still >= gainFloor
    }

    /// One background check. Returns true when it raises the prompt.
    public mutating func background(_ c: BackgroundCheck) -> Bool {
        guard prompt == nil else { return false }
        if Self.moved(c) {
            let same = lastMoved.map { ($0.dx - c.dx) * ($0.dx - c.dx) + ($0.dy - c.dy) * ($0.dy - c.dy) <= Self.runSpread * Self.runSpread } ?? false
            over = same ? over + 1 : 1
            lastMoved = c
        } else {
            over = 0
            lastMoved = nil
        }
        guard over >= Self.inARow else { return false }
        prompt = .moved
        return true
    }

    /// Feeds the launch check. Returns its verdict once, then nil.
    public mutating func launch(_ g: Geometry?, base: Baseline, dtSim: Double) -> Launch? {
        guard launchPending else { return nil }
        launchElapsed += dtSim
        var added = false
        if let g, g.sw != nil, !g.wristNearFace, !g.armsUp {
            launchSeen += dtSim
            launchSamples.append((launchSeen, g))
            while let first = launchSamples.first, first.seen <= launchSeen - Self.launchSeconds { launchSamples.removeFirst() }
            added = true
        }
        if launchSeen < Self.launchSeconds {
            guard launchElapsed >= Self.launchGiveUp else { return nil }
            launchPending = false
            return .matches
        }
        guard added else { return nil }
        if Self.looksLike(base.calibrated, launchSamples.map(\.g)) {
            launchPending = false
            return .matches
        }
        guard launchSeen >= Self.launchPatience else { return nil }
        launchPending = false
        prompt = .looksDifferent
        return .different
    }

    /// Whether these samples sit where the Baseline was taken: shoulders within 0.15 across and
    /// 0.12 down, size within 0.75–1.33×.
    private static func looksLike(_ r: PostureRefs, _ samples: [Geometry]) -> Bool {
        let x = median(samples.compactMap(\.shX)), y = median(samples.compactMap(\.shY))
        let faces = samples.compactMap(\.faceH)
        let size = r.faceH != nil && faces.count * 2 >= samples.count
            ? median(faces) / r.faceH! : median(samples.compactMap(\.sw)) / r.sw
        return abs(x - r.shX) <= 0.15 && abs(y - r.shY) <= 0.12 && (0.75...1.33).contains(size)
    }

    /// The user answered the prompt (or re-baselined).
    public mutating func clear() {
        prompt = nil
        over = 0
        lastMoved = nil
        launchPending = false
    }
}
