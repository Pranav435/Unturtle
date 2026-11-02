import SwiftUI
import UnturtleCore

/// The Ghost's soft figure, drawn from a `GhostPose`: for the overlay on the mirror and for the
/// previews that show it on its own. Ghost x uses the `Landmarks` convention (raw image space);
/// `point` flips it, so the figure always reads as a mirror image (the user's left on the left).
enum GhostFigure {
    // Body proportions, in shoulder widths.
    static let limbThickness = 0.165
    static let neckThickness = 0.2
    static let headSize = CGSize(width: 0.40, height: 0.50)
    static let torsoLength = 1.3

    /// A ghost point (shoulder widths, origin at the shoulder midpoint) → view point, mirrored.
    static func point(_ v: SIMD2<Double>, _ origin: CGPoint, _ unit: Double) -> CGPoint {
        CGPoint(x: origin.x - v.x * unit, y: origin.y + v.y * unit)
    }

    static func circle(_ c: CGPoint, _ r: Double) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }

    static func capsule(_ a: CGPoint, _ b: CGPoint, _ thickness: Double) -> Path {
        var p = Path()
        p.move(to: a); p.addLine(to: b)
        return p.strokedPath(StrokeStyle(lineWidth: thickness, lineCap: .round, lineJoin: .round))
    }

    /// The figure as outlines: one for torso, neck and head, and one per arm. Arms are separate so
    /// an arm across the chest (Cross-body reach) reads in front of the torso instead of merging into it.
    static func figure(_ pose: GhostPose, origin: CGPoint, unit: Double) -> (body: Path, arms: [Path], top: CGFloat, bottom: CGFloat) {
        let n = GhostClip.neutral.joints
        func j(_ k: Landmarks.Joint) -> SIMD2<Double> { pose.joints[k] ?? n[k]! }
        func m(_ v: SIMD2<Double>) -> CGPoint { point(v, origin, unit) }
        let sl = j(.leftShoulder), sr = j(.rightShoulder)
        let midY = (sl.y + sr.y) / 2

        // Torso: from the shoulder line down to about 1.3 shoulder widths, narrowing a little,
        // with a trapezius slope up to the neck. When the whole body rises (standing) the hips rise too.
        let rise = min(1, max(0, (-midY - 0.25) / 0.25))
        let by = torsoLength + rise * rise * (3 - 2 * rise) * midY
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
        let hw = unit * headSize.width * squash, hh = unit * headSize.height
        // Mirroring flips the sense of a roll.
        let place = CGAffineTransform(rotationAngle: -pose.headRoll * .pi / 180).concatenating(CGAffineTransform(translationX: hc.x, y: hc.y))
        var head = Path(ellipseIn: CGRect(x: -hw / 2, y: -hh / 2, width: hw, height: hh)).applying(place)
        // A small nose nub shows which way the head faces when it turns.
        head = head.union(circle(m(j(.nose) + [0, -0.03]), unit * 0.05))

        // Neck: from between the shoulders up into the head.
        p = p.union(capsule(m(SIMD2((sl.x + sr.x) / 2, midY - 0.1)), hc, unit * neckThickness))
        p = p.union(head)

        // Arms and hands, each its own outline.
        let t = unit * limbThickness
        let arms = [(Landmarks.Joint.leftShoulder, Landmarks.Joint.leftElbow, Landmarks.Joint.leftWrist),
                    (.rightShoulder, .rightElbow, .rightWrist)].map { s, e, w in
            capsule(m(j(s)), m(j(e)), t)
                .union(capsule(m(j(e)), m(j(w)), t * 0.92))
                .union(circle(m(j(w)), t * 0.62))
                .union(circle(m(j(s)), t * 0.78))
        }
        return (p, arms, hc.y - hh / 2, m([0, by]).y)
    }

    /// Body first, then each arm over it: soft fill, a glow (the outline stroked a few times,
    /// wider and fainter each time: cheaper than a blur), then a brighter rim. White fades out as
    /// `green` (0…1) fades in.
    static func draw(_ context: inout GraphicsContext, pose: GhostPose, origin: CGPoint, unit: Double, green: Double,
                     fillOpacity: Double = 1) {
        let f = figure(pose, origin: origin, unit: unit)
        let fill = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [.white.opacity(0.30 * fillOpacity), .white.opacity(0.20 * fillOpacity)]),
            startPoint: CGPoint(x: origin.x, y: f.top), endPoint: CGPoint(x: origin.x, y: f.bottom))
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

    /// Every pose of `clip` fits in this box (shoulder widths, ghost frame), glow included.
    static func bounds(of clip: GhostClip) -> CGRect {
        var minX = -0.5, maxX = 0.5, minY = -0.72, maxY = torsoLength
        for pose in clip.keys.map(\.pose) + [GhostClip.neutral] {
            for v in pose.joints.values {
                minX = min(minX, v.x); maxX = max(maxX, v.x)
                minY = min(minY, v.y); maxY = max(maxY, v.y)
            }
        }
        // The head reaches about 0.22 above the ears; limbs, hands and the glow about 0.2 past their joints.
        minX -= 0.24; maxX += 0.24; minY -= 0.34; maxY += 0.2
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}

/// The Ghost on its own, fitted to its frame and centred: the Watch preview (looping the whole
/// move) and the Up next card (the held pose). Reduce Motion, or `animate: false`, shows the held
/// pose without moving.
struct GhostPreview: View {
    let move: Move
    var animate = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var clipStart = Date()

    var body: some View {
        Group {
            if animate && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                    let t = timeline.date.timeIntervalSince(clipStart)
                    Canvas { context, size in draw(&context, size: size, pose: move.ghost.pose(at: t)) }
                }
            } else {
                Canvas { context, size in draw(&context, size: size, pose: move.ghost.target) }
            }
        }
        .onChange(of: move.id, initial: true) { _, _ in clipStart = Date() }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize, pose: GhostPose) {
        let box = GhostFigure.bounds(of: move.ghost)
        let unit = min(size.width / box.width, size.height / box.height)
        // Box centre → view centre; `point` flips x, hence + midX.
        let origin = CGPoint(x: size.width / 2 + box.midX * unit, y: size.height / 2 - box.midY * unit)
        GhostFigure.draw(&context, pose: pose, origin: origin, unit: unit, green: 0, fillOpacity: 1.3)
    }
}
