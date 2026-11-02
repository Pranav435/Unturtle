import SwiftUI
import UnturtleCore

/// Maps image-space points (normalised, top-left origin, the raw camera frame) onto the
/// mirror as shown: flipped horizontally, then aspect-filled into the view.
struct MirrorMapping {
    let size: CGSize
    let aspect: Double

    /// Points per image-height unit after aspect-fill; the image is `aspect × 1` units.
    private var scale: Double { max(size.width / aspect, size.height) }
    private var offset: CGPoint {
        CGPoint(x: (size.width - aspect * scale) / 2, y: (size.height - scale) / 2)
    }

    /// A normalised raw-frame point → view point. x is mirrored; the crop is applied.
    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: offset.x + (1 - x) * aspect * scale, y: offset.y + y * scale)
    }

    /// Points in the view for a length of `w` frame widths.
    func length(frameWidths w: Double) -> Double { w * aspect * scale }
}

/// Scratch state for the overlay's one-shot effects. A class so `onChange` can write it and the
/// draw closure can read it without touching view state.
final class GhostFX {
    var matched = false
    var matchedChange = Date.distantPast
    var onTarget = Set<Landmarks.Joint>()
    var ripples: [(joint: Landmarks.Joint, start: Date)] = []
    var movingFor: MoveID?
    var moving = Set<Landmarks.Joint>()
}

/// The Ghost guide: a soft, filled, translucent figure performing the move, anchored to the
/// user's live shoulders, plus the user's own pose as a subtle skeleton whose joints glow green
/// on target.
struct GhostOverlay: View {
    let model: AppModel
    let guided: GuidedBreak
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var clipStart = Date()
    @State private var fx = GhostFX()

    /// Used when no one is in view: centred, shoulders 28% of the frame wide.
    private static let defaultMid = CGPoint(x: 0.5, y: 0.58)
    private static let defaultWidth = 0.28

    // Body proportions, in shoulder widths.
    private static let limbThickness = 0.165
    private static let neckThickness = 0.2
    private static let headSize = CGSize(width: 0.40, height: 0.50)
    private static let torsoLength = 1.3
    private static let easeSeconds = 0.2
    private static let rippleSeconds = 0.55

    var body: some View {
        Group {
            if let move = guided.current {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                    let t = timeline.date.timeIntervalSince(clipStart)
                    Canvas { context, size in
                        draw(&context, size: size, move: move, t: t, now: timeline.date)
                    }
                }
                .id(move.id)
                .onChange(of: move.id, initial: true) { _, _ in clipStart = Date() }
            } else {
                Canvas { context, size in draw(&context, size: size, move: nil, t: 0, now: Date()) }
            }
        }
        .onChange(of: guided.fit?.matched ?? false) { _, matched in
            fx.matched = matched
            fx.matchedChange = Date()
        }
        .onChange(of: guided.fit?.onTarget ?? []) { old, new in
            for joint in new.subtracting(old) { fx.ripples.append((joint, Date())) }
            fx.onTarget = new
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Drawing

    private func draw(_ context: inout GraphicsContext, size: CGSize, move: Move?, t: Double, now: Date) {
        let map = MirrorMapping(size: size, aspect: model.frameAspect)
        let lm = model.landmarks

        // Anchor: the user's live shoulder midpoint and width, else a centred default.
        var mid = Self.defaultMid
        var width = Self.defaultWidth
        if let lm {
            let l = lm[.leftShoulder], r = lm[.rightShoulder]
            if l.confidence >= 0.3, r.confidence >= 0.3, abs(l.x - r.x) > 0.02 {
                mid = CGPoint(x: (l.x + r.x) / 2, y: (l.y + r.y) / 2)
                width = abs(l.x - r.x)
            }
        }
        let unit = map.length(frameWidths: width)   // view points per shoulder width
        let origin = map.point(x: mid.x, y: mid.y)

        // 0 = plain white, 1 = brand green; eases over 200 ms (instantly with Reduce Motion).
        let green: Double = {
            if reduceMotion { return fx.matched ? 1 : 0 }
            let k = min(1, max(0, now.timeIntervalSince(fx.matchedChange) / Self.easeSeconds))
            return fx.matched ? k : 1 - k
        }()

        if let move {
            let pose = reduceMotion ? move.ghost.target : move.ghost.pose(at: t)
            drawGhost(&context, pose: pose, origin: origin, unit: unit, green: green)
            drawPulses(&context, move: move, pose: pose, origin: origin, unit: unit, green: green, now: now)
        }
        if let lm { drawUser(&context, lm, map: map, now: now) }
    }

    /// Ghost x uses the same convention as `Landmarks` (raw image space); the mirror flips it.
    private func gp(_ v: SIMD2<Double>, _ origin: CGPoint, _ unit: Double) -> CGPoint {
        CGPoint(x: origin.x - v.x * unit, y: origin.y + v.y * unit)
    }

    private func circle(_ c: CGPoint, _ r: Double) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }

