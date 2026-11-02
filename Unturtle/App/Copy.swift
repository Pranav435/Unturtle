import UnturtleCore

/// UI copy, verbatim from 4_Prototype/index.html with "laptop" changed to "Mac".
/// Views and VoiceOver announcements read the same strings, so labels match visible text.
enum Copy {
    // Nudge (levels 1–2)
    static let nudgeTitle = "Head's drifting forward"
    static let nudgeSub = "Sit back when you get a second."
    static let nudgeSubChime = "Still drifting. One chime, that's all."
    static let dismiss = "Dismiss"
    static let notSlouching = "Not slouching"

    // Break suggestion (level 3)
    static let breakTitle = "Want a two-minute movement break?"
    static let breakSub = "You've been leaning in for a while."
    static let startBreak = "Start break"
    static let later = "Remind me in 20 min"
    static let why = "Why am I seeing this?"

    // Break (level 4)
    static let breakingTitle = "Break"
    static let breakingIdeas = "Stand, roll your shoulders, look at something far away."
    static let breakingSeated = "Seated works too."
    static let breakingFine = "Coarse camera signal. It supports your answer; it doesn't prove anything."
    static let tookBreak = "I took a break"
    static let skip = "Skip"

    // Consent
    static let consentTitle = "Turn on the camera?"
    static let consentBody = "Unturtle watches for one thing: your head drifting forward from where it sits when you're comfortable."
    static let consentFacts = [
        "Frames are read on this Mac and dropped straight away.",
        "No video, no photos, no face data. Nothing is uploaded.",
        "Pause or quit any time from the menu bar.",
    ]
    static let turnOnCamera = "Turn on camera"
    static let notNow = "Not now"
    static let cameraDenied = "Unturtle can't see the camera because access is turned off in System Settings. Turn on Unturtle under Privacy & Security → Camera, then try again."
    static let openCameraSettings = "Open Camera settings"

    // Calibration
    static let calibrationTitle = "Sit the way you work when you're comfortable"
    static let calibrationBody = "Hold it for 20 seconds. This becomes your baseline. It isn't a \"correct\" posture, just yours."

    // Today
    static let todayTitle = "Today"
    static let statLabels = ["prompts", "breaks you confirmed", "snoozed", "dismissed", "marked as wrong"]
    static let storedHeading = "What's stored, on this Mac only"
    static let historyEmpty = "History is off or empty"
    static let keepHistory = "Keep history"
    static let deleteHistory = "Delete my history"
    static let historyDeleted = "History deleted from this Mac."
    static let notAScore = "Not a posture score. Not medical advice. If something hurts, see a professional."

    // Inside Unturtle
    static let insideHeading = "Head height vs your baseline"
    static let ladderHeading = "Prompt ladder"
    static let ladder = ["Observe", "Corner nudge", "Soft chime", "Suggest a break", "Confirm the break"]
    static let logHeading = "Policy log"
    static let logSubheading = "rules, no black box"
    static let stockClip = "stock clip (Pexels 7279471) used as the camera feed"

    // About
    static let aid = "Unturtle is a work-habit aid, not a medical device."
    static let team = "Team Unturtled"
    static let members = ["Pranav Bhaven Savla (Team Lead)", "Nivedita Pallai", "Akepati Gunavathi"]

    static func stateChip(_ state: DetectorState?, calibrating: Bool) -> String {
        if calibrating { return "learning your baseline" }
        switch state {
        case .ok: return "fine"
        case .drift: return "drifting"
        case .unsure: return "not sure · no alert"
        case .away: return "away from desk"
        case nil: return "idle"
        }
    }

    /// What VoiceOver hears when a prompt appears: the panel's title and subtitle.
    static func announcement(level: Int) -> String {
        switch level {
        case 1: "\(nudgeTitle). \(nudgeSub)"
        case 2: "\(nudgeTitle). \(nudgeSubChime)"
        case 3: "\(breakTitle) \(breakSub)"
        default: ""
        }
    }
}
