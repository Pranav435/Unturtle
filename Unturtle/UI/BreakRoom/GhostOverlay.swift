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

/// The Ghost guide: translucent limbs performing the move, anchored to the user's live
/// shoulders, plus the user's own joints as dots (green when on target).
struct GhostOverlay: View {
    let model: AppModel
    let guided: GuidedBreak
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var clipStart = Date()

    /// Used when no one is in view: centred, shoulders 28% of the frame wide.
    private static let defaultMid = CGPoint(x: 0.5, y: 0.58)
    private static let defaultWidth = 0.28

    private static let limbs: [(Landmarks.Joint, Landmarks.Joint)] = [
        (.leftShoulder, .rightShoulder),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
    ]

    var body: some View {
        Group {
            if let move = guided.current {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                    let t = timeline.date.timeIntervalSince(clipStart)
                    Canvas { context, size in
                        draw(&context, size: size, move: move, t: t)
                    }
                }
                .id(move.id)
                .onChange(of: move.id, initial: true) { _, _ in clipStart = Date() }
            } else {
                Canvas { context, size in draw(&context, size: size, move: nil, t: 0) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Drawing

    private func draw(_ context: inout GraphicsContext, size: CGSize, move: Move?, t: Double) {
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

        if let move {
            let pose = reduceMotion ? Self.target(of: move.ghost) : move.ghost.pose(at: t)
            drawGhost(&context, pose: pose, origin: origin, unit: unit)
        }
        if let lm { drawUser(&context, lm, map: map) }
    }

    /// Ghost x uses the same convention as `Landmarks` (raw image space); the mirror flips it.
    private func ghostPoint(_ v: SIMD2<Double>, origin: CGPoint, unit: Double) -> CGPoint {
        CGPoint(x: origin.x - v.x * unit, y: origin.y + v.y * unit)
    }

    private func drawGhost(_ context: inout GraphicsContext, pose: GhostPose, origin: CGPoint, unit: Double) {
        var path = Path()
        for (a, b) in Self.limbs {
            guard let pa = pose.joints[a], let pb = pose.joints[b] else { continue }
            path.move(to: ghostPoint(pa, origin: origin, unit: unit))
            path.addLine(to: ghostPoint(pb, origin: origin, unit: unit))
        }
        // Head: between the ears, else at the nose.
        var head: Path?
        let headCentre: SIMD2<Double>?
        if let le = pose.joints[.leftEar], let re = pose.joints[.rightEar] {
            headCentre = (le + re) / 2
        } else {
            headCentre = pose.joints[.nose]
        }
        if let c = headCentre {
            let centre = ghostPoint(c, origin: origin, unit: unit)
            let yawSquash = max(0.35, cos(pose.headYaw * .pi / 180))
            let w = unit * 0.5 * yawSquash, h = unit * 0.66
            var p = Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            // Mirroring flips the sense of a roll.
            p = p.applying(CGAffineTransform(rotationAngle: -pose.headRoll * .pi / 180))
                .applying(CGAffineTransform(translationX: centre.x, y: centre.y))
            head = p
        }

        let style = StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
        let ink = Color.white.opacity(0.62)
        var glow = context
        glow.addFilter(.blur(radius: 8))
        glow.stroke(path, with: .color(.white.opacity(0.5)), style: style)
        if let head { glow.stroke(head, with: .color(.white.opacity(0.5)), style: style) }
        context.stroke(path, with: .color(ink), style: style)
        if let head { context.stroke(head, with: .color(ink), style: style) }
    }

    private func drawUser(_ context: inout GraphicsContext, _ lm: Landmarks, map: MirrorMapping) {
        let onTarget = guided.fit?.onTarget ?? []
        for joint in Landmarks.Joint.allCases {
            let p = lm[joint]
            guard p.confidence >= 0.3 else { continue }
            let c = map.point(x: p.x, y: p.y)
            let hit = onTarget.contains(joint)
            let r: CGFloat = hit ? 8 : 6
            let rect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(hit ? Theme.green : .white.opacity(0.85)))
            context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 2)
        }
    }

    /// The pose furthest from the clip's first key: the position the move asks for.
    static func target(of clip: GhostClip) -> GhostPose {
        guard let first = clip.keys.first else { return GhostClip.neutral }
        func distance(_ p: GhostPose) -> Double {
            var d = abs(p.headRoll - first.pose.headRoll) / 30 + abs(p.headYaw - first.pose.headYaw) / 30
            for (joint, v) in p.joints {
                let o = first.pose.joints[joint] ?? v
                d += hypot(v.x - o.x, v.y - o.y)
            }
            return d
        }
        return clip.keys.max { distance($0.pose) < distance($1.pose) }?.pose ?? first.pose
    }
}
