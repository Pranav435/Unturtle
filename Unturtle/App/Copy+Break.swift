import UnturtleCore

/// Strings for the Break invite and the Break room (docs/phase3-design.md, DECISIONS "Invite copy").
extension Copy {
    // Break invite (level 3)
    static let inviteTitlePosture = "Try one 20-second stretch?"
    static let inviteTitleEndurance = "A quick stretch before your usual slouch?"
    static let inviteTitleManual = "Ready for a short stretch?"
    static func inviteTitleLongSit(_ minutes: Int) -> String {
        "You've been sitting for \(minutes) min. Stand up for 20 seconds?"
    }
    static func inviteSubPosture(_ p: Posture?) -> String {
        switch p {
        case .headDrop: "Your head's been low for a while."
        case .leanIn: "You've been leaning in for a while."
        case .sink: "You've been low in your chair for a while."
        case .sideLean: "You've been leaning to one side for a while."
        case nil: "One move, then you choose whether to go on."
        }
    }
    static let inviteSubEndurance = "One move, then you choose whether to go on."
    static let inviteSubLongSit = "One move, then you choose whether to go on."
    static func inviteTitle(_ reason: InviteReason?) -> String {
        switch reason {
        case .longSit(let minutes): inviteTitleLongSit(minutes)
        case .endurance: inviteTitleEndurance
        case .manual: inviteTitleManual
        case .posture, nil: inviteTitlePosture
        }
    }
    static func inviteSub(_ reason: InviteReason?, fallback: Posture?) -> String {
        switch reason {
        case .posture(let p): inviteSubPosture(p)
        case .longSit: inviteSubLongSit
        case .endurance, .manual: inviteSubEndurance
        case nil: inviteSubPosture(fallback)
        }
    }
    static let inviteStart = "Start"
    static let inviteLater = "Later (20 min)"
    static let inviteDismiss = "Dismiss"
    static let inviteWhy = "Why am I seeing this?"

    // Break room HUD
    static func roomMoveOf(_ n: Int, _ total: Int) -> String { "Move \(n) of \(total)" }
    static let roomWatch = "Watch the guide"
    static let roomSkipMove = "Skip move"
    static let roomEndBreak = "End break"
    static let roomMute = "Mute music"
    static let roomUnmute = "Unmute music"
    static let roomHeld = "Held"
    static let roomNice = "Nice"
    static let roomHoldProgress = "Hold progress"
    static func roomRepsOf(_ done: Int, _ total: Int) -> String { "\(done) of \(total)" }
    static func roomHoldValue(_ percent: Int) -> String { "\(percent) percent" }

    // Keep going card
    static let keepGoingTitle = "Nice. Keep going?"
    static func keepGoingSub(_ remaining: Int) -> String {
        remaining == 1 ? "One more move." : "\(remaining) more moves."
    }
    static let keepGoingContinue = "Continue"
    static let keepGoingEnough = "That's enough"

    // Summary card
    static let summaryTitle = "Break done"
    static func summaryMoves(_ done: Int, _ total: Int) -> String { "\(done) of \(total) moves" }
    static func summaryOnFeet(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        let text = s >= 60 ? (s % 60 == 0 ? "\(s / 60) min" : "\(s / 60) min \(s % 60) s") : "\(s) s"
        return "On your feet \(text)"
    }
    static let summaryDone = "Done"
    static let summaryClose = "Close"

    // What VoiceOver hears in the Break room (no voice coach: DECISIONS 38).
    static func announceMove(_ m: Move, _ n: Int, _ total: Int) -> String { "\(roomMoveOf(n, total)). \(m.name). \(m.instruction)" }
    static let announceHeld = "Hold complete."
    static let announceMovedOn = "Moving on."
    static func announceSummary(_ done: Int, _ total: Int, onFeet: Double) -> String {
        onFeet >= 1 ? "\(summaryTitle). \(summaryMoves(done, total)). \(summaryOnFeet(onFeet))." : "\(summaryTitle). \(summaryMoves(done, total))."
    }
    static let newCamera = "New camera. Sit comfortably for 10 seconds."
    static let currentPrompt = "Current prompt"
    static let callOn = "On a call. Prompts held."
    static let callOff = "Call ended. Prompts are back."
}
