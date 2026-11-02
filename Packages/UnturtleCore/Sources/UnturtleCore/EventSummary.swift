// What history keeps about one prompt: a 5-minute bucket, a level, what the user did.

public struct EventSummary: Codable, Sendable, Equatable {
    public enum Action: String, Codable, Sendable, Equatable {
        case shown
        case dismissed
        case markedWrong = "marked wrong"
        case snoozed
        case accepted
        case confirmedByYou = "confirmed by you"
        case skipped
        /// The user sat back up and the Nudge cleared on its own.
        case corrected = "sat back up"
        /// The Sitting clock's stand invite was shown.
        case longSitInvite = "long sit invite"
    }

    public var bucket: String
    public var level: Int
    public var action: Action
    /// A finished guided Break: moves matched out of moves in the routine. Optional so older JSON decodes.
    public var matched: Int?
    public var total: Int?

    public init(bucket: String, level: Int, action: Action, matched: Int? = nil, total: Int? = nil) {
        self.bucket = bucket; self.level = level; self.action = action
        self.matched = matched; self.total = total
    }
}

public struct TodayStats: Codable, Sendable, Equatable {
    public var prompts = 0
    public var breaks = 0
    public var snoozed = 0
    public var dismissed = 0
    public var wrong = 0
    /// Nudges that cleared because the user sat back up.
    public var corrected = 0

    public init() {}
}
