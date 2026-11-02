import Foundation
@testable import UnturtleCore
import UnturtleReplay

/// The comfortable test user (no noise unless a test adds it).
let me = SyntheticPerson()

func geometry(_ p: SyntheticPerson, reader: inout GeometryReader, dt: Double = 0.1) -> Geometry {
    var rng = SeededRandom(seed: 0)
    return reader.read(p.landmarks(using: &rng), face: p.face(using: &rng), aspect: p.aspect, dt: dt)
}

func geometry(_ p: SyntheticPerson) -> Geometry {
    var reader = GeometryReader()
    return geometry(p, reader: &reader)
}

/// A Baseline from both Calibration steps on `comfortable` and `slouch` (default Lines without a slouch).
func calibrated(_ comfortable: SyntheticPerson = me, slouch: SyntheticPerson? = nil) -> Baseline {
    var c = BaselineCalibrator()
    while c.step != .done {
        if c.step == .slouchUnclear { _ = c.useStandardLines(); continue }
        _ = c.add(geometry(c.step == .slouch ? slouch ?? comfortable : comfortable), dtSim: 0.1)
    }
    return c.baseline()!
}

/// Default Lines: head drop 12%, leaning in 15%, sinking 0.4, side lean 9°.
let testBase = calibrated()

/// Feeds `p` (nil = nobody) at 10 Hz for `seconds`.
func feed(_ d: inout PostureDetector, _ p: SyntheticPerson?, seconds: Double, someoneElse: Bool = false) {
    var reader = GeometryReader()
    for _ in 0..<Int((seconds * 10).rounded()) {
        d.update(p.map { geometry($0, reader: &reader) }, someoneElse: someoneElse, dtSim: 0.1)
    }
}

func detector(_ p: SyntheticPerson?, seconds: Double, base: Baseline = testBase) -> PostureDetector {
    var d = PostureDetector(baseline: base)
    feed(&d, p, seconds: seconds)
    return d
}

/// Head dropped 1.5× its Line for 25 s: drifting through the 20 s window.
func drifting(_ p: SyntheticPerson = me.with { $0.headDrop = 0.18 }) -> PostureDetector { detector(p, seconds: 25) }
func calm() -> PostureDetector { detector(me, seconds: 25) }
func unsure() -> PostureDetector { detector(nil, seconds: 1) }

func texts(_ p: InterventionPolicy) -> [String] { p.log.map(\.text) }

/// Drives a Session at real speed: frames at 10 Hz, ticks at 30 Hz, a background check every 5 s.
struct Rig {
    var s: Session
    var t = 100.0
    private var nextFrame = 100.0
    private var nextCheck = 105.0
    private var rng = SeededRandom(seed: 7)

    init(_ config: SessionConfig = Rig.config()) {
        s = Session(config: config)
    }

    static func config(saved: Baseline? = nil, sceneChecks: Bool = true) -> SessionConfig {
        var c = SessionConfig()
        c.clock = SimClock(demo: true)
        c.savedBaseline = saved
        c.sceneChecks = sceneChecks
        return c
    }

    /// Runs `seconds` with `people` in view (the user first). Returns every effect.
    @discardableResult
    mutating func run(_ seconds: Double, _ people: [SyntheticPerson], shift: Double = 0) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        let end = t + seconds
        while t < end {
            var frames: [PoseFrame] = []
            if t >= nextFrame {
                frames.append(PoseFrame(t: t, people: people.map { $0.landmarks(using: &rng) }, faces: people.compactMap { $0.face(using: &rng) }))
                nextFrame += 0.1
            }
            var checks: [BackgroundCheck] = []
            if t >= nextCheck { checks.append(BackgroundCheck(t: t, shift: shift)); nextCheck += 5 }
            fx += s.tick(frames: frames, background: checks, dtReal: 1.0 / 30)
            t += 1.0 / 30
        }
        return fx
    }

    mutating func run(_ seconds: Double, _ p: SyntheticPerson? = me) -> [SessionEffect] {
        run(seconds, p.map { [$0] } ?? [])
    }

    /// Consent and both Calibration steps on `me` (slouch: head drop 25%).
    @discardableResult
    mutating func calibrate(slouch: SyntheticPerson = me.with { $0.headDrop = 0.25 }) -> [SessionEffect] {
        var fx = s.perform(.consent)
        while s.mode == .calibrating {
            if s.calibrator.step == .slouchUnclear { fx += s.perform(.useStandardLines); continue }
            fx += run(0.5, s.calibrator.step == .slouch ? slouch : me)
        }
        return fx
    }

    mutating func perform(_ a: SessionAction) -> [SessionEffect] { s.perform(a) }
}

extension Array where Element == SessionEffect {
    /// Levels shown, with the Break invite as 3.
    var prompts: [Int] {
        compactMap {
            switch $0 {
            case .showPrompt(let l, _): l
            case .showInvite: 3
            default: nil
            }
        }
    }
    var postures: [Posture?] {
        compactMap {
            switch $0 {
            case .showPrompt(_, let p): p
            case .showInvite(.posture(let p)): p
            case .showInvite: .some(nil)
            default: nil
            }
        }
    }
    var invites: [InviteReason] { compactMap { if case .showInvite(let r) = $0 { r } else { nil } } }
    func has(_ e: SessionEffect) -> Bool { contains(e) }
}
