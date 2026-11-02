import Foundation

// Phase 5 (DECISIONS 66, 67, 70–72): how often Unturtle prompts. Balanced is the Phase 2–4 timing; Gentle
// comes about half as often and Persistent about twice. Settings → Prompts picks a preset or
// sets each value from a menu; any value off a preset is Custom.

public struct PromptTiming: Sendable, Equatable, Codable {
    public enum Preset: String, Sendable, CaseIterable, Codable {
        case gentle, balanced, persistent
    }

    /// The Trigger window: seconds past a Line before the Nudge.
    public var nudgeAfter: Double
    /// Seconds from the Nudge to the Chime; nil: never.
    public var chimeAfter: Double?
    /// Seconds from the Nudge to the Break invite; nil: the Ladder stops before it.
    public var inviteAfter: Double?
    /// At most one Break invite this often.
    public var inviteGap: Double
    /// Quiet after a finished or skipped Break.
    public var quietAfterBreak: Double
    /// How long "Later" lasts.
    public var later: Double
    /// A dismissed Nudge's Posture stays quiet this long.
    public var nudgeQuiet: Double
    /// Quiet after dismissing a Break invite; three times as long after the second.
    public var breakQuiet: Double

    public init(nudgeAfter: Double = 20, chimeAfter: Double? = 30, inviteAfter: Double? = 90, inviteGap: Double = 30 * 60,
                quietAfterBreak: Double = 10 * 60, later: Double = 20 * 60, nudgeQuiet: Double = 5 * 60, breakQuiet: Double = 15 * 60) {
        self.nudgeAfter = nudgeAfter; self.chimeAfter = chimeAfter; self.inviteAfter = inviteAfter
        self.inviteGap = inviteGap; self.quietAfterBreak = quietAfterBreak; self.later = later
        self.nudgeQuiet = nudgeQuiet; self.breakQuiet = breakQuiet
    }

    /// The short Trigger window, for a Posture twice past its Line.
    public var farAfter: Double { max(3, nudgeAfter / 4) }

    public static let balanced = PromptTiming()
    public static let gentle = PromptTiming(nudgeAfter: 40, chimeAfter: 60, inviteAfter: 180, inviteGap: 45 * 60,
                                            quietAfterBreak: 15 * 60, later: 30 * 60, nudgeQuiet: 10 * 60, breakQuiet: 20 * 60)
    public static let persistent = PromptTiming(nudgeAfter: 10, chimeAfter: 15, inviteAfter: 45, inviteGap: 20 * 60,
                                                quietAfterBreak: 5 * 60, later: 10 * 60, nudgeQuiet: 3 * 60, breakQuiet: 10 * 60)

    public static func preset(_ p: Preset) -> PromptTiming {
        switch p {
        case .gentle: gentle
        case .balanced: balanced
        case .persistent: persistent
        }
    }

    /// The preset these values are, or nil for Custom.
    public var preset: Preset? { Preset.allCases.first { Self.preset($0) == self } }

    // The Customize menus. Every preset value is one of them.
    public static let nudgeChoices: [Double] = [10, 20, 40, 60]
    public static let chimeChoices: [Double?] = [15, 30, 60, nil]
    public static let inviteChoices: [Double?] = [45, 90, 180, nil]
    public static let gapChoices: [Double] = [20, 30, 45, 60].map { $0 * 60 }
    public static let quietAfterBreakChoices: [Double] = [5, 10, 15, 20].map { $0 * 60 }
    public static let laterChoices: [Double] = [10, 20, 30, 45].map { $0 * 60 }
    public static let nudgeQuietChoices: [Double] = [3, 5, 10, 15].map { $0 * 60 }
    public static let breakQuietChoices: [Double] = [10, 15, 20, 30].map { $0 * 60 }

    /// "20 s", "90 s", "3 min", "30 min": for Policy log notes.
    public static func span(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s >= 120 && s % 60 == 0 ? "\(s / 60) min" : "\(s) s"
    }
}
