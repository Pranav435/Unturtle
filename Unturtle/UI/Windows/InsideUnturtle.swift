import SwiftUI
import UnturtleCore

/// Camera preview with the skeleton and baseline ghost drawn on top (main.js drawCam).
struct InsideCameraOverlay: View {
    let model: AppModel

    private static let bones: [(Landmarks.Joint, Landmarks.Joint)] = [
        (.leftEar, .nose), (.rightEar, .nose), (.leftShoulder, .rightShoulder),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
    ]
    private static let dots: [Landmarks.Joint] = [.nose, .leftEar, .rightEar, .leftShoulder, .rightShoulder]

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CameraPreviewView(model: model)
            Canvas { ctx, size in draw(&ctx, size) }
                .allowsHitTesting(false)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.cameraLabel)
                if model.demo {
                    if !model.cameraLabel.contains("Pexels") { Text(Copy.stockClip) }
                    Text(model.timingLabel)
                }
            }
            .font(Theme.mono(10.5, .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Color.black.opacity(0.62), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cameraAccessibilityLabel)
        .accessibilityValue(sharedDriftDescription(model))
    }

    private var cameraAccessibilityLabel: String {
        var parts = ["Camera preview", model.cameraLabel]
        if model.demo && !model.cameraLabel.contains("Pexels") { parts.append(Copy.stockClip) }
        return parts.joined(separator: ", ")
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize) {
        guard let lm = model.landmarks, model.isLive else { return }
        let vw = model.frameAspect, vh = 1.0
        let s = max(size.width / vw, size.height / vh)
        let ox = (size.width - vw * s) / 2, oy = (size.height - vh * s) / 2
        func P(_ j: Landmarks.Joint) -> CGPoint { CGPoint(x: ox + lm[j].x * vw * s, y: oy + lm[j].y * vh * s) }
        func ok(_ j: Landmarks.Joint) -> Bool { lm[j].confidence >= 0.3 }
        let col = model.detectorState == .drift ? Theme.coral : Theme.skin

        for (a, b) in Self.bones where ok(a) && ok(b) {
            var p = Path(); p.move(to: P(a)); p.addLine(to: P(b))
            ctx.stroke(p, with: .color(col), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }
        for j in Self.dots where ok(j) {
            let c = P(j)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10)), with: .color(col))
        }
        // Baseline ghost: where the nose sat over the shoulders during calibration ("yours") vs now.
        // headNose is in scale units (face heights) above the shoulders, so in view points it is
        // headNose × scale × (frame height in points), measured up from today's shoulders.
        guard let geo = model.geometry, let b = model.baseline, let ref = b.refs.headNose, let scale = b.scale(geo),
              ok(.leftShoulder), ok(.rightShoulder), ok(.nose) else { return }
        let l = P(.leftShoulder), r = P(.rightShoulder)
        let midY = (l.y + r.y) / 2
        func clampY(_ y: CGFloat) -> CGFloat { min(max(y, 6), size.height - 6) }
        let yBase = clampY(midY - ref * scale * vh * s), yNow = clampY(P(.nose).y)
        // Only joints Vision actually found (a missing joint sits at x 0, y 1).
        let xs = [Landmarks.Joint.leftEar, .rightEar, .nose].filter(ok).map { P($0).x }
        guard let xmax = xs.max() else { return }
        let x = min(xmax + 26, size.width - 130)
        var g = Path(); g.move(to: CGPoint(x: x, y: yBase)); g.addLine(to: CGPoint(x: x + 60, y: yBase))
        ctx.stroke(g, with: .color(.white), style: StrokeStyle(lineWidth: 2.5, dash: [6, 5]))
        var n = Path(); n.move(to: CGPoint(x: x, y: yNow)); n.addLine(to: CGPoint(x: x + 60, y: yNow))
        ctx.stroke(n, with: .color(col), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        let font = Font.system(size: 12, weight: .semibold, design: .monospaced)
        // Keep the two labels apart when the lines nearly meet.
        // Keep the two labels apart when the lines nearly meet, on whichever side has room.
        let apart: CGFloat = 15, gap = yNow - yBase
        var yLabelNow = yNow
        if abs(gap) < apart {
            let up = yBase - apart, down = yBase + apart
            yLabelNow = (gap < 0 && up >= 6) || down > size.height - 6 ? up : down
        }
        ctx.draw(Text("yours").font(font).foregroundStyle(.white), at: CGPoint(x: x + 66, y: yBase), anchor: .leading)
        ctx.draw(Text("now").font(font).foregroundStyle(col), at: CGPoint(x: x + 66, y: yLabelNow), anchor: .leading)
    }
}

/// The furthest Posture over the last 240 samples, in Line units: 0…2, with the Line (1) and
/// the All-clear line (½).
struct InsideSparkline: View {
    let model: AppModel
    @Environment(\.colorScheme) private var scheme
    private let lo = -0.1, hi = 2.0

