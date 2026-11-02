import Foundation

// Phase 3 (DECISIONS 37) and Phase 4 (62, 64): does this smoothed frame match the move? Relative to the
// user's Baseline and scale (face height, else shoulder width × faceRatio). Lenient: a move
// matches at `lenient` of the Ghost's full target, because the point is that you moved.
// `MoveJudge` keeps what a check needs from earlier frames: where the shoulders rest lately
// (reps), and arms that went up out of the picture (a laptop camera loses raised hands).
//
// Layout assumed throughout: the camera image is NOT mirrored here, so the user's own left
// appears at larger x (Vision's `leftShoulder` is the subject's left). The App mirrors only
// what it draws.

/// The one thing to change, shown while a move isn't matching.
public enum MoveHint: String, Sendable, Equatable, CaseIterable {
    case comeIntoView
    case tiltFurther, tiltOtherWay
    case turnFurther, turnOtherWay
    /// Reps: lift higher, or let them drop all the way.
    case shouldersHigher, shouldersDown
    case elbowsUp, elbowsWider
    /// Cross-body: further across, or up to chest height.
    case armAcross, armToChest
    case armsHigher, bothArms
    case leanFurther, leanOtherWay
    case standUp
}

public struct MoveFit: Sendable, Equatable {
    public var matched: Bool
    /// 0…1 toward a match (1 = matched), for the hold ring's colour.
    public var progress: Double
    /// Joints drawn green.
    public var onTarget: Set<Landmarks.Joint>
    /// For rep moves: back at rest, so an up-then-down counts one rep. Meaningless for holds.
    public var released: Bool
    /// What to change. nil while a hold matches; for reps, "drop" while up and "higher" while down.
    public var hint: MoveHint?

    public init(matched: Bool, progress: Double, onTarget: Set<Landmarks.Joint> = [], released: Bool = true, hint: MoveHint? = nil) {
        self.matched = matched; self.progress = progress; self.onTarget = onTarget; self.released = released; self.hint = hint
    }
}

/// What `MoveJudge` remembers, handed to a check.
public struct MoveContext: Sendable, Equatable {
    /// Reps: the neck gap and shoulder height at rest lately (shoulders at their lowest). nil: the Baseline's.
    public var restGap: Double?
    public var restShY: Double?
    /// The user's left and right arm were last seen raised and have left the picture since.
    public var leftUpOut = false
    public var rightUpOut = false

    public init(restGap: Double? = nil, restShY: Double? = nil, leftUpOut: Bool = false, rightUpOut: Bool = false) {
        self.restGap = restGap; self.restShY = restShY; self.leftUpOut = leftUpOut; self.rightUpOut = rightUpOut
    }
}

public enum MoveCheck {
    /// Measured (docs/research/stock-clips-vision.md, 709 frames, 5 clips): roll falls when the
    /// larger-x ear drops, i.e. tilting toward the user's own left gives a negative roll.
    public static let rollSignLeft = -1.0
    /// Measured (same, 321 frames): yaw rises as the nose moves to larger x, i.e. turning toward
    /// the user's own left gives a positive yaw. (Phase 3 assumed −1, which read every turn backwards.)
    public static let yawSignLeft = 1.0
    /// Derived from the unmirrored layout (left shoulder at larger x): `Geometry.tilt` is
    /// positive when the user's left shoulder is the lower one. The ear line follows the same rule.
    public static let tiltSignLeft = 1.0

    /// A move matches at this fraction of its full target.
    public static let lenient = 0.7
    /// Arm joints count from this confidence. Lower than `Gates.vision.joint`: a raised elbow near the
    /// top of the picture comes in at 0.15–0.3, and a missing joint is exactly 0.
    static let armGate = 0.15

