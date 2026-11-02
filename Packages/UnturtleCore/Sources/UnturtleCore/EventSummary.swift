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
    }

    public var bucket: String
    public var level: Int
    public var action: Action

    public init(bucket: String, level: Int, action: Action) {
        self.bucket = bucket; self.level = level; self.action = action
    }
}

public struct TodayStats: Sendable, Equatable {
    public var prompts = 0
    public var breaks = 0
    public var snoozed = 0
    public var dismissed = 0
    public var wrong = 0
    /// Nudges that cleared because the user sat back up.
    public var corrected = 0

    public init() {}
}
