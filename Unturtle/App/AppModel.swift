import AppKit
import AVFoundation
import Observation
import QuartzCore
import UnturtleCore

/// The view-facing model and the adapter between the App and UnturtleCore's Session.
/// Every surface binds to the observable state below and calls the action methods;
/// nothing else in the UI touches Core or capture types directly.
@Observable
final class AppModel {
    // MARK: Launch configuration (UserDefaults argument domain: -demo 1 -speed 30 -calSpeed 4 -autopilot 1)

    let demo: Bool
    let speed: Double
    let calSpeed: Double
    let autopilot: Bool

    // MARK: Observable state

    private(set) var mode: SessionMode = .consent
    /// Meeting mode.
    private(set) var held = false
    /// The policy's level, 0–4.
    private(set) var level = 0
    /// The level the panels show right now (0 when nothing is up).
    private(set) var shownLevel = 0
    private(set) var detectorState: DetectorState?
    /// The Posture furthest toward its Line, and how far (1 = at the Line), while measuring.
    private(set) var furthest: Posture?
    private(set) var furthestScore: Double?
    /// Why measuring is paused this moment (hand near face, head turned, arms raised).
    private(set) var freeze: Freeze?
    private(set) var confidence: Double = 0
    /// Lines in force, and the Loosening behind them (Settings).
    private(set) var lines: [Posture: Double] = [:]
    private(set) var loosening: [Posture] = []
    /// The Posture the current prompt names (nil for an Endurance Break suggestion).
    private(set) var promptPosture: Posture?
    /// The Nudge reads "Back to your baseline" for 2 s after the user sits up.
    private(set) var backNote = false
    /// Counted seconds so far, out of `calibrationTotal` (only time Unturtle could see you counts).
    private(set) var calibrationProgress: Double = 0
    private(set) var calibrationTotal: Double = 30
    private(set) var calibrationStep: BaselineCalibrator.Step = .framing
    /// Whole seconds left in a counted step, or until the slouch step.
    private(set) var calibrationLeft = 0
    /// What's holding Calibration's count, once it has lasted a moment.
    private(set) var calibrationIssue: FramingIssue?
    /// Why Calibration gave up (the failed step).
    private(set) var calibrationFailure: FramingIssue?
    /// The Postures the slouch moved clearly, strongest first.
    private(set) var slouchSeen: [Posture] = []
    /// The latest frame counts toward the step: green in the "what I see" diagram, amber if not.
    private(set) var calibrationCounts = false
    /// A Recalibrate or Re-baseline is replacing a Baseline, so "Keep my old baseline" can end it.
    private(set) var canKeepOldBaseline = false
    /// The 10-second comfortable-only Calibration after the camera moved.
    private(set) var rebaselining = false
    /// The Camera moved prompt, while it's up.
    private(set) var scenePrompt: SceneCheck.Prompt?
    private(set) var someoneNear = false
    private(set) var someoneElse = false
    /// The Reason under "Why am I seeing this?".
    private(set) var reason = ""
    /// The whole Policy log, oldest first.
    private(set) var log: [LogEntry] = []
    private(set) var stats = TodayStats()
    /// Stored Event summaries, oldest first.
    private(set) var events: [EventSummary] = []
    private(set) var framesRead = 0
    private(set) var inferenceMs: Double = 0
    /// The furthest Posture's score (1 = at its Line), one per 80 ms; nil while not measuring.
    private(set) var sparkline: [Double?] = []
    private(set) var baseline: Baseline?
    /// The tracked user's smoothed pose, for the skeleton overlay.
    private(set) var landmarks: Landmarks?
    /// The tracked user's smoothed face box, for the Calibration window's "what I see" diagram.
    private(set) var face: FaceBox?
    private(set) var geometry: Geometry?
    /// Width / height of the camera frame.
    private(set) var frameAspect: Double = 4.0 / 3.0
    private(set) var clockLabel = "10:40"
    /// "webcam", the stock-clip label in Demo mode, or "camera off".
    private(set) var cameraLabel = "camera off"
    /// The user declined camera access in System Settings.
    private(set) var cameraDenied = false
    /// The Break suggestion's "Why am I seeing this?" disclosure.
    var whyExpanded = false {
        didSet { if whyExpanded != oldValue { panels.relayout() } }
    }

    // MARK: Phase 3 state (docs/phase3-design.md, "AppModel view API")

    /// The Break room's state machine while a Break runs.
    private(set) var guided: GuidedBreak?
    /// Why the Break invite (level 3) came.
    private(set) var inviteReason: InviteReason?
    /// The Break room's mute toggle (this break only).
    private(set) var musicMuted = false
    /// The current sit, today's sitting and the longest sit, in seconds.
    private(set) var currentSit: TimeInterval = 0
    /// The current sit in whole minutes; changes once a minute, so the menu bar label doesn't redraw every tick.
    private(set) var currentSitMinutes = 0
    /// Launched outside Work hours with the camera consented: nothing runs until the hours begin.
    private(set) var waitingForHours = false
    private(set) var todaySitting: TimeInterval = 0
    /// Today's sitting in whole minutes, for the menu bar item (same reason as `currentSitMinutes`).
    private(set) var todaySittingMinutes = 0
    private(set) var longestSit: TimeInterval = 0
    /// Today's Day strip.
    private(set) var daySegments: [DaySegment] = []
    /// Some app is using an input device (CallMonitor).
    private(set) var onCall = false
    /// Paused from the Pause menu until this time (nil: not timed), or by Work hours.
    private(set) var pausedUntil: Date?
    private(set) var pauseReason: PauseReason?
    private(set) var cameras: [CameraOption] = []
    private(set) var selectedCameraID: String?
    /// Shown once on the Calibration Done step.
    private(set) var setupHint: SetupHint?
    /// The Break room listens here for Go, matches, the countdown, completed moves and the summary (cue tones, haptics, music).
    @ObservationIgnored var onBreakEvent: ((BreakEvent) -> Void)?
    /// Some app is using an input device right now (CallMonitor), whether or not prompts hold for it.
    @ObservationIgnored private var micInUse = false
    @ObservationIgnored private var callMonitor: CallMonitor?
    /// Today's key; a different key on a later check starts a new day.
    @ObservationIgnored private var dayKey: String

