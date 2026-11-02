import UnturtleCore

/// UI copy. Phase 1 came verbatim from 4_Prototype/index.html ("laptop" → "Mac"); Phase 2 names
/// the Posture. Views and VoiceOver announcements read the same strings, so labels match visible text.
enum Copy {
    // Nudge (levels 1–2), naming the Posture
    static func nudgeTitle(_ p: Posture?) -> String {
        switch p {
        case .headDrop: "Your head's dropping"
        case .leanIn: "You've moved in close"
        case .sink: "You're sinking into your chair"
        case .sideLean: "Leaning to one side"
        case nil: "Drifting from your baseline"
        }
    }
    static func nudgeSub(_ p: Posture?) -> String {
        switch p {
        case .headDrop: "Sit back and lift your chin a little."
        case .leanIn: "Sit back a little."
        case .sink: "Sit up and back in your chair."
        case .sideLean: "Even out your shoulders."
        case nil: "Sit back when you get a second."
        }
    }
    static let nudgeSubChime = "Still there. One chime, that's all."
    static let backTitle = "Back to your baseline"
    static let dismiss = "Dismiss"
    static let notSlouching = "Not slouching"

    // Break suggestion (level 3)
    static let breakTitle = "Want a two-minute movement break?"
    static func breakSub(_ p: Posture?) -> String {
        switch p {
        case .headDrop: "Your head's been low for a while."
        case .leanIn: "You've been leaning in for a while."
        case .sink: "You've been low in your chair for a while."
        case .sideLean: "You've been leaning to one side for a while."
        case nil: "A break now, before your usual slouch."
        }
    }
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

    // Camera moved (DECISIONS 24)
    static func sceneTitle(_ p: SceneCheck.Prompt) -> String {
        switch p {
        case .moved: "Did the camera move?"
        case .looksDifferent: "Things look different from last time"
        }
    }
    static let sceneBody = "Sit comfortably for 10 seconds and Unturtle compares you with the new view. Your lines stay as they are."
    static let rebaseline = "Re-baseline"
    static let keepBaseline = "It's fine"

    // Consent
    static let consentTitle = "Turn on the camera?"
    static let consentBody = "Unturtle watches for four things, compared with how you sit when you're comfortable: your head dropping, leaning in close, sinking in your chair and leaning to one side."
    static let consentFacts = [
        "Frames are read on this Mac and dropped straight away.",
        "No video, no photos, no face recognition. Nothing is uploaded.",
        "Pause or quit any time from the menu bar.",
    ]
    static let turnOnCamera = "Turn on camera"
    static let notNow = "Not now"
    static let cameraDenied = "Unturtle can't see the camera because access is turned off in System Settings. Turn on Unturtle under Privacy & Security → Camera, then try again."
    static let openCameraSettings = "Open Camera settings"

    // Calibration: two steps, spoken (DECISIONS 23)
    static func calibrationTitle(_ step: BaselineCalibrator.Step, rebaseline: Bool) -> String {
        if rebaseline { return "Sit comfortably for 10 seconds" }
        switch step {
        case .comfortable: return "Sit the way you work when you're comfortable"
        case .getReady: return "Next: your usual slouch"
        case .slouch, .done: return "Now slouch the way you usually do"
        }
    }
    static func calibrationBody(_ step: BaselineCalibrator.Step, rebaseline: Bool) -> String {
        if rebaseline { return "The camera's view changed, so Unturtle needs a fresh look at you. Your lines stay as they are." }
        switch step {
        case .comfortable: return "Hold it for 20 seconds. This becomes your baseline. It isn't a \"correct\" posture, just yours."
        case .getReady: return "In a moment, slouch the way you end up after a long stretch of work."
        case .slouch, .done: return "Lean in, let your head drop, sink a little. Hold it for 10 seconds. This shows Unturtle how far your own slouch goes."
        }
    }
    /// What the voice (or VoiceOver) says as each step begins.
    static func calibrationSpeech(_ step: BaselineCalibrator.Step, rebaseline: Bool) -> String {
        if rebaseline { return step == .done ? "Done. Thanks." : "Sit comfortably for 10 seconds." }
        switch step {
        case .comfortable: return "Sit the way you work when you're comfortable, and hold it for 20 seconds."
        case .getReady: return "Good. In a moment, slouch the way you usually do."
        case .slouch: return "Now slouch the way you usually do, and hold it for 10 seconds."
        case .done: return "Done. Sit comfortably again."
        }
    }

    // Today
    static let todayTitle = "Today"
    static let statLabels = ["prompts", "times you sat back up", "breaks you confirmed", "snoozed", "dismissed", "marked as wrong"]
    static let storedHeading = "What's stored, on this Mac only"
    static let historyEmpty = "History is off or empty"
    static let keepHistory = "Keep history"
    static let deleteHistory = "Delete my history"
    static let historyDeleted = "History deleted from this Mac."
    static let notAScore = "Not a posture score. Not medical advice. If something hurts, see a professional."

    // Inside Unturtle
    static let insideHeading = "Furthest from your baseline"
    static let ladderHeading = "Prompt ladder"
    static let ladder = ["Observe", "Corner nudge", "Soft chime", "Suggest a break", "Confirm the break"]
    static let logHeading = "Policy log"
    static let logSubheading = "rules, no black box"
    static let stockClip = "stock clip (Pexels 7279471) used as the camera feed"

    // About
    static let aid = "Unturtle is a work-habit aid, not a medical device."
    static let team = "Team Unturtled"
    static let members = ["Pranav Bhaven Savla (Team Lead)", "Nivedita Pallai", "Akepati Gunavathi"]

    static func stateChip(_ state: DetectorState?, calibrating: Bool, freeze: Freeze? = nil) -> String {
        if calibrating { return "learning your baseline" }
        if let freeze { return "paused · \(freeze.rawValue)" }
        switch state {
        case .ok: return "fine"
        case .drift: return "drifting"
        case .unsure: return "not sure · no alert"
        case .away: return "away from desk"
        case .someoneElse: return "someone else is here"
        case nil: return "idle"
        }
    }

    /// What VoiceOver hears when a prompt appears: the panel's title and subtitle.
    static func announcement(level: Int, posture: Posture?) -> String {
        switch level {
        case 1: "\(nudgeTitle(posture)). \(nudgeSub(posture))"
        case 2: "\(nudgeTitle(posture)). \(nudgeSubChime)"
        case 3: "\(breakTitle) \(breakSub(posture))"
        default: ""
        }
    }

    // Settings: people and lines
    static let holdWhenSomeoneNear = "Hold prompts while someone's beside you"
    static let linesHeading = "Your lines"
    static let linesNote = "Set by your calibration. \"Not slouching\" loosens one posture's line a step."
    static let undoLoosening = "Undo last loosening"
    static let resetLoosening = "Reset all lines"
    static let someoneNearOn = "Someone's beside you. Prompts are held."
    static let someoneNearOff = "Prompts are back."
    static let someoneElseOn = "Someone else is in your seat. Measuring is paused."
    static let someoneElseOff = "You're back. Measuring again."
}
