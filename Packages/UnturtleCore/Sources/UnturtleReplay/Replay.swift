import Foundation
import UnturtleCore

// DECISIONS 20: the replay tool. A Scene is a labelled script of what's in front of the camera;
// Replay runs it through a real Session (frames at 10 Hz, ticks at 30 Hz, real-time clock)
// and reports missed slouches, false prompts per hour and time to detect.

public struct Scene: Sendable {
    public struct Segment: Sendable {
        public var seconds: Double
        /// nil: nobody in the seat.
        public var person: SyntheticPerson?
        /// Anyone else in view.
        public var others: [SyntheticPerson]
        /// What an onlooker would say: nil while sitting fine, else the Posture being slouched.
        public var slouch: Posture?
        /// Background shift the camera-moved check reports (0 = camera still).
        public var backgroundShift: Double
        /// Slow natural sway, as an amplitude on Head drop and Leaning in.
        public var sway: Double

        public init(_ seconds: Double, _ person: SyntheticPerson?, others: [SyntheticPerson] = [], slouch: Posture? = nil,
                    backgroundShift: Double = 0, sway: Double = 0.02) {
            self.seconds = seconds; self.person = person; self.others = others
            self.slouch = slouch; self.backgroundShift = backgroundShift; self.sway = sway
        }
    }

    public var name: String
    public var comfortable: SyntheticPerson
    /// The user's slouch during Calibration's second step.
    public var calibrationSlouch: SyntheticPerson
    public var segments: [Segment]

    public init(_ name: String, comfortable: SyntheticPerson = SyntheticPerson(), calibrationSlouch: SyntheticPerson? = nil, _ segments: [Segment]) {
        self.name = name
        self.comfortable = comfortable
        self.calibrationSlouch = calibrationSlouch ?? comfortable.with { $0.headDrop = 0.25; $0.leanIn = 0.15 }
        self.segments = segments
    }

    public var seconds: Double { segments.reduce(0) { $0 + $1.seconds } }
}

public extension BackgroundCheck {
    /// A check on a clear background: after a move it lines up again at `shift`; a still camera lines up at 0.
    static func synthetic(t: Double, shift: Double) -> BackgroundCheck {
        BackgroundCheck(t: t, dx: shift, dy: 0, match: 0.97, still: shift > 0 ? 0.7 : 0.97)
    }
}

public struct ReplayResult: Sendable {
    public struct Prompt: Sendable, Equatable {
        public var t: Double
        public var level: Int
        public var posture: Posture?
        /// The label at the time: nil = sitting fine.
        public var during: Posture?
    }

    public var name: String
    public var episodes = 0
    public var caught = 0
    /// Seconds from each caught episode's start to its first prompt.
    public var detectSeconds: [Double] = []
    /// Nudges and Break suggestions shown while sitting fine.
    public var falsePrompts = 0
    public var fineSeconds = 0.0
    public var prompts: [Prompt] = []
    public var sawSomeoneNear = false
    public var sawSomeoneElse = false
    public var scenePrompt: SceneCheck.Prompt?
    public var backToBaseline = 0
    public var log: [String] = []

    public var missed: Int { episodes - caught }
    public var falsePerHour: Double { fineSeconds > 0 ? Double(falsePrompts) / (fineSeconds / 3600) : 0 }
    public var medianDetect: Double? {
        guard !detectSeconds.isEmpty else { return nil }
        let s = detectSeconds.sorted()
        return s[s.count / 2]
    }
}

public enum Replay {
    public static let frameRate = 10.0
    public static let tickRate = 30.0
    /// A prompt this soon after a slouch ends still belongs to it (smoothing lag).
    public static let grace = 3.0

    /// Runs `scene`: consent, both Calibration steps, then every segment. Nobody answers prompts.
    public static func run(_ scene: Scene, seed: UInt64 = 1, noise: Double = 0.003, config: SessionConfig? = nil) -> ReplayResult {
        var c = config ?? SessionConfig()
        c.clock = SimClock(demo: true)
        var session = Session(config: c)
        var rng = SeededRandom(seed: seed)
        var r = ReplayResult(name: scene.name)
        var t = 1000.0
        var nextFrame = t
        var nextCheck = t
        var referenced = false

        func frame(_ people: [SyntheticPerson]) -> PoseFrame {
            PoseFrame(t: t, aspect: scene.comfortable.aspect,
                      people: people.map { $0.landmarks(noise: noise, using: &rng) },
                      faces: people.compactMap { $0.face(noise: noise, using: &rng) })
        }
        func step(_ people: [SyntheticPerson], shift: Double, label: Posture?) {
            var frames: [PoseFrame] = []
            if t >= nextFrame { frames.append(frame(people)); nextFrame += 1 / frameRate }
            var checks: [BackgroundCheck] = []
            if referenced && t >= nextCheck { checks.append(.synthetic(t: t, shift: shift)); nextCheck = t + 5 }
            for e in session.tick(frames: frames, background: checks, dtReal: 1 / tickRate) {
                switch e {
                case .showPrompt(let level, let posture):
                    r.prompts.append(.init(t: t, level: level, posture: posture, during: label))
                case .showInvite(let why):
                    var posture: Posture?
                    if case .posture(let p) = why { posture = p }
                    r.prompts.append(.init(t: t, level: 3, posture: posture, during: label))
                case .backgroundReference:
                    referenced = true
                    nextCheck = t + 5
                case .scenePrompt(let p?): r.scenePrompt = r.scenePrompt ?? p
                case .someoneNear(true): r.sawSomeoneNear = true
                case .someoneElse(true): r.sawSomeoneElse = true
                case .backToBaseline: r.backToBaseline += 1
                default: break
                }
            }
            t += 1 / tickRate
        }

        _ = session.perform(.consent)
        while session.mode == .calibrating {
            if session.calibrator.step == .slouchUnclear { _ = session.perform(.useStandardLines); continue }
            if session.calibrator.step == .failed { break }
            let p = session.calibrator.step == .slouch ? scene.calibrationSlouch : scene.comfortable
            step([p], shift: 0, label: nil)
            if t > 1200 { break }
        }

        var lastSlouchEnd = -Double.infinity
        for seg in scene.segments {
            let start = t
            let promptsBefore = r.prompts.count
            if seg.slouch != nil { r.episodes += 1 }
            while t < start + seg.seconds {
                let phase = t - 1000
                var people = seg.others
                if var p = seg.person {
                    p.headDrop += seg.sway * sin(2 * Double.pi * phase / 40)
                    p.leanIn += seg.sway * sin(2 * Double.pi * phase / 53 + 1)
                    people.insert(p, at: 0)
                }
                step(people, shift: seg.backgroundShift, label: seg.slouch)
                if seg.slouch == nil && t - lastSlouchEnd > grace { r.fineSeconds += 1 / tickRate }
            }
            let shown = r.prompts[promptsBefore...].filter { $0.level == 1 || $0.level == 3 }
            if seg.slouch != nil {
                if let first = shown.first {
                    r.caught += 1
                    r.detectSeconds.append(first.t - start)
                }
                lastSlouchEnd = t
            } else {
                r.falsePrompts += shown.filter { $0.t - lastSlouchEnd > grace }.count
            }
        }
        r.log = session.policy.log.map { "\(session.label($0.now)) \($0.text)" }
        return r
    }
}