    private func capsule(_ a: CGPoint, _ b: CGPoint, _ thickness: Double) -> Path {
        var p = Path()
        p.move(to: a); p.addLine(to: b)
        return p.strokedPath(StrokeStyle(lineWidth: thickness, lineCap: .round, lineJoin: .round))
    }

    /// The figure as outlines: one for torso, neck and head, and one per arm. Arms are separate so
    /// an arm across the chest (Cross-body reach) reads in front of the torso instead of merging into it.
    private func figure(_ pose: GhostPose, origin: CGPoint, unit: Double) -> (body: Path, arms: [Path], top: CGFloat, bottom: CGFloat) {
        let n = GhostClip.neutral.joints
        func j(_ k: Landmarks.Joint) -> SIMD2<Double> { pose.joints[k] ?? n[k]! }
        func m(_ v: SIMD2<Double>) -> CGPoint { gp(v, origin, unit) }
        let sl = j(.leftShoulder), sr = j(.rightShoulder)
        let midY = (sl.y + sr.y) / 2

        // Torso: from the shoulder line down to about 1.3 shoulder widths, narrowing a little,
        // with a trapezius slope up to the neck. When the whole body rises (standing) the hips rise too.
        let rise = min(1, max(0, (-midY - 0.25) / 0.25))
        let by = Self.torsoLength + rise * rise * (3 - 2 * rise) * midY
        let out = SIMD2<Double>(sl.x - sr.x, sl.y - sr.y)
        let dir = out / max(0.001, (out.x * out.x + out.y * out.y).squareRoot())
        let tl = sl + dir * 0.05, tr = sr - dir * 0.05
        let neckL = SIMD2<Double>(0.13, midY - 0.3), neckR = SIMD2<Double>(-0.13, midY - 0.3)
        var p = Path()
        p.move(to: m(tl))
        p.addQuadCurve(to: m([0.37, by - 0.18]), control: m([0.47, by * 0.5]))
        p.addQuadCurve(to: m([0.19, by]), control: m([0.35, by]))
        p.addLine(to: m([-0.19, by]))
        p.addQuadCurve(to: m([-0.37, by - 0.18]), control: m([-0.35, by]))
        p.addQuadCurve(to: m(tr), control: m([-0.47, by * 0.5]))
        p.addQuadCurve(to: m(neckR), control: m(SIMD2((tr.x + neckR.x) / 2 + 0.04, (tr.y + neckR.y) / 2 - 0.04)))
        p.addLine(to: m(neckL))
        p.addQuadCurve(to: m(tl), control: m(SIMD2((tl.x + neckL.x) / 2 - 0.04, (tl.y + neckL.y) / 2 - 0.04)))
        p.closeSubpath()

        // Head: centred near ear height, rolled; yaw squashes the width.
        let headC: SIMD2<Double> = (j(.leftEar) + j(.rightEar)) / 2 + [0, 0.03]
        let hc = m(headC)
        let squash = max(0.35, cos(pose.headYaw * .pi / 180))
        let hw = unit * Self.headSize.width * squash, hh = unit * Self.headSize.height
        // Mirroring flips the sense of a roll.
        let place = CGAffineTransform(rotationAngle: -pose.headRoll * .pi / 180).concatenating(CGAffineTransform(translationX: hc.x, y: hc.y))
        var head = Path(ellipseIn: CGRect(x: -hw / 2, y: -hh / 2, width: hw, height: hh)).applying(place)
        // A small nose nub shows which way the head faces when it turns.
        head = head.union(circle(m(j(.nose) + [0, -0.03]), unit * 0.05))

        // Neck: from between the shoulders up into the head.
        p = p.union(capsule(m(SIMD2((sl.x + sr.x) / 2, midY - 0.1)), hc, unit * Self.neckThickness))
        p = p.union(head)

        // Arms and hands, each its own outline.
        let t = unit * Self.limbThickness
        let arms = [(Landmarks.Joint.leftShoulder, Landmarks.Joint.leftElbow, Landmarks.Joint.leftWrist),
                    (.rightShoulder, .rightElbow, .rightWrist)].map { s, e, w in
            capsule(m(j(s)), m(j(e)), t)
                .union(capsule(m(j(e)), m(j(w)), t * 0.92))
                .union(circle(m(j(w)), t * 0.62))
                .union(circle(m(j(s)), t * 0.78))
        }
        return (p, arms, hc.y - hh / 2, m([0, by]).y)
    }

