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
    /// Smoothed drift while the detector is confident (ok / drift), else nil.
    private(set) var drift: Double?
    private(set) var confidence: Double = 0
    /// The Alert line (0.12, raised 0.02 per False alert).
    private(set) var alertLine: Double = 0.12
    private(set) var calibrationSeconds: Double = 0
    private(set) var steadySamples = 0
    private(set) var breakTracker: BreakTracker?
    /// The Reason under "Why am I seeing this?".
    private(set) var reason = ""
    /// The whole Policy log, oldest first.
    private(set) var log: [LogEntry] = []
    private(set) var stats = TodayStats()
    /// Stored Event summaries, oldest first.
    private(set) var events: [EventSummary] = []
    private(set) var framesRead = 0
    private(set) var inferenceMs: Double = 0
    /// Last 240 drift samples, one per 80 ms (nil while unsure, away or calibrating).
    private(set) var sparkline: [Double?] = []
    private(set) var baseline: Baseline?
    /// The latest pose, for the skeleton overlay.
    private(set) var landmarks: Landmarks?
    private(set) var features: Features?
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

    // MARK: Settings (UserDefaults)

    var sound: Bool {
        didSet { UserDefaults.standard.set(sound, forKey: Keys.sound); session.sound = sound }
    }
    var keepHistory: Bool {
        didSet { UserDefaults.standard.set(keepHistory, forKey: Keys.keepHistory); history.enabled = keepHistory }
    }
    var edgeGlow: Bool {
        didSet { UserDefaults.standard.set(edgeGlow, forKey: Keys.edgeGlow); syncEdgeGlow() }
    }
    /// Change it with `setLaunchAtLogin(_:)`; macOS may refuse.
    private(set) var launchAtLogin: Bool

    // MARK: Derived state

    var isLive: Bool { mode == .calibrating || mode == .monitoring || mode == .breaking }

    /// The status pill.
    var statusText: String {
        switch mode {
        case .calibrating: "Monitoring on · calibrating"
        case .monitoring, .breaking:
            held ? "Meeting mode · prompts held" : mode == .breaking ? "Monitoring on · break" : "Monitoring on"
        case .paused: "Paused · camera not read"
        case .consent, .off: "Camera off"
        }
    }

    var stateChip: String { Copy.stateChip(detectorState, calibrating: mode == .calibrating) }

    /// "−16%", "+3%" or "—" (main.js renderSignal).
    var driftText: String {
        guard mode != .calibrating, let d = drift else { return "—" }
        return "\(d > 0 ? "−" : "+")\(abs(Int((d * 100).rounded())))%"
    }

    var calibrationFraction: Double { min(1, calibrationSeconds / 20) }
    var calibrationText: String { "\(min(20, Int(calibrationSeconds))) / 20 s · steady samples \(steadySamples)" }

    var timingLabel: String {
        let s = speed.rounded() == speed ? String(Int(speed)) : String(speed)
        return speed > 1 ? "Demo timing ×\(s) · 1 s here = \(s) s of real use" : "Real time"
    }

    /// The privacy line in the menu bar popover.
    var privacyLine: String {
        "On-device · frames read \(framesRead.formatted()) · saved 0 · network: \(PrivacyMeter.networkEntitled ? "entitled" : "none")"
    }

    /// The menu bar item's VoiceOver label: "Unturtle, <status>, <state chip>".
    var menuBarAccessibilityLabel: String { "Unturtle, \(statusText), \(stateChip)" }

    /// Template glyph: up while fine, down at level 1+, off when paused or the camera is off.
    var menuBarGlyph: String {
        if mode == .paused || mode == .off || mode == .consent { return "turtle-off" }
        return shownLevel >= 1 || mode == .breaking ? "turtle-down" : "turtle-up"
    }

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
    @ObservationIgnored private let chime = Chime()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick = CACurrentMediaTime()
    @ObservationIgnored private var lastSpark = CACurrentMediaTime()
    @ObservationIgnored private var captureRunning = false
    /// Sleep, lock or a session switch stopped the camera (SystemEvents).
    @ObservationIgnored private var suspended = false
    @ObservationIgnored private var systemEvents: SystemEvents?
    @ObservationIgnored private var hotkey: GlobalHotkey?
    @ObservationIgnored var autopilotRunner: AutopilotRunner?

    enum Keys {
        static let sound = "sound", keepHistory = "keepHistory", edgeGlow = "edgeGlow"
        static let consented = "consented", baseline = "baseline", trigger = "trigger"
    }

    init() {
        let d = UserDefaults.standard
        demo = d.bool(forKey: "demo")
        speed = d.double(forKey: "speed") > 0 ? d.double(forKey: "speed") : 1
        calSpeed = d.double(forKey: "calSpeed") > 0 ? d.double(forKey: "calSpeed") : 1
        autopilot = d.bool(forKey: "autopilot")
        d.register(defaults: [Keys.sound: true, Keys.keepHistory: true, Keys.edgeGlow: false])
        let soundOn = d.bool(forKey: Keys.sound)
        sound = soundOn
        keepHistory = d.bool(forKey: Keys.keepHistory)
        edgeGlow = d.bool(forKey: Keys.edgeGlow)
        launchAtLogin = LaunchAtLogin.isEnabled

        var config = SessionConfig()
        config.speed = speed
        config.calSpeed = calSpeed
        config.demo = demo
        config.sound = soundOn
        config.clock = SimClock(demo: demo)
        if !demo, let data = d.data(forKey: Keys.baseline), let b = try? JSONDecoder().decode(Baseline.self, from: data) {
            config.savedBaseline = b
            config.savedTrigger = d.object(forKey: Keys.trigger) as? Double
        }
        session = Session(config: config)
        history = HistoryStore(fileURL: HistoryStore.defaultURL(), enabled: d.bool(forKey: Keys.keepHistory))

        if demo, let url = Bundle.main.url(forResource: "demo-camera", withExtension: "mp4") {
            let v = VideoFileFrameSource(url: url)
            video = v
            pipeline = CapturePipeline(source: v)
        } else {
            video = nil
            pipeline = CapturePipeline(source: CameraFrameSource())
        }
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
        if autopilot { autopilotRunner = AutopilotRunner(model: self) }
        if !demo, UserDefaults.standard.bool(forKey: Keys.consented),
           AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
            beginMonitoring()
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
        perform(.declineConsent)
        dismissWindow?("consent")
    }

    func openCameraSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
            NSWorkspace.shared.open(url)
        }
    }

    enum Response { case dismissNudge, notSlouching, later, dismissBreak }

    /// A prompt button (Nudge or Break suggestion).
    func respond(_ response: Response) {
        switch response {
        case .dismissNudge: perform(.dismissNudge)
        case .notSlouching:
            perform(.falseAlert)
            announceLastLog() // "Marked as wrong → alert line raised 2 points, on this Mac only."
        case .later: perform(.later)
        case .dismissBreak: perform(.dismissBreak)
        }
    }

    func startBreak() {
        perform(.startBreak)
        if mode == .breaking { announce(Copy.breakingTitle, priority: .medium) }
    }

    func endBreak(took: Bool) {
        perform(.endBreak(took: took))
        if !took { announceLastLog() } // "Break skipped. Quiet for 10 min."
    }

    func toggleMeeting() {
        perform(.toggleMeeting)
        announce(statusText, priority: .medium)
    }

    func togglePause() {
        perform(.togglePause)
        announce(statusText, priority: .medium)
    }

    /// Speaks the Policy log line a response just wrote, so a choice is never silent to VoiceOver.
    private func announceLastLog() {
        if let text = session.policy.log.last?.text { announce(text, priority: .medium) }
    }

    func recalibrate() {
        if mode == .consent || mode == .off { openConsent(); return }
        perform(.recalibrate)
    }

    func toggleWhy() { whyExpanded.toggle() }

    func setLaunchAtLogin(_ on: Bool) { launchAtLogin = LaunchAtLogin.set(on) }

    func deleteHistory() {
        history.deleteAll()
        events = history.events
        panels.toast(Copy.historyDeleted)
        announce(Copy.historyDeleted, priority: .medium)
    }

    func openMain() { openWindow?("main"); NSApp.activate() }
    /// "Turn on camera…" in the menu bar, and Recalibrate while the camera is off.
    func openConsent() { openWindow?("consent"); NSApp.activate() }
    func openToday() { openWindow?("today"); NSApp.activate() }
    func openSettings() { openWindow?("settings"); NSApp.activate() }

    func quit() {
        pipeline.stop()
        NSApp.terminate(nil)
    }

    /// The global hotkey: the current prompt's primary action, or open the main window.
    func primaryAction() {
        switch shownLevel {
        case 1, 2: respond(.dismissNudge)
        case 3: startBreak()
        case 4: endBreak(took: true)
        default: openMain()
        }
    }

    /// The main window reports whether it is on screen, so the preview slot fills only then.
    func setPreviewVisible(_ visible: Bool) { pipeline.setPreviewWanted(visible) }

    // MARK: Session plumbing

    private func beginMonitoring() {
        if !demo { UserDefaults.standard.set(true, forKey: Keys.consented) }
        perform(.consent)
        dismissWindow?("consent")
    }

    func perform(_ action: SessionAction) {
        apply(session.perform(action))
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let gap = max(0, now - lastTick)
        lastTick = now
        syncCapture()
        // Time with no live tick (paused, consent, off, lock, sleep) still passes on the real clock.
        if suspended || !isLive {
            session.idle(seconds: gap)
            sync()
            autopilotRunner?.tick()
            return
        }
        let dtReal = min(0.1, gap)
        if gap > dtReal { session.idle(seconds: gap - dtReal) }

        let snap = pipeline.latest()
        let fresh = now - snap.at <= 1.0
        let f = fresh ? FeatureExtractor.features(snap.landmarks, gates: session.config.gates) : nil
        apply(session.tick(features: f, dtReal: dtReal), syncing: false)

        if let video, let cue = director.director.update(mode: session.mode, detectorState: session.detector?.state,
                                                 clipTime: video.currentTime, dtReal: dtReal) {
            video.apply(cue)
            director.lastLabel = cue.label
            cameraLabel = cue.label
        }
        if now - lastSpark > 0.08, isLive {
            lastSpark = now
            let d = session.detector
            sparkline.append(d.map { $0.state == .ok || $0.state == .drift } == true && session.mode != .calibrating ? d?.d : nil)
            if sparkline.count > 240 { sparkline.removeFirst(sparkline.count - 240) }
        }
        set(\.landmarks, fresh ? snap.landmarks : nil)
        set(\.features, f)
        set(\.frameAspect, snap.aspect)
        set(\.framesRead, snap.framesRead)
        set(\.inferenceMs, (snap.msRolling * 100).rounded() / 100)
        sync()
        autopilotRunner?.tick()
    }

    private func apply(_ effects: [SessionEffect], syncing: Bool = true) {
        for effect in effects {
            switch effect {
            case .showPrompt(let level):
                if level == 3 { whyExpanded = false }
                panels.show(level: level)
                panels.relayout()
                announce(Copy.announcement(level: level), priority: .high)
            case .hidePrompts:
                panels.hidePrompts()
            case .chime:
                if sound { chime.play() }
            case .toast(let text):
                panels.toast(text)
                announce(text, priority: .medium)
            case .event(let e):
                history.add(e)
                events = history.events
            case .persist(let b, let trigger):
                guard !demo else { break }
                UserDefaults.standard.set(try? JSONEncoder().encode(b), forKey: Keys.baseline)
                UserDefaults.standard.set(trigger, forKey: Keys.trigger)
            case .signal(let s):
                announce("\(s.rawValue), done", priority: .medium)
                panels.relayout()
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
        set(\.drift, d.flatMap { $0.state == .ok || $0.state == .drift ? $0.d : nil })
        set(\.confidence, d?.conf ?? 0)
        set(\.alertLine, d?.trigger ?? 0.12)
        set(\.baseline, d?.base)
        set(\.calibrationSeconds, session.calibrator.t)
        set(\.steadySamples, session.calibrator.steady)
        set(\.breakTracker, session.breakTracker)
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
        if mode == .calibrating { openWindow?("calibration") } else if old == .calibrating { dismissWindow?("calibration") }
        if mode == .breaking { panels.showBreak() } else if old == .breaking { panels.hideBreak() }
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
        suspended = false
        if session.detector != nil { perform(.resetDetector) }
        syncCapture()
    }

    private func set<T: Equatable>(_ key: ReferenceWritableKeyPath<AppModel, T>, _ value: T) {
        if self[keyPath: key] != value { self[keyPath: key] = value }
    }

    func announce(_ text: String, priority: NSAccessibilityPriorityLevel) {
        guard !text.isEmpty else { return }
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: priority.rawValue])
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