    // Full targets (what the Ghost shows). Degrees, or face heights.
    static let tiltDegrees = 15.0
    static let turnDegrees = 30.0
    static let sideBendDegrees = 10.0
    /// A full shrug lifts the shoulders about 0.2–0.3 face heights (an estimate: no exercise-shrug
    /// footage was found; gesture shrugs reach 0.08–0.19). Still-frame noise is 0.01–0.025.
    static let shrugRise = 0.2
    static let rollRise = 0.13
    /// Reps count once the shoulders are back within this of rest.
    static let shrugRelease = 0.05
    static let rollRelease = 0.04
    /// Overhead: wrists above the nose.
    static let overheadWrist = 0.5
    /// Overhead: an elbow this far below the nose, or higher, is a raised arm.
    static let overheadElbowBelowNose = 0.3
    /// Hands behind head: elbows above the shoulder line.
    static let behindHeadElbowRise = 0.7
    /// Hands behind head: elbows out from the midline, in half shoulder widths (1 = over the shoulder).
    static let behindHeadElbowOut = 1.2
    /// Cross-body, in half shoulder widths across the midline (−1 the arm's own shoulder, 1 the
    /// opposite one): the named wrist 70% of the way from its shoulder to the opposite one; the other
    /// wrist label (Vision names a crossing hand by the side it's on) past the opposite shoulder at
    /// chest height, where a hand resting on its own side doesn't get (measured: the crossing hand
    /// reaches 3.2–3.3; a resting one 1.2, below the chest); or, without the named wrist, the named
    /// elbow at the middle (labels follow the side of the picture, and at rest it sits at −1.2).
    static let crossNamed = 0.4
    static let crossOther = 1.4
    static let crossElbow = -0.2
    static let stoodRise = 0.08

    public static func fit(_ id: MoveID, g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool,
                           context c: MoveContext = MoveContext()) -> MoveFit {
        switch id {
        case .standUp, .standAndReach: return standing(g: g, base: base, stood: stood, away: away)
        default: break
        }
        guard let g, let s = base.scale(g), s > 0 else { return none }
        switch id {
        case .neckTiltLeft: return neckTilt(g: g, lm: lm, base: base, left: true)
        case .neckTiltRight: return neckTilt(g: g, lm: lm, base: base, left: false)
        case .headTurnLeft: return headTurn(g: g, base: base, left: true)
        case .headTurnRight: return headTurn(g: g, base: base, left: false)
        case .shoulderShrugs: return reps(g: g, s: s, base: base, c: c, target: shrugRise, release: shrugRelease)
        case .shoulderRolls: return reps(g: g, s: s, base: base, c: c, target: rollRise, release: rollRelease)
        case .sideBendLeft: return sideBend(g: g, base: base, left: true)
        case .sideBendRight: return sideBend(g: g, base: base, left: false)
        case .handsBehindHead: return lm.map { handsBehindHead(g: g, s: s, lm: $0, base: base) } ?? none
        case .crossBodyLeft: return lm.map { crossBody(g: g, s: s, lm: $0, base: base, left: true) } ?? none
        case .crossBodyRight: return lm.map { crossBody(g: g, s: s, lm: $0, base: base, left: false) } ?? none
        case .reachOverhead: return lm.map { reachOverhead(g: g, s: s, lm: $0, base: base, c: c) } ?? none
        case .standUp, .standAndReach: return none
        }
    }

    private static let none = MoveFit(matched: false, progress: 0, released: false, hint: .comeIntoView)
    private static func clamp(_ x: Double) -> Double { min(1, max(0, x)) }

    /// A one-sided move toward `toward` (positive = the right way) against a full `target`.
    private static func oneSided(_ toward: Double, target: Double, on: Set<Landmarks.Joint>,
                                 further: MoveHint, otherWay: MoveHint) -> MoveFit {
        let need = lenient * target
        let ok = toward >= need
        let hint: MoveHint? = ok ? nil : toward <= -0.3 * target ? otherWay : further
        return MoveFit(matched: ok, progress: clamp(toward / need), onTarget: ok ? on : [], hint: hint)
    }

    // MARK: Head

    private static func neckTilt(g: Geometry, lm: Landmarks?, base: Baseline, left: Bool) -> MoveFit {
        let side = left ? 1.0 : -1.0
        let head: Set<Landmarks.Joint> = [.nose, .leftEar, .rightEar]
        // Face roll first: continuous and steady. On a big tilt the lower ear fades (0.05–0.23
        // confidence) and the ear line reads only about 0.65× the tilt.
        if let roll = g.roll {
            return oneSided((roll - (base.refs.roll ?? 0)) * rollSignLeft * side, target: tiltDegrees, on: head,
                            further: .tiltFurther, otherWay: .tiltOtherWay)
        }
        // No face: the ear line, measured like the shoulder line and against the calibrated shoulder line.
        if let lm, let tilt = earTilt(lm, aspect: g.aspect) {
            return oneSided((tilt - base.refs.tilt) * tiltSignLeft * side, target: tiltDegrees, on: head,
                            further: .tiltFurther, otherWay: .tiltOtherWay)
        }
        return none
    }

