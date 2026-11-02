import Foundation

// Phase 3 (DECISIONS 37): does this smoothed frame match the move? Relative to the user's
// Baseline and scale (face height, else shoulder width × faceRatio). The thresholds are
// starting values from docs/phase3-design.md, to be tuned on a real camera.
//
// Layout assumed throughout: the camera image is NOT mirrored here, so the user's own left
// appears at larger x (Vision's `leftShoulder` is the subject's left). The App mirrors only
// what it draws.

public struct MoveFit: Sendable, Equatable {
    public var matched: Bool
    /// 0…1 toward the target, for the hold ring's colour.
    public var progress: Double
    /// Joints drawn green.
    public var onTarget: Set<Landmarks.Joint>
    /// For rep moves: back at rest (shoulders under 0.1 face heights up), so an up-then-down
    /// counts one rep. Meaningless for holds.
    public var released: Bool

    public init(matched: Bool, progress: Double, onTarget: Set<Landmarks.Joint> = [], released: Bool = true) {
        self.matched = matched; self.progress = progress; self.onTarget = onTarget; self.released = released
    }
}

public enum MoveCheck {
    /// ASSUMPTION (not yet confirmed on a camera): Vision reports `roll` positive for a
    /// counter-clockwise tilt in the unmirrored image, which is a tilt toward the user's RIGHT.
    /// So tilting toward the user's left gives a negative roll: sign −1.
    public static let rollSignLeft = -1.0
    /// ASSUMPTION: turning the head toward the user's left lowers Vision's `yaw`: sign −1.
    public static let yawSignLeft = -1.0
    /// Derived from the unmirrored layout (left shoulder at larger x): `Geometry.tilt` is
    /// positive when the user's left shoulder is the lower one.
    public static let tiltSignLeft = 1.0

    // Thresholds.
    static let tiltRoll = 15.0
    static let tiltEarFaceHeights = 0.25
    static let turnYaw = 30.0
    static let shrugUp = 0.25
    static let shrugDown = 0.1
    static let wristEarBand = 0.6
    static let overheadFaceHeights = 0.5
    static let sideBendTilt = 10.0
    static let stoodRise = 0.08

    public static func fit(_ id: MoveID, g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool) -> MoveFit {
        switch id {
        case .standUp, .standAndReach: return standing(g: g, base: base, stood: stood, away: away)
        default: break
        }
        guard let g, let s = base.scale(g), s > 0 else { return none }
        switch id {
        case .neckTiltLeft: return neckTilt(g: g, s: s, base: base, left: true)
        case .neckTiltRight: return neckTilt(g: g, s: s, base: base, left: false)
        case .headTurnLeft: return headTurn(g: g, base: base, left: true)
        case .headTurnRight: return headTurn(g: g, base: base, left: false)
        case .shoulderShrugs, .shoulderRolls: return shrug(g: g, s: s, base: base)
        case .sideBendLeft: return sideBend(g: g, base: base, left: true)
        case .sideBendRight: return sideBend(g: g, base: base, left: false)
        case .handsBehindHead: return lm.map { handsBehindHead(g: g, s: s, lm: $0) } ?? none
        case .crossBodyLeft: return lm.map { crossBody(g: g, s: s, lm: $0, left: true) } ?? none
        case .crossBodyRight: return lm.map { crossBody(g: g, s: s, lm: $0, left: false) } ?? none
        case .reachOverhead: return lm.map { reachOverhead(g: g, s: s, lm: $0) } ?? none
        case .standUp, .standAndReach: return none
        }
    }

    private static let none = MoveFit(matched: false, progress: 0, released: false)
    private static func clamp(_ x: Double) -> Double { min(1, max(0, x)) }

    // MARK: Head

    private static func neckTilt(g: Geometry, s: Double, base: Baseline, left: Bool) -> MoveFit {
        let side = left ? 1.0 : -1.0
        if let roll = g.roll {
            let toward = (roll - (base.refs.roll ?? 0)) * rollSignLeft * side
            let ok = toward >= tiltRoll
            return MoveFit(matched: ok, progress: clamp(toward / tiltRoll), onTarget: ok ? [.nose, .leftEar, .rightEar] : [])
        }
        // Fallback: the ear on that side is lower than the other.
        if let l = g.earY[.left], let r = g.earY[.right] {
            let lower = (left ? l - r : r - l) / s
            let ok = lower >= tiltEarFaceHeights
            return MoveFit(matched: ok, progress: clamp(lower / tiltEarFaceHeights), onTarget: ok ? [.leftEar, .rightEar] : [])
        }
        return none
    }

    private static func headTurn(g: Geometry, base: Baseline, left: Bool) -> MoveFit {
        guard let yaw = g.yaw else { return none }
        let toward = (yaw - (base.refs.yaw ?? 0)) * yawSignLeft * (left ? 1 : -1)
        let ok = toward >= turnYaw
        return MoveFit(matched: ok, progress: clamp(toward / turnYaw), onTarget: ok ? [.nose, .leftEar, .rightEar] : [])
    }

    // MARK: Shoulders

