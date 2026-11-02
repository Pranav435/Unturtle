// The Autopilot script as data (invite, Break room, "Keep going", summary, Done). The App runs it through Session
// actions and view state, prints "MARK <name> <seconds>", and fails on any 60 s wait.

public enum Autopilot {
    public enum Condition: Sendable, Equatable {
        case mode(SessionMode)
        case level(Int)
        case detectorAway
        /// The guided Break finished its first move and asks "Keep going?".
        case keepGoingAsked
        /// The guided Break reached its summary.
        case summary
    }

    public enum Action: Sendable, Equatable {
        case session(SessionAction)
        /// Expand "Why am I seeing this?" on the Break suggestion.
        case openWhy
        /// Open the Today window.
        case openToday
    }

    public struct Step: Sendable, Equatable {
        /// Real seconds to wait before checking `waitFor`.
        public var delay: Double
        public var waitFor: Condition?
        public var action: Action?
        /// Printed as "MARK <mark> <seconds since start>" once the action ran.
        public var mark: String

        public init(delay: Double, waitFor: Condition?, action: Action?, mark: String) {
            self.delay = delay; self.waitFor = waitFor; self.action = action; self.mark = mark
        }
    }

    public static let timeout: Double = 60

    public static let steps: [Step] = [
        Step(delay: 1.8, waitFor: nil, action: .session(.consent), mark: "consent"),
        Step(delay: 0, waitFor: .mode(.monitoring), action: nil, mark: "calibrated"),
        Step(delay: 0, waitFor: .level(1), action: nil, mark: "level1"),
        Step(delay: 0, waitFor: .level(2), action: nil, mark: "level2"),
        Step(delay: 1.4, waitFor: nil, action: .session(.dismissNudge), mark: "dismissed"),
        // That Posture is quiet for 5 min; the next nudge is a normal one (DECISIONS 33).
        Step(delay: 0, waitFor: .level(1), action: nil, mark: "level1-again"),
        Step(delay: 0.6, waitFor: nil, action: .session(.dismissNudge), mark: "dismissed-again"),
        // Two dismissals within the hour: the next prompt is a Break suggestion.
        Step(delay: 0, waitFor: .level(3), action: nil, mark: "level3"),
        Step(delay: 1.3, waitFor: nil, action: .openWhy, mark: "why"),
        Step(delay: 3.6, waitFor: nil, action: .session(.startBreak), mark: "break"),
        // The Break room: after the first move (done or moved on) it asks "Keep going?".
        Step(delay: 0, waitFor: .keepGoingAsked, action: nil, mark: "first-move"),
        Step(delay: 1.2, waitFor: nil, action: .session(.keepGoing), mark: "keep-going"),
        Step(delay: 0, waitFor: .summary, action: nil, mark: "summary"),
        Step(delay: 1.6, waitFor: nil, action: .session(.endBreak(took: true)), mark: "confirmed"),
        Step(delay: 2.4, waitFor: nil, action: .session(.toggleMeeting), mark: "meeting-on"),
        Step(delay: 2.4, waitFor: nil, action: .session(.toggleMeeting), mark: "meeting-off"),
        Step(delay: 0.9, waitFor: nil, action: .openToday, mark: "today"),
        Step(delay: 4.6, waitFor: nil, action: nil, mark: "end"),
    ]

    /// Whether `condition` holds for `session` right now.
    public static func isMet(_ condition: Condition, by session: Session) -> Bool {
        switch condition {
        case .mode(let m): session.mode == m
        case .level(let l): session.policy.level == l
        case .detectorAway: session.detector?.state == .away
        case .keepGoingAsked: session.guided?.phase == .keepGoing
        case .summary: session.guided?.phase == .summary
        }
    }
}