    /// Degrees, positive when the user's left ear is the lower one. nil unless both ears are seen.
    static func earTilt(_ lm: Landmarks, aspect: Double) -> Double? {
        let l = lm[.leftEar], r = lm[.rightEar]
        guard l.confidence >= Gates.vision.ear, r.confidence >= Gates.vision.ear else { return nil }
        let dx = (r.x - l.x) * aspect, dy = r.y - l.y
        guard hypot(dx, dy) > 0.01 else { return nil }
        var tilt = atan2(dy, dx) * 180 / Double.pi
        if tilt > 90 { tilt -= 180 }
        if tilt < -90 { tilt += 180 }
        return tilt
    }

    private static func headTurn(g: Geometry, base: Baseline, left: Bool) -> MoveFit {
        guard let yaw = g.yaw else { return none }
        return oneSided((yaw - (base.refs.yaw ?? 0)) * yawSignLeft * (left ? 1 : -1), target: turnDegrees,
                        on: [.nose, .leftEar, .rightEar], further: .turnFurther, otherWay: .turnOtherWay)
    }

    // MARK: Shoulders

    /// The nose's height above the shoulders, in scale units (ears if the nose isn't seen).
    /// Shrinks as the shoulders lift; leaning in or back doesn't change it.
    static func neckGap(_ g: Geometry, _ s: Double) -> Double? {
        guard let shY = g.shY, s > 0 else { return nil }
        return (g.noseY ?? g.earY[.both]).map { (shY - $0) / s }
    }

    private static func reps(g: Geometry, s: Double, base: Baseline, c: MoveContext, target: Double, release: Double) -> MoveFit {
        guard let shY = g.shY else { return none }
        // Both the shoulders' own lift and the neck shortening, whichever shows less: leaning back
        // lifts the shoulders without shortening the neck, and looking down shortens the neck without
        // lifting them. On stock footage either signal alone counted reps while someone sat still.
        var rise = ((c.restShY ?? base.refs.shY) - shY) / s
        if let gap = neckGap(g, s), let rest = c.restGap { rise = min(rise, rest - gap) }
        let need = lenient * target
        let up = rise >= need
        return MoveFit(matched: up, progress: clamp(rise / need), onTarget: up ? [.leftShoulder, .rightShoulder] : [],
                       released: rise < release, hint: up ? .shouldersDown : .shouldersHigher)
    }

    private static func sideBend(g: Geometry, base: Baseline, left: Bool) -> MoveFit {
        guard let tilt = g.tilt else { return none }
        return oneSided((tilt - base.refs.tilt) * tiltSignLeft * (left ? 1 : -1), target: sideBendDegrees,
                        on: [.leftShoulder, .rightShoulder], further: .leanFurther, otherWay: .leanOtherWay)
    }

    // MARK: Arms

    static func seen(_ lm: Landmarks, _ j: Landmarks.Joint, gate: Double = Gates.vision.joint) -> Landmarks.Point? {
        let p = lm[j]
        return p.confidence >= gate ? p : nil
    }

    /// An elbow or wrist, at the lower arm gate.
    static func arm(_ lm: Landmarks, _ j: Landmarks.Joint) -> Landmarks.Point? { seen(lm, j, gate: armGate) }

    /// The shoulder line's height. With arms raised or across Vision's shoulder confidence drops to
    /// 0.1–0.33, so without it: the nose's calibrated height above the shoulders, at today's scale.
    static func shoulderLine(_ g: Geometry, _ s: Double, _ base: Baseline) -> Double? {
        g.shY ?? g.noseY.map { $0 + (base.refs.headNose ?? 1.15) * s }
    }

