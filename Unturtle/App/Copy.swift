import Foundation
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
        "The camera image appears only in the Break room, during a break you started.",
        "No video, no photos, no face recognition. Nothing is uploaded.",
        "Pause or quit any time from the menu bar.",
    ]
    static let turnOnCamera = "Turn on camera"
    static let notNow = "Not now"
    static let cameraDenied = "Unturtle can't see the camera because access is turned off in System Settings. Turn on Unturtle under Privacy & Security → Camera, then try again."
    static let openCameraSettings = "Open Camera settings"

    // Calibration: a framing check, then two spoken steps that count only while Unturtle can see
    // you (DECISIONS 23, 55, 56). Spoken in the first person, like the voice that says them.
    static func calibrationTitle(_ step: BaselineCalibrator.Step, rebaseline: Bool) -> String {
        switch step {
        case .framing: "Let's find you"
        case .comfortable: rebaseline ? "Sit comfortably for 10 seconds" : "Sit the way you work when you're comfortable"
        case .getReady: "Next: your usual slouch"
        case .slouch: "Now slouch the way you usually do"
        case .slouchUnclear: "I barely saw a change"
        case .done: "Done"
        case .failed: "I couldn't see you clearly"
        }
    }
    static func calibrationBody(_ step: BaselineCalibrator.Step, rebaseline: Bool, seen: [Posture]) -> String {
        switch step {
        case .framing:
            rebaseline
                ? "The camera's view changed, so I need a fresh look at you. Sit as you usually work, facing the screen."
                : "Sit as you usually work, facing the screen. I start once I can see your head and both shoulders."
        case .comfortable:
            rebaseline
                ? "Hold it for 10 seconds. Your lines stay as they are."
                : "Hold it for 20 seconds. This becomes your baseline. It isn't a \"correct\" posture, just yours."
        case .getReady: "In a moment, let your head drop, lean toward the screen and sink a little, the way you end up after a long stretch of work."
        case .slouch: "Hold it for 10 seconds. This shows me how far your own slouch goes."
        case .slouchUnclear: "Try once more, a bit further? Or use standard lines: \"Not slouching\" on a nudge loosens one."
        case .done:
            rebaseline ? "Your lines stay as they are."
                : seen.isEmpty ? "I'm using standard lines. If a nudge comes when you're not slouching, choose \"Not slouching\" and that line loosens."
                : "In your slouch I saw \(slouchList(seen)). Unturtle nudges you about halfway to it."
        case .failed: "After a minute without a clear view, I stopped. Fix the problem below, then choose Try again."
        }
    }
    /// What the voice (or VoiceOver) says as each step begins. Comfortable always follows the
    /// framing step, so it opens with "Got you".
    static func calibrationSpeech(_ step: BaselineCalibrator.Step, rebaseline: Bool, seen: [Posture], failure: FramingIssue?) -> String {
        switch step {
        case .framing: rebaseline ? "Let's find you again. Sit as you usually work, facing the screen." : "Let's find you. Sit as you usually work, facing the screen."
        case .comfortable: rebaseline ? "Got you. Sit comfortably for 10 seconds." : "Got you. Sit the way you work when you're comfortable, and hold it for 20 seconds."
        case .getReady: "Good. Next, your usual slouch. Let your head drop, lean toward the screen, and sink a little."
        case .slouch: "Now slouch, and hold it for 10 seconds."
        case .slouchUnclear: "I barely saw a change. Try once more, a bit further?"
        case .done:
            rebaseline ? "Done. Thanks."
                : seen.isEmpty ? "Done. I'm using standard lines. Choosing Not slouching on a nudge loosens one. Sit comfortably again."
                : "Done. I saw \(slouchList(seen)). Sit comfortably again."
        case .failed: "I've stopped: I couldn't see you clearly for a minute. \(framingIssue(failure ?? .notSeen)) Then choose Try again."
        }
    }
    /// What's holding the count, spoken and shown. Left and right are the user's own.
    static func framingIssue(_ i: FramingIssue) -> String {
        switch i {
        case .notSeen: "I can't see you. Sit in front of the screen."
        case .handsUp: "Rest your hands down for a moment."
        case .moveLeft: "Move a little to your left."
        case .moveRight: "Move a little to your right."
        case .tooClose: "You're very close. Sit back a little."
        // A lid tilted back points the camera up and drops the shoulders out of view; toward you brings them in.
        case .shouldersLow: "I can see your face, but not your shoulders. Tilt the screen toward you a little, or sit back."
        case .unclear: "I can't see your shoulders clearly. More light in front of you can help."
        }
    }
    /// After an issue the user heard, once the count runs again.
    static let calibrationGotIt = "Got it."
    static func calibrationCue(_ c: BaselineCalibrator.Cue) -> String {
        switch c {
        case .halfway: "Halfway."
        case .countdown(3): "Three."
        case .countdown(2): "Two."
        case .countdown(1): "One."
        case .countdown(let n): "\(n)."
        }
    }
    /// What the slouch moved, as the done step says it ("your head dropping").
    static func slouchSeen(_ p: Posture) -> String {
        switch p {
        case .headDrop: "your head dropping"
        case .leanIn: "leaning in"
        case .sink: "sinking in your chair"
        case .sideLean: "leaning to one side"
        }
    }
    /// "your head dropping", "your head dropping and leaning in", "a, b and c".
    static func slouchList(_ seen: [Posture]) -> String {
        let words = seen.map(slouchSeen)
        guard words.count > 1 else { return words.first ?? "" }
        return words.dropLast().joined(separator: ", ") + " and " + words.last!
    }
    // The status line (Calibration window, dashboard card, menu bar)
    static func calibrationStatus(_ s: AppModel.CalibrationStatus) -> String {
        switch s {
        case .looking: "Looking for you…"
        case .counting(let left): "Counting… \(left) s left"
        case .startsIn(let left): "Slouch starts in \(left) s"
        case .held(let i), .failed(let i): framingIssue(i)
        }
    }
    static let calibrationProgress = "Calibration progress"
    static func percent(_ fraction: Double) -> String { "\(Int((fraction * 100).rounded(.down))) percent" }
    static let tryAgain = "Try again"
    static let useStandardLines = "Use standard lines"
    static let keepOldBaseline = "Keep my old baseline"

    // Today
    static let todayTitle = "Today"
    static let storedHeading = "What's stored, on this Mac only"
    static let historyEmpty = "History is off or empty"
    static let keepHistory = "Keep history"
    static let deleteHistory = "Delete my history"
    static let historyDeleted = "History deleted from this Mac."
    static let notAScore = "Not a posture score. Not medical advice. If something hurts, see a professional."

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

    // Dashboard
    static let wordmark = "Unturtle"
    static let currentSit = "Current sit"
    static func sitLimitNote(_ minutes: Int) -> String { "Break suggested at \(minutes) min" }
    static let takeBreakNow = "Take a break now"
    static let pause = "Pause"
    static let paused = "Paused"
    static let resume = "Resume"
    static let pauseHalfHour = "For 30 minutes"
    static let pauseHour = "For 1 hour"
    static let pauseUntilTomorrow = "Until tomorrow"
    static let statSitting = "Sitting today"
    static let statLongest = "Longest sit"
    static let statBreaks = "Breaks"
    static let statSatUp = "Sat back up"
    static let statNudges = "Nudges"
    static let dayHeading = "Your day"
    static let dayEmpty = "Nothing recorded yet today."
    static func kindName(_ k: DaySegment.Kind) -> String {
        switch k {
        case .sitting: "Sitting"
        case .away: "Away"
        case .breakTime: "Break"
        case .call: "Call"
        case .off: "Off"
        }
    }
    static let privacyFooter = "On this Mac only · nothing uploaded"
    static let notMedical = "Not medical advice"
    static let openUnturtle = "Open Unturtle"
    static let settingsEllipsis = "Settings…"
    static let quit = "Quit Unturtle"
    static let calibratingHeading = "Learning your baseline"

    /// "4 h 10 min", "52 min", "0 min".
    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int((seconds / 60).rounded()))
        let h = total / 60, m = total % 60
        if h == 0 { return "\(m) min" }
        return m == 0 ? "\(h) h" : "\(h) h \(m) min"
    }

    /// "1 minute", "38 minutes", "1 hour", "3 hours 12 minutes": spelled out for VoiceOver.
    static func spokenMinutes(_ total: Int) -> String {
        func unit(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }
        let h = total / 60, m = total % 60
        if h == 0 { return unit(m, "minute") }
        return m == 0 ? unit(h, "hour") : "\(unit(h, "hour")) \(unit(m, "minute"))"
    }

    /// The menu bar item for VoiceOver: "Unturtle. Sitting 38 of 50 minutes. 3 hours 12 minutes today.
    /// Monitoring on, fine." The sit and the chip only while the camera is on; today once there is any.
    static func menuBarSpoken(status: String, chip: String?, sitMinutes: Int?, limitMinutes: Int, todayMinutes: Int) -> String {
        var parts = ["Unturtle"]
        if let sit = sitMinutes {
            parts.append(sit >= limitMinutes ? "Sitting \(spokenMinutes(sit)), time for a break" : "Sitting \(sit) of \(limitMinutes) minutes")
        }
        if todayMinutes > 0 { parts.append("\(spokenMinutes(todayMinutes)) today") }
        // VoiceOver can read the pill's " · " aloud; a comma reads as a pause.
        parts.append(([status] + (chip.map { [$0] } ?? [])).joined(separator: ", ").replacingOccurrences(of: " · ", with: ", "))
        return parts.joined(separator: ". ") + "."
    }

    /// "Sitting 4 h 10 min, away 52 min, 3 breaks, 1 call".
    static func daySummary(_ segments: [DaySegment]) -> String {
        func total(_ k: DaySegment.Kind) -> Double { segments.filter { $0.kind == k }.reduce(0) { $0 + max(0, $1.end - $1.start) } }
        func count(_ k: DaySegment.Kind) -> Int { segments.filter { $0.kind == k }.count }
        if segments.isEmpty { return dayEmpty }
        let b = count(.breakTime), c = count(.call)
        return "Sitting \(duration(total(.sitting))), away \(duration(total(.away))), \(b) \(b == 1 ? "break" : "breaks"), \(c) \(c == 1 ? "call" : "calls")"
    }

    // Settings
    static let tabGeneral = "General"
    static let tabCamera = "Camera"
    static let tabPrompts = "Prompts"
    static let tabBreaks = "Breaks"
    static let tabPrivacy = "Privacy"
    static let tabAbout = "About"
    static let launchAtLogin = "Launch at login"
    static let chime = "Chime"
    static let chimeNote = "One soft sound when a prompt needs a second look."
    static let breakMusic = "Break music"
    static let sitLimit = "Suggest a break after"
    static func minutes(_ m: Int) -> String { "\(m) min" }
    static let workHours = "Work hours"
    static let workHoursOn = "Only watch during work hours"
    static let workHoursNote = "Outside these hours the camera is off."
    static let workStart = "From"
    static let workEnd = "To"
    static let cameraPicker = "Camera"
    static let systemDefault = "System default"
    static let recalibrate = "Recalibrate"
    static let rebaselineButton = "Re-baseline"
    static let setupHintOK = "OK"
    static let cameraNote = "After you change camera, Unturtle needs a fresh baseline because the view is different."
    static let holdDuringCalls = "Hold prompts during calls"
    static let holdDuringCallsNote = "While any app is using the microphone."
    static let edgeGlow = "Edge glow"
    static let hotkeyNote = "⌃⇧U acts on the current prompt from any app."
    static let storedItems = [
        "Counts of prompts, breaks and sat-back-ups, by day.",
        "Today's minutes of each kind of slouch and the moves in today's breaks, to pick the next break.",
        "Your baseline and lines, as numbers.",
        "Your settings.",
    ]
    static let notStored = "Never stored: video, photos, faces or audio."

    // Settings → Prompts: How often (Phase 5)
    static let howOften = "How often"
    static func presetName(_ p: PromptTiming.Preset) -> String {
        switch p {
        case .gentle: "Gentle"
        case .balanced: "Balanced"
        case .persistent: "Persistent"
        }
    }
    static let custom = "Custom"
    static func howOftenNote(_ p: PromptTiming.Preset?) -> String {
        switch p {
        case .gentle: "Waits longer before each prompt and leaves more time between them."
        case .balanced: "Unturtle's standard timing."
        case .persistent: "Prompts sooner and checks in more often."
        case nil: "Your own timings, set below."
        }
    }
    static let customize = "Customize"
    static let nudgeAfter = "Nudge after slouching for"
    static let chimeAfter = "Chime after the nudge"
    static let inviteAfter = "Suggest a break after the nudge"
    static let inviteGap = "At most one break invite every"
    static let quietAfterBreak = "Quiet after a break"
    static let laterLasts = "Later lasts"
    static let nudgeQuiet = "Quiet after dismissing a nudge"
    static let breakQuiet = "Quiet after dismissing a break"
    static let customizeNote = "A second dismissed break triples its quiet time. Your sit limit still suggests breaks when slouch breaks are set to Never."
    /// A Customize menu item: "20 seconds", "3 minutes", "Never".
    static func timeChoice(_ seconds: Double?) -> String {
        guard let seconds else { return "Never" }
        let s = Int(seconds.rounded())
        return s < 120 ? "\(s) seconds" : "\(s / 60) minutes"
    }
    static let enduranceInvites = "Invite me before my usual slouch"
    static let enduranceInvitesNote = "Once Unturtle knows how long your posture usually holds, it suggests a break a few minutes before."

    // Settings → Breaks (Phase 5)
    static let breakLength = "Break length"
    static func lengthName(_ l: BreakPrefs.Length) -> String {
        switch l {
        case .quick: "Quick"
        case .standard: "Standard"
        case .long: "Long"
        }
    }
    static let breakLengthNote = "About 1, 2 or 3 to 4 minutes. After a long sit Unturtle adds a move or two; if you were just up and about, it drops one."
    static let holdLength = "Hold each stretch"
    static func holdName(_ h: BreakPrefs.HoldLength) -> String {
        switch h {
        case .shorter: "Shorter"
        case .standard: "Standard"
        case .longer: "Longer"
        }
    }
    static let seatedOnly = "Seated moves only"
    static let seatedOnlyNote = "Breaks never ask you to stand."
    static let movesHeading = "Moves"
    static let movesNote = "Each break picks from these: what prompted it, today's slouches, how long you've sat and what your last break had. At least three stay on."
    static func groupName(_ g: MoveGroup) -> String {
        switch g {
        case .neckTilts: "Neck tilts"
        case .headTurns: "Head turns"
        case .shoulderShrugs: "Shoulder shrugs"
        case .shoulderRolls: "Shoulder rolls"
        case .handsBehindHead: "Hands behind head"
        case .crossBodyReach: "Cross-body reach"
        case .reachOverhead: "Reach overhead"
        case .sideBends: "Side bends"
        case .standUp: "Stand up (standing)"
        case .standAndReach: "Stand and reach (standing)"
        }
    }

    // Calibration: Setup hint (DECISION 49)
    static let setupHintHeading = "A setup tip"
    static func setupHint(_ h: SetupHint) -> String {
        switch h {
        case .screenLow: "Your screen looks low in the camera's view. Raising it, or tilting the camera down, keeps you well in frame."
        case .sittingClose: "You're sitting close to the camera. Moving back a little gives Unturtle a wider view."
        }
    }
}