    private static func shrug(g: Geometry, s: Double, base: Baseline) -> MoveFit {
        guard let shY = g.shY else { return none }
        let rise = (base.refs.shY - shY) / s
        let up = rise >= shrugUp
        return MoveFit(matched: up, progress: clamp(rise / shrugUp), onTarget: up ? [.leftShoulder, .rightShoulder] : [], released: rise < shrugDown)
    }

    private static func sideBend(g: Geometry, base: Baseline, left: Bool) -> MoveFit {
        guard let tilt = g.tilt else { return none }
        let toward = (tilt - base.refs.tilt) * tiltSignLeft * (left ? 1 : -1)
        let ok = toward >= sideBendTilt
        return MoveFit(matched: ok, progress: clamp(toward / sideBendTilt), onTarget: ok ? [.leftShoulder, .rightShoulder] : [])
    }

    // MARK: Arms

    private static func seen(_ lm: Landmarks, _ j: Landmarks.Joint) -> Landmarks.Point? {
        let p = lm[j]
        return p.confidence >= Gates.vision.joint ? p : nil
    }

    /// Ear height, else nose height.
    private static func headY(_ g: Geometry) -> Double? {
        g.earY[.both] ?? g.earY.values.first ?? g.noseY
    }

    private static func handsBehindHead(g: Geometry, s: Double, lm: Landmarks) -> MoveFit {
        guard let lw = seen(lm, .leftWrist), let rw = seen(lm, .rightWrist), let shY = g.shY, let head = headY(g) else { return none }
        var scores: [Double] = []
        for w in [lw, rw] {
            scores.append(clamp((shY - w.y) / (0.2 * s) + 0.5))                            // above the shoulders
            scores.append(clamp(1 - (abs(w.y - head) / s - wristEarBand) / wristEarBand))  // near ear height
        }
        // Elbows outside the shoulders, when seen (normalised x; the user's left is at larger x).
        if let ls = seen(lm, .leftShoulder), let rs = seen(lm, .rightShoulder) {
            let span = abs(ls.x - rs.x)
            if span > 0.01 {
                if let le = seen(lm, .leftElbow) { scores.append(clamp(1 + (le.x - ls.x) / (0.1 * span))) }
                if let re = seen(lm, .rightElbow) { scores.append(clamp(1 + (rs.x - re.x) / (0.1 * span))) }
            }
        }
        let p = scores.min() ?? 0
        let ok = p >= 1
        return MoveFit(matched: ok, progress: p, onTarget: ok ? [.leftWrist, .rightWrist, .leftElbow, .rightElbow] : [])
    }

    private static func crossBody(g: Geometry, s: Double, lm: Landmarks, left: Bool) -> MoveFit {
        let wristJ: Landmarks.Joint = left ? .leftWrist : .rightWrist
        let elbowJ: Landmarks.Joint = left ? .leftElbow : .rightElbow
        let ownJ: Landmarks.Joint = left ? .leftShoulder : .rightShoulder
        let oppJ: Landmarks.Joint = left ? .rightShoulder : .leftShoulder
        guard let w = seen(lm, wristJ), let own = seen(lm, ownJ), let opp = seen(lm, oppJ), let shY = g.shY, let head = headY(g) else { return none }
        let span = own.x - opp.x                      // from this shoulder to the other; the sign says which way
        guard abs(span) > 0.01 else { return none }
        let travel = (own.x - w.x) / span             // 1 = at the opposite shoulder
        let lo = head, hi = max(seen(lm, elbowJ)?.y ?? (shY + s), shY + 0.2 * s)
        let inBand = w.y >= lo && w.y <= hi
        let ok = travel >= 1 && inBand
        let p = ok ? 1 : min(clamp(travel), 0.95) * (inBand ? 1 : 0.5)
        return MoveFit(matched: ok, progress: p, onTarget: ok ? [wristJ] : [])
    }

    private static func reachOverhead(g: Geometry, s: Double, lm: Landmarks) -> MoveFit {
        guard let nose = g.noseY else { return none }
        var scores: [Double] = []
        var on: Set<Landmarks.Joint> = []
        for (wj, ej) in [(Landmarks.Joint.leftWrist, Landmarks.Joint.leftElbow), (.rightWrist, .rightElbow)] {
            if let w = seen(lm, wj) {
                let above = (nose - w.y) / s
                scores.append(clamp(above / overheadFaceHeights))
                if above >= overheadFaceHeights { on.insert(wj) }
            } else if let e = seen(lm, ej) {
                // Wrist out of frame above the face: the elbow above the nose stands in.
                let above = (nose - e.y) / s
                scores.append(above >= 0 ? 1 : clamp(1 + above) * 0.9)
                if above >= 0 { on.insert(ej) }
            } else {
                return none
            }
        }
        let p = scores.min() ?? 0
        return MoveFit(matched: p >= 1, progress: p, onTarget: p >= 1 ? on : [])
    }

    // MARK: Standing

    private static func standing(g: Geometry?, base: Baseline, stood: Bool, away: Bool) -> MoveFit {
        if stood || away { return MoveFit(matched: true, progress: 1, onTarget: stood ? [.leftShoulder, .rightShoulder] : []) }
        guard let shY = g?.shY else { return MoveFit(matched: false, progress: 0) }
        return MoveFit(matched: false, progress: clamp((base.refs.shY - shY) / stoodRise))
    }
}