    /// The body's midline and half the shoulder width, in image x. From both shoulders when they're
    /// clear; otherwise (an arm across or raised dims one, which also drifts toward the arm) from the
    /// face and the Baseline's proportions.
    static func midline(_ g: Geometry, _ s: Double, _ lm: Landmarks, _ base: Baseline) -> (mid: Double, half: Double)? {
        if let ls = seen(lm, .leftShoulder), let rs = seen(lm, .rightShoulder), abs(ls.x - rs.x) > 0.01 {
            return ((ls.x + rs.x) / 2, abs(ls.x - rs.x) / 2)
        }
        guard let fx = g.faceX.map({ $0 / g.aspect }) ?? seen(lm, .nose)?.x else { return nil }
        return (fx, s / (base.faceRatio ?? 0.57) / 2 / g.aspect)
    }

    /// Ear height, else nose height.
    private static func headY(_ g: Geometry) -> Double? {
        g.earY[.both] ?? g.earY.values.first ?? g.noseY
    }

    /// Wrists are usually hidden behind the head, so this reads the elbows: raised and wide. One
    /// elbow is often too dim to see (measured: 37–41% of frames); the other then speaks for both.
    private static func handsBehindHead(g: Geometry, s: Double, lm: Landmarks, base: Baseline) -> MoveFit {
        guard let shY = shoulderLine(g, s, base), let (mid, half) = midline(g, s, lm, base), half > 0.005 else { return none }
        var rise = 1.0, out = 1.0, elbows = 0
        for (e, dir) in [(Landmarks.Joint.leftElbow, 1.0), (.rightElbow, -1.0)] {
            guard let p = arm(lm, e) else { continue }
            elbows += 1
            rise = min(rise, clamp((shY - p.y) / s / (lenient * behindHeadElbowRise)))
            out = min(out, clamp((p.x - mid) * dir / half / (lenient * behindHeadElbowOut)))
        }
        if elbows == 0 { rise = 0; out = 0 }
        let p = min(rise, out), ok = p >= 1
        return MoveFit(matched: ok, progress: p, onTarget: ok ? [.leftElbow, .rightElbow] : [],
                       hint: ok ? nil : rise <= out ? .elbowsUp : .elbowsWider)
    }

    /// The named arm across the chest, read without trusting arm labels: Vision names a crossing hand
    /// by the side of the picture it's on (measured: right in only 28–36% of frames), and the arm
    /// across dims the opposite shoulder, so the midline comes from `midline`.
    private static func crossBody(g: Geometry, s: Double, lm: Landmarks, base: Baseline, left: Bool) -> MoveFit {
        let elbowJ: Landmarks.Joint = left ? .leftElbow : .rightElbow
        let wristJ: Landmarks.Joint = left ? .leftWrist : .rightWrist
        guard let shY = shoulderLine(g, s, base), let (mid, half) = midline(g, s, lm, base), half > 0.005 else { return none }
        let dir = left ? 1.0 : -1.0
        /// Half shoulder widths toward the opposite side: −1 at the arm's own shoulder, 1 at the other.
        func across(_ p: Landmarks.Point) -> Double { (mid - p.x) * dir / half }
        let top = (headY(g) ?? shY - s) - 0.3 * s, chest = shY + 0.8 * s, bottom = shY + 1.2 * s
        var wrist = 0.0, low = 0.0
        for w in [Landmarks.Joint.leftWrist, .rightWrist] {
            guard let p = arm(lm, w) else { continue }
            let a = across(p)
            if w == wristJ {
                let v = clamp((a + 1) / (crossNamed + 1))
                if p.y >= top && p.y <= bottom { wrist = max(wrist, v) } else if p.y > bottom { low = max(low, v) }
            } else if a >= crossOther && p.y >= top && p.y <= chest {
                wrist = 1
            }
        }
        var elbow = 0.0
        if arm(lm, wristJ) == nil, let e = arm(lm, elbowJ), e.y >= shY - 0.5 * s, e.y <= shY + 1.5 * s {
            elbow = clamp((across(e) + 1) / (crossElbow + 1))
        }
        let p = max(wrist, elbow), ok = p >= 1
        let hint: MoveHint? = ok ? nil : low >= 1 && low > p ? .armToChest : .armAcross
        return MoveFit(matched: ok, progress: p, onTarget: ok ? [wristJ, elbowJ] : [], hint: hint)
    }