    enum PauseReason: Equatable { case manual, offHours }
    enum PauseDuration: CaseIterable { case halfHour, hour, untilTomorrow }

    // MARK: Settings (UserDefaults)

    var sound: Bool {
        didSet { UserDefaults.standard.set(sound, forKey: Keys.sound); session.sound = sound }
    }
    var keepHistory: Bool {
        didSet { UserDefaults.standard.set(keepHistory, forKey: Keys.keepHistory); history.enabled = keepHistory && !demo }
    }
    var edgeGlow: Bool {
        didSet { UserDefaults.standard.set(edgeGlow, forKey: Keys.edgeGlow); syncEdgeGlow() }
    }
    /// Hold prompts while Someone near (DECISIONS 16).
    var holdWhenSomeoneNear: Bool {
        didSet {
            UserDefaults.standard.set(holdWhenSomeoneNear, forKey: Keys.holdWhenSomeoneNear)
            perform(.setHoldWhenSomeoneNear(holdWhenSomeoneNear))
        }
    }
    /// Change it with `setLaunchAtLogin(_:)`; macOS may refuse.
    private(set) var launchAtLogin: Bool
    /// The Chime (level 2). Same setting as `sound`.
    var chime: Bool {
        get { sound }
        set { sound = newValue }
    }
    /// Generated music and cue tones in the Break room.
    var breakMusic: Bool = true {
        didSet { UserDefaults.standard.set(breakMusic, forKey: Keys.breakMusic) }
    }
    /// Invite after this long sitting (20–90).
    var sitLimitMinutes: Int = 50 {
        didSet {
            UserDefaults.standard.set(sitLimitMinutes, forKey: Keys.sitLimit)
            perform(.setSitLimit(minutes: sitLimitMinutes))
        }
    }
    /// Hold prompts while any app uses the microphone.
    var holdDuringCalls: Bool = true {
        didSet {
            UserDefaults.standard.set(holdDuringCalls, forKey: Keys.holdDuringCalls)
            syncCall()
        }
    }
    var workHours = WorkHours() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(workHours), forKey: Keys.workHours) }
    }
    /// Settings → Prompts: How often (Phase 5). Saved in Demo mode too, but Demo mode runs Balanced.
    var timing = PromptTiming.balanced {
        didSet {
            UserDefaults.standard.set(try? JSONEncoder().encode(timing), forKey: Keys.timing)
            if !demo { perform(.setTiming(timing)) }
        }
    }
    /// "Invite me before my usual slouch" (Endurance invites).
    var enduranceInvites = true {
        didSet {
            UserDefaults.standard.set(enduranceInvites, forKey: Keys.enduranceInvites)
            if !demo { perform(.setEnduranceInvites(enduranceInvites)) }
        }
    }
    /// Settings → Breaks: length, hold length, seated only, moves turned off. Demo mode uses the defaults.
    var breakPrefs = BreakPrefs() {
        didSet {
            UserDefaults.standard.set(try? JSONEncoder().encode(breakPrefs), forKey: Keys.breakPrefs)
            if !demo { perform(.setBreakPrefs(breakPrefs)) }
        }
    }

    // MARK: Derived state

    var isLive: Bool { mode == .calibrating || mode == .monitoring || mode == .breaking }
    /// The invite's title; a long sit asks to stand unless Seated moves only is on.
    var inviteTitle: String { Copy.inviteTitle(inviteReason, seated: !demo && breakPrefs.seatedOnly) }
    /// "Later (20 min)", following Settings.
    var laterLabel: String { Copy.inviteLater(minutes: Int(((demo ? .balanced : timing).later / 60).rounded())) }

    /// The status pill.
    var statusText: String {
        switch mode {
        case .calibrating: "Monitoring on · calibrating"
        case .monitoring, .breaking:
            held ? "Meeting mode · prompts held"
                : onCall ? "On a call · prompts held"
                : mode == .breaking ? "Monitoring on · break"
                : scenePrompt != nil ? "Monitoring on · camera moved?"
                : someoneNear && holdWhenSomeoneNear ? "Someone's here · prompts held"
                : "Monitoring on"
        case .paused:
            pauseReason == .offHours ? "Off hours · camera off"
                : pausedUntil.map { "Paused until \($0.formatted(date: .omitted, time: .shortened)) · camera off" }
                ?? "Paused · camera off"
        case .consent: waitingForHours ? "Off hours · camera off" : "Camera off"
        case .off: "Camera off"
        }
    }

    var stateChip: String { Copy.stateChip(detectorState, calibrating: mode == .calibrating, freeze: freeze) }

    /// The furthest Posture as "% of your line" ("60%"), or "—" when not measuring.
    var furthestText: String {
        guard mode != .calibrating, let v = furthestScore else { return "—" }
        return "\(max(0, Int((v * 100).rounded())))%"
    }

    var calibrationFraction: Double { calibrationTotal > 0 ? min(1, calibrationProgress / calibrationTotal) : 0 }

    /// The Calibration status line (window, dashboard card, menu bar), or nil when the step's own
    /// text says it all.
    enum CalibrationStatus: Equatable {
        /// Framing: waiting to see you.
        case looking
        /// Counted seconds left in the step.
        case counting(Int)
        /// Get ready: seconds until the slouch step.
        case startsIn(Int)
        /// The count is held for this reason.
        case held(FramingIssue)
        /// Calibration gave up for this reason.
        case failed(FramingIssue)

        var isProblem: Bool {
            switch self {
            case .held, .failed: true
            case .looking, .counting, .startsIn: false
            }
        }
    }

    var calibrationStatus: CalibrationStatus? {
        switch calibrationStep {
        case .framing: calibrationIssue.map(CalibrationStatus.held) ?? .looking
        case .comfortable, .slouch: calibrationIssue.map(CalibrationStatus.held) ?? .counting(calibrationLeft)
        case .getReady: .startsIn(calibrationLeft)
        case .failed: .failed(calibrationFailure ?? .notSeen)
        case .slouchUnclear, .done: nil
        }
    }

    var timingLabel: String {
        let s = speed.rounded() == speed ? String(Int(speed)) : String(speed)
        return speed > 1 ? "Demo timing ×\(s) · 1 s here = \(s) s of real use" : "Real time"
    }

    /// The privacy line in the menu bar popover.
    var privacyLine: String {
        "On-device · frames read \(framesRead.formatted()) · saved 0 · network: \(PrivacyMeter.networkEntitled ? "entitled" : "none")"
    }

    /// Beside the menu bar glyph: "38m", "paused", "on a call", "off hours", or "" with the camera off.
    var menuBarText: String {
        switch mode {
        case .paused: return pauseReason == .offHours ? "off hours" : "paused"
        case .consent: return waitingForHours ? "off hours" : ""
        case .off: return ""
        default: break
        }
        if onCall && holdDuringCalls { return "on a call" }
        return "\(currentSitMinutes)m"
    }

    /// The menu bar item's VoiceOver label and tooltip: the sit against the limit, today's sitting, the status.
    var menuBarSpoken: String {
        Copy.menuBarSpoken(status: statusText, chip: isLive ? stateChip : nil,
                           sitMinutes: isLive ? currentSitMinutes : nil, limitMinutes: sitLimitMinutes,
                           todayMinutes: todaySittingMinutes)
    }

    /// The menu bar turtle: up while fine, down at level 1+, off when paused or the camera is off.
    var menuBarPose: MenuBarGlyph.Pose {
        if mode == .paused || mode == .off || mode == .consent { return .off }
        return shownLevel >= 1 || mode == .breaking ? .down : .up
    }

    /// How full the menu bar turtle's shell is: the current sit over the sitting limit, 0–1.
    var menuBarShellFill: Double { min(1, Double(currentSitMinutes) / Double(max(1, sitLimitMinutes))) }

    func label(_ sim: Double) -> String { session.label(sim) }

    // MARK: Window plumbing (set by the scene's root views)

    @ObservationIgnored var openWindow: ((String) -> Void)?
    @ObservationIgnored var dismissWindow: ((String) -> Void)?

    // MARK: Internals

    @ObservationIgnored private var session: Session
    @ObservationIgnored private var history: HistoryStore
    @ObservationIgnored let pipeline: CapturePipeline
    @ObservationIgnored private let video: VideoFileFrameSource?
    @ObservationIgnored private var director = DemoDirectorState()
    @ObservationIgnored private(set) lazy var panels = PanelController(model: self)
    @ObservationIgnored private let chimePlayer = Chime()
    /// Calibration's spoken lines (system voice), one at a time.
    @ObservationIgnored private let voice = CalibrationVoice()
    /// An issue went to speech since the count last ran, so its clearing earns a "Got it".
    @ObservationIgnored private var issueSpoken = false
    @ObservationIgnored private var backNoteToken = 0
    @ObservationIgnored private var timer: Timer?
    /// On `continuousTime()`: `CACurrentMediaTime()` stops while the Mac sleeps, and the gap must include sleep.
    @ObservationIgnored private var lastTick = AppModel.continuousTime()
    @ObservationIgnored private var lastSpark = CACurrentMediaTime()
    @ObservationIgnored private var captureRunning = false
    /// Sleep, lock or a session switch stopped the camera (SystemEvents).
    @ObservationIgnored private var suspended = false
    @ObservationIgnored private var systemEvents: SystemEvents?
    @ObservationIgnored private var hotkey: GlobalHotkey?
    @ObservationIgnored private var cameraWatcher: CameraWatcher?
    /// Real time of the last Work hours check (every 5 s).
    @ObservationIgnored private var lastHoursCheck = -Double.infinity
    /// The camera changed during a Break: re-baseline once the Break ends.
    @ObservationIgnored private var pendingRebaseline = false
    @ObservationIgnored var autopilotRunner: AutopilotRunner?

    enum Keys {
        static let sound = "sound", keepHistory = "keepHistory", edgeGlow = "edgeGlow"
        static let consented = "consented"
        /// Phase 2 formats (DECISIONS, saved format): a Phase 1 baseline is ignored.
        static let baseline = "baselineV2", loosening = "loosening", holds = "enduranceHolds"
        static let holdWhenSomeoneNear = "holdWhenSomeoneNear"
        static let phase1 = ["baseline", "trigger"]
        static let breakMusic = "breakMusic", sitLimit = "sitLimitMinutes", holdDuringCalls = "holdDuringCalls"
        static let workHours = "workHours", cameraID = "cameraID"
        static let timing = "promptTiming", enduranceInvites = "enduranceInvites", breakPrefs = "breakPrefs"
    }

    init() {
        let d = UserDefaults.standard
        demo = d.bool(forKey: "demo")
        speed = d.double(forKey: "speed") > 0 ? d.double(forKey: "speed") : 1
        calSpeed = d.double(forKey: "calSpeed") > 0 ? d.double(forKey: "calSpeed") : 1
        autopilot = d.bool(forKey: "autopilot")
        d.register(defaults: [Keys.sound: true, Keys.keepHistory: true, Keys.edgeGlow: false, Keys.holdWhenSomeoneNear: true])
        Keys.phase1.forEach { d.removeObject(forKey: $0) }
        let soundOn = d.bool(forKey: Keys.sound)
        sound = soundOn
        keepHistory = d.bool(forKey: Keys.keepHistory)
        edgeGlow = d.bool(forKey: Keys.edgeGlow)
        let holdNear = d.bool(forKey: Keys.holdWhenSomeoneNear)
        holdWhenSomeoneNear = holdNear
        launchAtLogin = LaunchAtLogin.isEnabled
        d.register(defaults: [Keys.breakMusic: true, Keys.sitLimit: 50, Keys.holdDuringCalls: true])
        breakMusic = d.bool(forKey: Keys.breakMusic)
        sitLimitMinutes = min(90, max(20, d.integer(forKey: Keys.sitLimit)))
        holdDuringCalls = d.bool(forKey: Keys.holdDuringCalls)
        if let data = d.data(forKey: Keys.workHours), let w = try? JSONDecoder().decode(WorkHours.self, from: data) {
            workHours = w
        }
        selectedCameraID = d.string(forKey: Keys.cameraID)
        d.register(defaults: [Keys.enduranceInvites: true])
        let endurance = d.bool(forKey: Keys.enduranceInvites)
        let savedTiming = d.data(forKey: Keys.timing).flatMap { try? JSONDecoder().decode(PromptTiming.self, from: $0) } ?? .balanced
        let savedPrefs = d.data(forKey: Keys.breakPrefs).flatMap { try? JSONDecoder().decode(BreakPrefs.self, from: $0) } ?? BreakPrefs()
        enduranceInvites = endurance
        timing = savedTiming
        breakPrefs = savedPrefs

        var config = SessionConfig()
        config.speed = speed
        config.calSpeed = calSpeed
        config.demo = demo
        config.sound = soundOn
        config.clock = SimClock(demo: demo)
        config.holdWhenSomeoneNear = holdNear
        config.sitLimit = min(90, max(20, d.integer(forKey: Keys.sitLimit)))
        // The Break room runs in real time in Demo mode so people can follow it; the Autopilot keeps the fast clock.
        config.breakSpeed = demo && !autopilot ? 1 : speed
        // The stock clip is a fixed camera: no Camera moved checks in Demo mode (ADR 0006).
        config.sceneChecks = !demo
        // Demo mode keeps Balanced and the default breaks so the Autopilot gate stays reproducible.
        if !demo {
            config.timing = savedTiming
            config.enduranceInvites = endurance
            config.breakPrefs = savedPrefs
        }
        if !demo, let data = d.data(forKey: Keys.baseline), let b = try? JSONDecoder().decode(Baseline.self, from: data) {
            config.savedBaseline = b
            config.savedLoosening = (d.stringArray(forKey: Keys.loosening) ?? []).compactMap(Posture.init(rawValue:))
        }
        if !demo { config.savedHolds = d.array(forKey: Keys.holds) as? [Double] ?? [] }
        let today = config.clock.dayKey(0)
        dayKey = today
        // Demo mode never reads or writes your real day (its day key is "demo"): a throwaway URL, writes off.
        let keeping = d.bool(forKey: Keys.keepHistory)
        let historyURL = demo
            ? FileManager.default.temporaryDirectory.appendingPathComponent("unturtle-demo-history.json")
            : HistoryStore.defaultURL()
        history = HistoryStore(fileURL: historyURL, enabled: !demo && keeping, today: today)
        // With Keep history off, a day left in the file isn't restored.
        if !demo && keeping { config.today = history.record }
        session = Session(config: config)

        if demo, let url = Bundle.main.url(forResource: "demo-camera", withExtension: "mp4") {
            let v = VideoFileFrameSource(url: url)
            video = v
            pipeline = CapturePipeline(source: v)
        } else {
            video = nil
            pipeline = CapturePipeline(source: CameraFrameSource(deviceID: d.string(forKey: Keys.cameraID)))
        }
        pipeline.setBackgroundChecks(enabled: !demo)
        clockLabel = session.label(0)
        events = history.events
        sync()
    }

    /// Called once the app has finished launching.
    func start() {
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        systemEvents = SystemEvents(
            onStop: { [weak self] in self?.systemSuspend() },
            onResume: { [weak self] in self?.systemResume() }
        )
        hotkey = GlobalHotkey { [weak self] in self?.primaryAction() }
        if !demo {
            cameras = CameraList.available()
            cameraWatcher = CameraWatcher { [weak self] in self?.cameras = CameraList.available() }
        }
        if !demo {
            callMonitor = CallMonitor { [weak self] on in
                self?.micInUse = on
                self?.syncCall()
            }
        }
        if autopilot { autopilotRunner = AutopilotRunner(model: self) }
        if !demo, UserDefaults.standard.bool(forKey: Keys.consented),
           AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
            if workHours.enabled, !workHours.isWorking(Date()) {
                // Session can't pause from .consent: stay there, camera never started, until the hours begin.
                waitingForHours = true
            } else {
                beginMonitoring()
            }
        } else {
            openWindow?("consent")
        }
    }

    // MARK: Actions

    /// Consent window "Turn on camera": asks macOS for the camera, then calibrates
    /// (or resumes with the saved Baseline). Demo mode needs no permission.
    func turnOnCamera() {
        cameraDenied = false
        if demo { beginMonitoring(); return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            beginMonitoring()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    if granted { self?.beginMonitoring() } else { self?.cameraDenied = true }
                }
            }
        default:
            cameraDenied = true
        }
    }

    /// Consent window "Not now": the app stays usable with the camera off.
    func notNow() {
        waitingForHours = false
        perform(.declineConsent)
        dismissWindow?("consent")
    }

    func openCameraSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
            NSWorkspace.shared.open(url)
        }
    }

    enum Response { case dismissNudge, notSlouching, later, dismissBreak }

    /// Camera moved prompt: "Re-baseline" (10 s) or "It's fine".
    func rebaseline() { perform(.rebaseline) }
    func keepBaseline() {
        perform(.keepBaseline)
        announceLastLog()
    }

    /// Settings: Loosening.
    func undoLoosening() {
        perform(.undoLoosening)
        announceLastLog()
    }
    func resetLoosening() {
        perform(.resetLoosening)
        announceLastLog()
    }

    /// A prompt button (Nudge or Break suggestion).
    func respond(_ response: Response) {
        switch response {
        case .dismissNudge: perform(.dismissNudge)
        case .notSlouching:
            perform(.falseAlert)
            announceLastLog() // "Marked as wrong → head drop line loosened from 12% to 15%, on this Mac only."
        case .later: perform(.later)
        case .dismissBreak: perform(.dismissBreak)
        }
    }

    func startBreak() { perform(.startBreak) }

    func toggleMeeting() {
        perform(.toggleMeeting)
        announce(statusText, priority: .medium)
    }

    func togglePause() {
        if mode == .paused { resume() } else { pause(until: nil, reason: .manual) }
    }

    /// Pause menu: 30 min, 1 h, or until tomorrow (the next Work hours start, else 8:00).
    func pause(for duration: PauseDuration) {
        let now = Date()
        let until: Date
        switch duration {
        case .halfHour: until = now.addingTimeInterval(30 * 60)
        case .hour: until = now.addingTimeInterval(60 * 60)
        case .untilTomorrow:
            let cal = Calendar.current
            let tomorrow = cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: now) ?? now)
            let minutes = workHours.enabled ? workHours.start : 8 * 60
            until = tomorrow.addingTimeInterval(TimeInterval(minutes * 60))
        }
        pause(until: until, reason: .manual)
    }

    func resume() {
        pausedUntil = nil
        pauseReason = nil
        if mode == .paused { perform(.togglePause) }
        announce(statusText, priority: .medium)
    }

    /// The camera turns off while paused (DECISIONS, Phase 3 "Pause menu").
    private func pause(until: Date?, reason: PauseReason) {
        if mode != .paused { perform(.togglePause) }
        guard mode == .paused else { return }
        pausedUntil = until
        pauseReason = reason
        announce(statusText, priority: .medium)
    }

    /// A timed pause runs out; Work hours pause and resume (checked every 5 s; never in Demo mode).
    private func checkSchedule(_ now: Double) {
        guard now - lastHoursCheck >= 5 else { return }
        lastHoursCheck = now
        if !demo, case let key = session.config.clock.dayKey(session.sim), key != dayKey {
            dayKey = key
            perform(.newDay)
        }
        if mode == .paused, let until = pausedUntil, Date() >= until { resume(); return }
        guard !demo, workHours.enabled else {
            if pauseReason == .offHours { resume() }
            if waitingForHours { startAfterOffHours() }
            return
        }
        let working = workHours.isWorking(Date())
        if waitingForHours {
            if working { startAfterOffHours() }
            return
        }
        if !working && pauseReason == nil && (mode == .monitoring || mode == .calibrating) {
            pause(until: nil, reason: .offHours)
        } else if working && pauseReason == .offHours {
            resume()
        }
    }

    /// Work hours began (or were switched off) after a launch outside them: start the camera now.
    private func startAfterOffHours() {
        waitingForHours = false
        if AVCaptureDevice.authorizationStatus(for: .video) == .authorized { beginMonitoring() } else { openWindow?("consent") }
    }

    /// Prompts hold while some app uses the microphone, if the setting allows (DECISIONS 50).
    private func syncCall() {
        let want = micInUse && holdDuringCalls
        guard want != session.onCall else { return }
        perform(.setOnCall(want))
        if isLive { announce(want ? Copy.callOn : Copy.callOff, priority: .medium) }
    }

    /// Speaks the Policy log line a response just wrote, so a choice is never silent to VoiceOver.
    private func announceLastLog() {
        if let text = session.policy.log.last?.text { announce(text, priority: .medium) }
    }

    func recalibrate() {
        if mode == .consent || mode == .off { openConsent(); return }
        perform(.recalibrate)
    }

    /// Calibration "Try again": the slouch once more after a slouch it barely saw, or the whole
    /// Calibration again after it gave up. The user acted, so whatever was being said stops.
    func calibrationTryAgain() {
        voice.stop()
        perform(calibrationStep == .slouchUnclear ? .slouchAgain : .retryCalibration)
    }

    /// Calibration "Use standard lines" after a slouch it barely saw.
    func useStandardLines() {
        voice.stop()
        perform(.useStandardLines)
    }

    /// Calibration "Keep my old baseline": back to monitoring with the Baseline it was replacing.
    func keepOldBaseline() {
        voice.stop()
        perform(.cancelCalibration)
        announceLastLog() // "Kept your old baseline."
    }

    func toggleWhy() { whyExpanded.toggle() }

    func setLaunchAtLogin(_ on: Bool) { launchAtLogin = LaunchAtLogin.set(on) }

    func deleteHistory() {
        history.deleteAll()   // in Demo mode `history` is the throwaway store
        // Session holds today too; without this the next save (≤ 60 s) would write it all back.
        perform(.clearToday)
        events = history.events
        panels.toast(Copy.historyDeleted)
        announce(Copy.historyDeleted, priority: .medium)
    }

    func openMain() { openWindow?("main"); NSApp.activate() }
    /// "Turn on camera…" in the menu bar, and Recalibrate while the camera is off.
    func openConsent() { openWindow?("consent"); NSApp.activate() }
    /// Today lives in the main window now.
    func openToday() { openMain() }
    func openSettings() { openWindow?("settings"); NSApp.activate() }

    func quit() {
        pipeline.stop()
        NSApp.terminate(nil)
    }

    // MARK: Phase 3 actions (stubs until integration; docs/phase3-design.md)

    /// Menu bar and dashboard: a Break now, without an invite.
    func takeBreakNow() { perform(.takeBreakNow) }
    /// Break room: Space, "Skip move".
    func skipMove() { perform(.skipMove) }
    /// Break room "Keep going?": Continue.
    func keepGoing() { perform(.keepGoing) }
    /// Break room "Keep going?": That's enough.
    func enough() { perform(.enough) }
    /// Break room: Esc, "End break" → the summary.
    func leaveBreak() { perform(.leaveBreak) }
    /// Summary: Done (true) counts the Break; Close (false) counts it as skipped.
    func finishBreak(done: Bool) {
        perform(.endBreak(took: done))
        if !done { announceLastLog() } // "Break skipped. Quiet for 10 min."
    }
    func toggleMute() { musicMuted.toggle() }
    /// nil: the system default camera. A different camera sees you from a new angle, so a
    /// running session re-baselines (10 s comfortable; Lines carry over).
    func selectCamera(_ id: String?) {
        guard id != selectedCameraID else { return }
        selectedCameraID = id
        UserDefaults.standard.set(id, forKey: Keys.cameraID)
        (pipeline.source as? CameraFrameSource)?.select(deviceID: id)
        switch mode {
        case .monitoring: startCameraRebaseline()
        case .calibrating: perform(.recalibrate)
        case .breaking: pendingRebaseline = true
        default: break
        }
    }

    private func startCameraRebaseline() {
        pendingRebaseline = false
        perform(.rebaseline)
        announce(Copy.newCamera, priority: .medium)
    }

    /// The global hotkey: the current prompt's primary action, or open the main window.
    func primaryAction() {
        if scenePrompt != nil { rebaseline(); return }
        if mode == .calibrating, calibrationStep == .failed || calibrationStep == .slouchUnclear { calibrationTryAgain(); return }
        switch shownLevel {
        case 1, 2: respond(.dismissNudge)
        case 3: startBreak()
        case 4: if guided?.phase == .summary { finishBreak(done: true) } else { leaveBreak() }
        default: openMain()
        }
    }

    // MARK: Session plumbing

    private func beginMonitoring() {
        waitingForHours = false
        if !demo { UserDefaults.standard.set(true, forKey: Keys.consented) }
        perform(.consent)
        dismissWindow?("consent")
    }

    func perform(_ action: SessionAction) {
        apply(session.perform(action))
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let t = Self.continuousTime()
        let gap = max(0, t - lastTick)
        lastTick = t
        checkSchedule(now)
        syncCapture()
        // Time with no live tick (paused, consent, off, lock, sleep) still passes on the real clock.
        if suspended || !isLive {
            session.idle(seconds: gap, away: suspended)
            sync()
            autopilotRunner?.tick()
            return
        }
        let dtReal = min(0.1, gap)
        if gap > dtReal { session.idle(seconds: gap - dtReal) }

        let snap = pipeline.latest()
        let (frames, checks) = pipeline.drain()
        apply(session.tick(frames: frames, background: checks, dtReal: dtReal), syncing: false)

        let step = session.mode == .calibrating ? session.calibrator.step : nil
        if let video, let cue = director.director.update(mode: session.mode, calibrationStep: step,
                                                 standingMove: session.guided?.current?.standing == true,
                                                 detectorState: session.detector?.state,
                                                 clipTime: video.currentTime, dtReal: dtReal) {
            video.apply(cue)
            director.lastLabel = cue.label
            cameraLabel = cue.label
        }
        if now - lastSpark > 0.08, isLive {
            lastSpark = now
            let d = session.detector
            let measuring = d.map { $0.state == .ok || $0.state == .drift } == true && session.mode != .calibrating
            sparkline.append(measuring ? d?.furthest?.score : nil)
            if sparkline.count > 240 { sparkline.removeFirst(sparkline.count - 240) }
        }
        set(\.landmarks, now - snap.at <= 1.0 ? session.subject : nil)
        set(\.face, now - snap.at <= 1.0 ? session.face : nil)
        set(\.frameAspect, snap.aspect)
        set(\.framesRead, snap.framesRead)
        set(\.inferenceMs, (snap.msRolling * 100).rounded() / 100)
        sync()
        autopilotRunner?.tick()
    }

    private func apply(_ effects: [SessionEffect], syncing: Bool = true) {
        // Break announcements from one batch go out as one string, so VoiceOver doesn't drop the first.
        var breakLines: [String] = []
        var breakPriority = NSAccessibilityPriorityLevel.low
        defer {
            if !breakLines.isEmpty { announce(breakLines.joined(separator: " "), priority: breakPriority) }
        }
        for effect in effects {
            switch effect {
            case .showPrompt(let level, let posture):
                backNote = false
                promptPosture = posture
                panels.show(level: level)
                panels.relayout()
                announce(Copy.announcement(level: level, posture: posture), priority: .high)
            case .showInvite(let reason):
                whyExpanded = false
                backNote = false
                inviteReason = reason
                panels.show(level: 3)
                panels.relayout()
                announce("\(inviteTitle) \(Copy.inviteSub(reason, fallback: session.policy.posture))", priority: .high)
            case .breakEvent(let e):
                onBreakEvent?(e)
                if let (text, priority) = breakAnnouncement(e) {
                    breakLines.append(text)
                    if priority.rawValue > breakPriority.rawValue { breakPriority = priority }
                }
            case .persistDay(let record):
                history.save(record)
                events = record.events
            case .hidePrompts:
                backNote = false
                panels.hidePrompts()
            case .backToBaseline:
                // The Nudge turns into the note for 2 s, then goes (DECISIONS 27).
                backNote = true
                panels.relayout()
                announce(Copy.backTitle, priority: .low)
                backNoteToken += 1
                let token = backNoteToken
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                    guard let self, self.backNoteToken == token, self.backNote else { return }
                    self.backNote = false
                    if self.shownLevel == 0 { self.panels.hidePrompts() }
                }
            case .calibrationStep(let step):
                calibrationStepBegan(step)
            case .calibrationIssue(let issue):
                if let issue {
                    issueSpoken = true
                    speak(Copy.framingIssue(issue), .issue)
                } else {
                    voice.dropIssue()
                    // In the framing step "Got you" follows at once, so "Got it" would only repeat it.
                    if issueSpoken && session.calibrator.step != .framing { speak(Copy.calibrationGotIt, .gotIt) }
                    issueSpoken = false
                }
            case .calibrationCue(let cue):
                speak(Copy.calibrationCue(cue), .cue)
            case .backgroundReference:
                pipeline.requestBackgroundReference()
            case .scenePrompt(let prompt):
                if let prompt {
                    panels.showScene()
                    announce("\(Copy.sceneTitle(prompt)) \(Copy.sceneBody)", priority: .high)
                } else {
                    panels.hideScene()
                }
            case .someoneNear(let on):
                if holdWhenSomeoneNear && mode == .monitoring {
                    announce(on ? Copy.someoneNearOn : Copy.someoneNearOff, priority: .medium)
                }
            case .someoneElse(let on):
                announce(on ? Copy.someoneElseOn : Copy.someoneElseOff, priority: .medium)
            case .chime:
                if sound { chimePlayer.play() }
            case .toast(let text):
                panels.toast(text)
                announce(text, priority: .medium)
            case .event(let e):
                history.add(e)
                if !demo { events = history.events }
            case .persist(let b, let loosening):
                guard !demo else { break }
                UserDefaults.standard.set(try? JSONEncoder().encode(b), forKey: Keys.baseline)
                UserDefaults.standard.set(loosening.map(\.rawValue), forKey: Keys.loosening)
            case .persistHolds(let holds):
                guard !demo else { break }
                UserDefaults.standard.set(holds, forKey: Keys.holds)
            }
        }
        if syncing { sync() }
    }

    /// Copies Session state into the observable properties, writing only what changed.
    private func sync() {
        let oldMode = mode
        set(\.mode, session.mode)
        set(\.held, session.held)
        set(\.level, session.policy.level)
        set(\.shownLevel, session.shownLevel)
        set(\.detectorState, session.detector?.state)
        let d = session.detector
        let measuring = d.map { $0.state == .ok || $0.state == .drift } == true && session.mode != .calibrating
        set(\.furthest, measuring ? d?.furthest?.posture : nil)
        set(\.furthestScore, measuring ? d?.furthest?.score : nil)
        set(\.freeze, session.mode == .calibrating ? nil : d?.freeze)
        set(\.confidence, d?.conf ?? 0)
        set(\.lines, d.map { det in Dictionary(uniqueKeysWithValues: Posture.allCases.map { ($0, det.line($0)) }) } ?? [:])
        set(\.loosening, d?.loosening ?? [])
        set(\.baseline, d?.base)
        set(\.geometry, session.geometry)
        set(\.promptPosture, session.policy.posture)
        let cal = session.calibrator
        set(\.calibrationProgress, cal.progress)
        set(\.calibrationTotal, cal.total)
        set(\.calibrationStep, cal.step)
        set(\.calibrationLeft, max(0, Int((cal.stepSeconds - cal.counted - 1e-9).rounded(.up))))
        set(\.calibrationIssue, cal.issue)
        set(\.calibrationFailure, cal.failure)
        set(\.slouchSeen, cal.slouchSeen)
        // The same test the calibrator counts with, on a frame no older than a second (Session's rule).
        let seen = landmarks != nil ? session.geometry : nil
        set(\.calibrationCounts, cal.step == .slouch ? BaselineCalibrator.readable(seen) : BaselineCalibrator.steady(seen))
        set(\.canKeepOldBaseline, session.mode == .calibrating && session.detector != nil)
        set(\.rebaselining, cal.kind == .rebaseline)
        set(\.scenePrompt, session.scene.prompt)
        set(\.someoneNear, session.someoneNear)
        set(\.someoneElse, session.someoneElse)
        set(\.guided, session.guided)
        set(\.inviteReason, session.inviteReason)
        set(\.currentSit, session.sitting.current)
        set(\.currentSitMinutes, Int(session.sitting.current / 60))
        set(\.todaySitting, session.sitting.today)
        set(\.todaySittingMinutes, Int(session.sitting.today / 60))
        set(\.longestSit, session.sitting.longest)
        set(\.daySegments, session.day.segments)
        set(\.onCall, session.onCall)
        set(\.reason, session.policy.reason)
        if session.policy.log.count != log.count { log = session.policy.log }
        set(\.stats, session.stats)
        set(\.clockLabel, session.label(session.sim))
        if mode == .paused {
            set(\.cameraLabel, "paused · camera not read")
        } else if !demo {
            set(\.cameraLabel, isLive ? "webcam" : "camera off")
        } else if oldMode == .paused, let label = director.lastLabel {
            set(\.cameraLabel, label)
        }
        if mode != oldMode { modeChanged(from: oldMode) }
        syncEdgeGlow()
    }

    private func modeChanged(from old: SessionMode) {
        if mode == .calibrating {
            openWindow?("calibration")
        } else if old == .calibrating {
            // A full calibration with a setup tip keeps its window on the Done step until OK.
            if setupHint == nil || autopilot { dismissWindow?("calibration") }
            // Paused or switched off mid-step: the instruction no longer applies. (Done keeps talking.)
            if mode != .monitoring { voice.stop() }
        }
        if mode == .monitoring, pendingRebaseline {
            DispatchQueue.main.async { [weak self] in
                guard let self, self.pendingRebaseline, self.mode == .monitoring else { return }
                self.startCameraRebaseline()
            }
        }
        if mode == .breaking { musicMuted = false; panels.showBreak() } else if old == .breaking { panels.hideBreak() }
        if mode == .paused || mode == .off { sparkline.removeAll() }
        syncCapture()
    }

    private func syncEdgeGlow() {
        panels.setEdgeGlow(edgeGlow && !held && (shownLevel == 1 || shownLevel == 2))
    }

    /// The camera (or clip) runs only while live and not suspended by the system.
    private func syncCapture() {
        let want = isLive && !suspended
        guard want != captureRunning else { return }
        captureRunning = want
        if want { pipeline.start() } else { pipeline.stop() }
    }

    private func systemSuspend() {
        suspended = true
        syncCapture()
    }

    private func systemResume() {
        guard suspended else { return }
        // The timer doesn't fire during sleep: book the whole gap as away before it's lost.
        let t = Self.continuousTime()
        session.idle(seconds: max(0, t - lastTick), away: true)
        lastTick = t
        suspended = false
        if session.detector != nil { perform(.resetDetector) }
        syncCapture()
    }

    /// Seconds on a monotonic clock that keeps counting while the Mac sleeps.
    private static func continuousTime() -> Double { Double(clock_gettime_nsec_np(CLOCK_MONOTONIC)) / 1e9 }

    private func set<T: Equatable>(_ key: ReferenceWritableKeyPath<AppModel, T>, _ value: T) {
        if self[keyPath: key] != value { self[keyPath: key] = value }
    }

    /// A Calibration step began: say its instruction, and keep the window and setup tip in step.
    private func calibrationStepBegan(_ step: BaselineCalibrator.Step) {
        let cal = session.calibrator
        speak(Copy.calibrationSpeech(step, rebaseline: cal.kind == .rebaseline, seen: cal.slouchSeen, failure: cal.failure), .step)
        switch step {
        case .framing:
            setupHint = nil
            issueSpoken = false
        case .done:
            if cal.kind == .full, let b = session.detector?.base {
                setupHint = SetupHint.from(b)
                if let hint = setupHint, !autopilot { announceSetupHint(Copy.setupHint(hint)) }
            }
        case .slouchUnclear, .failed:
            // These wait on a button: bring the window back if it was closed.
            openWindow?("calibration")
        case .comfortable, .getReady, .slouch: break
        }
    }

    /// The Done step's setup tip: VoiceOver announcement, or the system voice after the Done line.
    private func announceSetupHint(_ text: String) {
        if NSWorkspace.shared.isVoiceOverEnabled { announce(text, priority: .medium) } else { voice.say(text, .step) }
    }

    /// Calibration Done step "OK": drops the tip and closes the window that was kept open for it.
    func dismissSetupHint() {
        setupHint = nil
        dismissWindow?("calibration")
    }

    /// Calibration is spoken: by VoiceOver when it's running, else by the system voice (on device;
    /// skipped in Autopilot runs). `CalibrationVoice` keeps instructions whole and drops a cue
    /// that would talk over something; with VoiceOver, priority does the same job: an instruction
    /// interrupts, an issue queues behind it, a cue or "Got it" gives way.
    private func speak(_ text: String, _ kind: CalibrationVoice.Kind) {
        if NSWorkspace.shared.isVoiceOverEnabled {
            let priority: NSAccessibilityPriorityLevel = switch kind {
            case .step: .high
            case .issue: .medium
            case .gotIt, .cue: .low
            }
            announce(text, priority: priority)
        } else if !autopilot {
            voice.say(text, kind)
        }
    }

    /// The Break room speaks through VoiceOver only: each move as it's shown, each completed
    /// hold, a move the camera couldn't confirm, the move up next, "Keep going?", the summary,
    /// and each new fix hint while VoiceOver runs (never the system voice: the room has tones only).
    private func breakAnnouncement(_ e: BreakEvent) -> (String, NSAccessibilityPriorityLevel)? {
        guard let g = session.guided else { return nil }
        let total = g.routine.moves.count
        switch e {
        case .watch(let i): return (Copy.announceMove(g.routine.moves[i], i + 1, total), .high)
        case .held: return (Copy.announceHeld, .medium)
        case .movedOn: return (Copy.announceMovedOn, .medium)
        case .upNext(let i) where g.routine.moves.indices.contains(i):
            return (Copy.announceUpNext(g.routine.moves[i].name), .medium)
        case .hint(let i, let hint?) where NSWorkspace.shared.isVoiceOverEnabled && g.routine.moves.indices.contains(i):
            return (Copy.announceHint(hint, g.routine.moves[i].id), .medium)
        case .keepGoingAsked: return ("\(Copy.keepGoingTitle) \(Copy.keepGoingSub(total - 1))", .high)
        case .summary: return (Copy.announceSummary(g.matchedCount, total, onFeet: g.onFeet), .high)
        default: return nil
        }
    }

    func announce(_ text: String, priority: NSAccessibilityPriorityLevel) {
        guard !text.isEmpty else { return }
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: priority.rawValue])
    }

    /// One camera in Settings → Camera.
    struct CameraOption: Identifiable, Equatable {
        /// `AVCaptureDevice.uniqueID`.
        let id: String
        let name: String
    }

    /// The Demo director plus the last clip label it set, restored after a pause.
    struct DemoDirectorState {
        var director = DemoDirector()
        var lastLabel: String?
    }

    // MARK: Autopilot hooks

    var autopilotSession: Session { session }
    var inferenceMsMean: Double { pipeline.latest().msMean }
}
