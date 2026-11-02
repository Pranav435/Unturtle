import UnturtleCore

/// Strings for the Break invite and the Break room (docs/phase3-design.md, DECISIONS "Invite copy").
extension Copy {
    // Break invite (level 3)
    static let inviteTitlePosture = "Try one 20-second stretch?"
    static let inviteTitleEndurance = "A quick stretch before your usual slouch?"
    static let inviteTitleManual = "Ready for a short stretch?"
    static func inviteTitleLongSit(_ minutes: Int, seated: Bool = false) -> String {
        seated ? "You've been sitting for \(minutes) min. Try one 20-second stretch?"
            : "You've been sitting for \(minutes) min. Stand up for 20 seconds?"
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
    /// `seated`: Seated moves only is on, so a long sit doesn't ask you to stand.
    static func inviteTitle(_ reason: InviteReason?, seated: Bool = false) -> String {
        switch reason {
        case .longSit(let minutes): inviteTitleLongSit(minutes, seated: seated)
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
    static func inviteLater(minutes: Int) -> String { "Later (\(minutes) min)" }
    static let inviteDismiss = "Dismiss"
    static let inviteWhy = "Why am I seeing this?"

    // Break room HUD
    static func roomMoveOf(_ n: Int, _ total: Int) -> String { "Move \(n) of \(total)" }
    static let roomSkipMove = "Skip move"
    static let roomEndBreak = "End break"
    static let roomMute = "Mute music"
    static let roomUnmute = "Unmute music"
    static let roomHeld = "Held"
    static let roomNice = "Nice"
    static let roomGo = "Go"

    // The big count in the lower centre: seconds left in a hold, or reps done.
    static let roomHoldProgress = "Hold progress"
    static let roomReps = "Reps"
    static func roomRepsOf(_ done: Int, _ total: Int) -> String { "\(done) of \(total)" }
    static func roomOfTotal(_ total: Int) -> String { "of \(total)" }
    /// Under the seconds: the hold is counting, or is waiting for the pose.
    static let roomCounting = "Holding"
    static let roomNotCounting = "Match the guide"
    static func roomSecondsLeft(_ n: Int) -> String { n == 1 ? "1 second left" : "\(n) seconds left" }
    static func roomHoldValue(_ secondsLeft: Int, counting: Bool) -> String {
        "\(roomSecondsLeft(secondsLeft)). \(counting ? roomCounting : roomNotCounting)."
    }

    // Steps card: Move.steps, numbered.
    static let roomSteps = "Steps"
    static func roomStepsLabel(_ steps: [String]) -> String {
        "\(roomSteps). " + steps.enumerated().map { "\($0.offset + 1): \($0.element)" }.joined(separator: " ")
    }
    static func roomStepNow(_ n: Int) -> String { "Now step \(n)" }

    // Watch: the Ghost shows the move on its own, then 3-2-1 to Go.
    static func roomWatchTitle(_ name: String) -> String { "Watch: \(name)" }
    static let roomGetReady = "Get ready"
    static let roomGoIn = "Go in"

    // Up next: the 2 s card between moves.
    static let roomUpNext = "Up next"
    static let roomMovedOn = "Moved on"

    /// The fix hint: the one thing to change. Sides are the user's own; the room is a mirror, so
    /// the user's left is also the screen's left.
    static func hint(_ h: MoveHint, _ move: MoveID?) -> String {
        let side = move.flatMap(moveSide)
        switch (h, side) {
        case (.comeIntoView, _): return "Come into view of the camera"
        case (.tiltFurther, let s?): return "Tilt a little further to your \(s)"
        case (.tiltFurther, nil): return "Tilt a little further"
        case (.tiltOtherWay, let s?): return "Other way: toward your \(s) shoulder"
        case (.tiltOtherWay, nil): return "Tilt the other way"
        case (.turnFurther, let s?): return "Turn a little further to your \(s)"
        case (.turnFurther, nil): return "Turn a little further"
        case (.turnOtherWay, let s?): return "Other way: look over your \(s) shoulder"
        case (.turnOtherWay, nil): return "Turn the other way"
        case (.shouldersHigher, _): return "Lift your shoulders higher"
        case (.shouldersDown, _): return "Now let them drop all the way"
        case (.elbowsUp, _): return "Lift your elbows higher"
        case (.elbowsWider, _): return "Open your elbows wider"
        case (.armAcross, let s?): return "Bring your \(s) arm further across"
        case (.armAcross, nil): return "Bring your arm further across"
        case (.armToChest, let s?): return "Lift your \(s) arm to chest height"
        case (.armToChest, nil): return "Lift your arm to chest height"
        case (.armsHigher, _): return "Reach your arms higher"
        case (.bothArms, _): return "Raise both arms"
        case (.leanFurther, let s?): return "Lean a little further to your \(s)"
        case (.leanFurther, nil): return "Lean a little further"
        case (.leanOtherWay, let s?): return "Other way: lean to your \(s)"
        case (.leanOtherWay, nil): return "Lean the other way"
        case (.standUp, _): return "Stand up from your chair"
        }
    }

    /// "left" or "right" for a one-sided move: the user's own side.
    static func moveSide(_ id: MoveID) -> String? {
        switch id.side {
        case .left: "left"
        case .right: "right"
        case nil: nil
        }
    }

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
    static func announceUpNext(_ name: String) -> String { "\(roomUpNext): \(name)." }
    /// VoiceOver only; the system voice never speaks it (tones only, no voice coach).
    static func announceHint(_ h: MoveHint, _ move: MoveID?) -> String { "\(hint(h, move))." }
    static func announceSummary(_ done: Int, _ total: Int, onFeet: Double) -> String {
        onFeet >= 1 ? "\(summaryTitle). \(summaryMoves(done, total)). \(summaryOnFeet(onFeet))." : "\(summaryTitle). \(summaryMoves(done, total))."
    }
    static let newCamera = "New camera. Let's find you again."
    static let currentPrompt = "Current prompt"
    static let callOn = "On a call. Prompts held."
    static let callOff = "Call ended. Prompts are back."
}