    private func drawGhost(_ context: inout GraphicsContext, pose: GhostPose, origin: CGPoint, unit: Double, green: Double) {
        let f = figure(pose, origin: origin, unit: unit)
        let fill = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [.white.opacity(0.30), .white.opacity(0.20)]),
            startPoint: CGPoint(x: origin.x, y: f.top), endPoint: CGPoint(x: origin.x, y: f.bottom))

        // Body first, then each arm over it: soft fill, a glow (the outline stroked a few times,
        // wider and fainter each time: cheaper than a blur), then a brighter rim. White fades out as green fades in.
        for part in [f.body] + f.arms {
            context.fill(part, with: fill)
            func stroke(_ width: Double, _ opacity: Double) {
                let style = StrokeStyle(lineWidth: width, lineJoin: .round)
                if green < 1 { context.stroke(part, with: .color(.white.opacity(opacity * (1 - green))), style: style) }
                if green > 0 { context.stroke(part, with: .color(Theme.green.opacity(min(1, opacity * 1.4) * green)), style: style) }
            }
            stroke(unit * 0.16, 0.05)
            stroke(unit * 0.10, 0.08)
            stroke(unit * 0.055, 0.14)
            stroke(max(2, unit * 0.014), 0.8)
        }
    }

    /// Joints to point at: those the move checks once matched, else the limb that moves.
    private func targetJoints(_ move: Move) -> Set<Landmarks.Joint> {
        if fx.matched, !fx.onTarget.isEmpty { return fx.onTarget }
        if fx.movingFor != move.id {
            fx.movingFor = move.id
            let n = GhostClip.neutral, target = move.ghost.target
            var moving = Set<Landmarks.Joint>()
            for k in Landmarks.Joint.allCases {
                guard let a = n.joints[k], let b = target.joints[k] else { continue }
                if abs(a.x - b.x) + abs(a.y - b.y) > 0.2 { moving.insert(k) }
            }
            if abs(target.headRoll) > 5 || abs(target.headYaw) > 5 { moving.formUnion([.nose, .leftEar, .rightEar]) }
            fx.moving = moving
        }
        return fx.moving
    }

    /// A gentle pulse on the joints that matter. Reduce Motion: none; the figure just holds its target.
    private func drawPulses(_ context: inout GraphicsContext, move: Move, pose: GhostPose, origin: CGPoint, unit: Double,
                            green: Double, now: Date) {
        guard !reduceMotion else { return }
        let phase = (now.timeIntervalSinceReferenceDate * 0.9).truncatingRemainder(dividingBy: 1)
        let ease = 1 - pow(1 - phase, 2)
        let color = green > 0.5 ? Theme.green : Color.white
        var joints = targetJoints(move)
        // One pulse for the head, not three.
        if joints.contains(.leftEar) || joints.contains(.rightEar) { joints.subtract([.leftEar, .rightEar]); joints.insert(.nose) }
        for k in joints {
            guard let v = pose.joints[k] else { continue }
            let c = gp(v, origin, unit)
            context.stroke(circle(c, unit * (0.07 + 0.12 * ease)), with: .color(color.opacity(0.6 * (1 - phase))), lineWidth: 2)
            context.fill(circle(c, unit * 0.04), with: .color(color.opacity(0.7)))
        }
    }

    private func drawUser(_ context: inout GraphicsContext, _ lm: Landmarks, map: MirrorMapping, now: Date) {
        let onTarget = guided.fit?.onTarget ?? []
        func pt(_ j: Landmarks.Joint) -> CGPoint? {
            let p = lm[j]
            return p.confidence >= 0.3 ? map.point(x: p.x, y: p.y) : nil
        }
        // Skeleton: shoulders, elbows, wrists.
        var bones = Path()
        for (a, b) in [(Landmarks.Joint.leftShoulder, Landmarks.Joint.rightShoulder),
                       (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
                       (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist)] {
            guard let pa = pt(a), let pb = pt(b) else { continue }
            bones.move(to: pa); bones.addLine(to: pb)
        }
        context.stroke(bones, with: .color(.black.opacity(0.25)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        context.stroke(bones, with: .color(.white.opacity(0.6)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        // Dots: nose, ears and shoulders always; any other joint once it is on target.
        let always: Set<Landmarks.Joint> = [.nose, .leftEar, .rightEar, .leftShoulder, .rightShoulder]
        for joint in Landmarks.Joint.allCases where always.contains(joint) || onTarget.contains(joint) {
            guard let c = pt(joint) else { continue }
            if onTarget.contains(joint) {
                context.stroke(circle(c, 11), with: .color(Theme.green.opacity(0.35)), lineWidth: 4)
                context.fill(circle(c, 6), with: .color(Theme.green))
                context.stroke(circle(c, 6), with: .color(.white.opacity(0.9)), lineWidth: 1.5)
            } else {
                context.fill(circle(c, 4), with: .color(.white.opacity(0.9)))
            }
        }
        // A ring that expands and fades once when a joint first reaches its target.
        if !reduceMotion {
            fx.ripples.removeAll { now.timeIntervalSince($0.start) > Self.rippleSeconds }
            for r in fx.ripples {
                guard let c = pt(r.joint) else { continue }
                let k = min(1, max(0, now.timeIntervalSince(r.start) / Self.rippleSeconds))
                let e = 1 - pow(1 - k, 3)
                context.stroke(circle(c, 8 + 24 * e), with: .color(Theme.green.opacity(0.9 * (1 - k))), lineWidth: 2.5 * (1 - k) + 0.5)
            }
        }
    }
}