    var body: some View {
        Canvas { ctx, size in
            let W = size.width, H = size.height
            func y(_ v: Double) -> CGFloat { H - CGFloat((min(hi, max(lo, v)) - lo) / (hi - lo)) * H }
            func hline(_ v: Double, _ c: Color) {
                var p = Path(); p.move(to: CGPoint(x: 0, y: y(v))); p.addLine(to: CGPoint(x: W, y: y(v)))
                ctx.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }
            hline(1, Theme.coralInk)
            hline(0.5, scheme == .dark ? Theme.skin : Theme.shell)
            let h = model.sparkline
            guard h.count >= 2 else { return }
            var path = Path()
            var pen = false
            for (i, v) in h.enumerated() {
                guard let v else { pen = false; continue }
                let pt = CGPoint(x: W - CGFloat(h.count - 1 - i) * (W / 240), y: y(v))
                if pen { path.addLine(to: pt) } else { path.move(to: pt); pen = true }
            }
            ctx.stroke(path, with: .color(Theme.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        .background(Theme.paper2, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Furthest posture over the last 20 seconds")
        .accessibilityValue(sharedDriftDescription(model))
    }
}

/// The right column: what Unturtle is thinking (decision 4).
struct InsideUnturtleColumn: View {
    let model: AppModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.l) {
                InsideCameraOverlay(model: model)
                    .frame(maxWidth: .infinity)
                    .frame(height: 216)

                VStack(alignment: .leading, spacing: Theme.s) {
                    label(Copy.insideHeading)
                    SharedDriftReadout(model: model, size: 32)
                    InsideSparkline(model: model).frame(height: 84)
                    HStack(spacing: Theme.l) {
                        legendLine("your line", Theme.coralInk)
                        legendLine("all-clear, half", scheme == .dark ? Theme.skin : Theme.shell)
                        Spacer(minLength: 0)
                        Text("confidence \(model.confidence.formatted(.number.precision(.fractionLength(2))))")
                    }
                    .font(Theme.mono(11)).foregroundStyle(Theme.muted)
                }

                VStack(alignment: .leading, spacing: Theme.s) {
                    label(Copy.ladderHeading)
                    HStack(spacing: 6) {
                        ForEach(0..<5, id: \.self) { l in ladderCell(l) }
                    }
                    .accessibilityElement(children: .contain)
                }

                VStack(alignment: .leading, spacing: Theme.s) {
                    HStack(spacing: 4) {
                        label(Copy.logHeading)
                        Text("· \(Copy.logSubheading)").font(Theme.body(12)).foregroundStyle(Theme.muted)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(model.log.suffix(5).reversed().enumerated()), id: \.offset) { _, e in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(model.label(e.now)).foregroundStyle(Theme.muted)
                                Text(e.text).fontWeight(e.hi ? .bold : .regular)
                                    .foregroundStyle(e.hi ? Theme.ink : Theme.ink.opacity(0.8))
                            }
                            .font(Theme.mono(11.5))
                            .accessibilityElement(children: .combine)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: Theme.m) {
                        Text("On-device").foregroundStyle(Theme.skin).fontWeight(.bold).textCase(.uppercase)
                        Text("frames read \(model.framesRead.formatted())")
                        Text("frames saved \(PrivacyMeter.framesSaved)")
                    }
                    HStack(spacing: Theme.m) {
                        Text(PrivacyMeter.networkLabel)
                        Text(PrivacyMeter.landmarksKept)
                    }
                    Text("avg inference \(model.inferenceMs.formatted(.number.precision(.fractionLength(1)))) ms")
                }
                .font(Theme.mono(11))
                .foregroundStyle(Color(white: 0.82))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.m).padding(.vertical, 10)
                .background(Color(red: 0.11, green: 0.14, blue: 0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityElement(children: .combine)
            }
            .padding(Theme.panelInset)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.paper)
    }

    private func label(_ s: String) -> some View {
        Text(s).font(Theme.mono(11, .bold)).foregroundStyle(Theme.muted).textCase(.uppercase)
    }

    private func legendLine(_ s: String, _ c: Color) -> some View {
        HStack(spacing: 5) {
            Rectangle().fill(c).frame(width: 16, height: 2)
            Text(s)
        }
    }

    private func ladderCell(_ l: Int) -> some View {
        let on = model.level == l
        let calm = l == 0 || l == 4
        let fill: Color = on ? (calm ? Theme.green : Theme.coralInk) : Theme.paper2
        return VStack(alignment: .leading, spacing: 2) {
            Text("\(l)").font(Theme.mono(16, .bold))
            Text(Copy.ladder[l]).font(Theme.medium(11.5)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(on ? Color.white : Theme.muted)
        .padding(.horizontal, 8).padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
        .background(fill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(l), \(Copy.ladder[l])")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