    /// Both arms raised. A laptop camera loses raised hands off the top, so an arm counts by its
    /// wrist above the nose, its elbow near or above the nose, or by having gone up out of the picture.
    private static func reachOverhead(g: Geometry, s: Double, lm: Landmarks, base: Baseline, c: MoveContext) -> MoveFit {
        guard let nose = g.noseY ?? headY(g), let shY = shoulderLine(g, s, base) else { return none }
        let elbowNeed = max(0.4, (shY - nose) / s - overheadElbowBelowNose)
        var arms: [Double] = []
        var on: Set<Landmarks.Joint> = []
        for (w, e, out) in [(Landmarks.Joint.leftWrist, Landmarks.Joint.leftElbow, c.leftUpOut), (.rightWrist, .rightElbow, c.rightUpOut)] {
            var p = 0.0
            if let pw = arm(lm, w) {
                p = max(p, clamp((nose - pw.y) / s / (lenient * overheadWrist)))
                if p >= 1 { on.insert(w) }
            }
            if let pe = arm(lm, e) {
                let v = clamp((shY - pe.y) / s / elbowNeed)
                if v >= 1 { on.insert(e) }
                p = max(p, v)
            }
            if out && arm(lm, w) == nil && arm(lm, e) == nil { p = 1 }
            arms.append(p)
        }
        let p = arms.min() ?? 0, ok = p >= 1
        let hint: MoveHint? = ok ? nil : (arms.max() ?? 0) >= 1 ? .bothArms : .armsHigher
        return MoveFit(matched: ok, progress: p, onTarget: ok ? on : [], hint: hint)
    }

    // MARK: Standing

    private static func standing(g: Geometry?, base: Baseline, stood: Bool, away: Bool) -> MoveFit {
        if stood || away { return MoveFit(matched: true, progress: 1, onTarget: stood ? [.leftShoulder, .rightShoulder] : []) }
        guard let shY = g?.shY else { return MoveFit(matched: false, progress: 0, hint: .standUp) }
        return MoveFit(matched: false, progress: clamp((base.refs.shY - shY) / stoodRise), hint: .standUp)
    }
}

/// One move's check across frames: keeps the shoulders' resting level for reps and remembers
/// arms that went up out of the picture. A new judge per move (from its Watch phase).
public struct MoveJudge: Sendable, Equatable {
    public let id: MoveID
    /// Reps compare with the shoulders' lowest point over this many seconds.
    public static let restWindow = 3.0
    /// An arm that went up out of the picture counts as raised for this long unless seen again.
    public static let upOutFor = 15.0
    /// The shoulders unseen this long and the resting level starts over: whoever comes back may sit
    /// differently, and comparing across the gap counts phantom reps.
    public static let restGap = 0.5

    private struct Rest: Sendable, Equatable { var t: Double; var gap: Double?; var shY: Double }
    private struct Arm: Sendable, Equatable { var high = false; var seenAt = -Double.infinity }

    private var t = 0.0
    private var shouldersAt = -Double.infinity
    private var recent: [Rest] = []
    private var arms = [Arm(), Arm()]

    public init(_ id: MoveID) {
        self.id = id
    }

    public mutating func fit(g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool, dtSim: Double) -> MoveFit {
        t += dtSim
        var c = MoveContext()
        if let g, let s = base.scale(g), s > 0 {
            if let shY = g.shY {
                if t - shouldersAt > Self.restGap { recent.removeAll() }
                shouldersAt = t
                recent.append(Rest(t: t, gap: MoveCheck.neckGap(g, s), shY: shY))
                recent.removeAll { t - $0.t > Self.restWindow }
                c.restGap = recent.compactMap(\.gap).max()
                c.restShY = recent.map(\.shY).max()
            }
            if let lm, let shY = MoveCheck.shoulderLine(g, s, base) {
                for (i, js) in [[Landmarks.Joint.leftWrist, .leftElbow], [.rightWrist, .rightElbow]].enumerated() {
                    guard let top = js.compactMap({ MoveCheck.arm(lm, $0)?.y }).min() else { continue }
                    arms[i].high = top < shY - 0.5 * s || top < 0.12
                    arms[i].seenAt = t
                }
            }
        }
        func out(_ a: Arm) -> Bool { a.high && a.seenAt < t && t - a.seenAt <= Self.upOutFor }
        c.leftUpOut = out(arms[0])
        c.rightUpOut = out(arms[1])
        return MoveCheck.fit(id, g: g, lm: lm, base: base, stood: stood, away: away, context: c)
    }
}
