import SwiftUI
import UnturtleCore

/// Each Calibration step's title and instruction, a live "what I see" diagram, the progress and
/// status line, and the step's buttons (DECISIONS 23, 55, 56). Return is always the step's way on.
struct CalibrationWindow: View {
    let model: AppModel

    private var step: BaselineCalibrator.Step { model.calibrationStep }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            Text(Copy.calibrationTitle(step, rebaseline: model.rebaselining)).font(Theme.title(22))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(Copy.calibrationBody(step, rebaseline: model.rebaselining, seen: model.slouchSeen)).font(Theme.body(14))
                .fixedSize(horizontal: false, vertical: true)

            if step != .done {
                FramingDiagram(model: model)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.xs)
            }

            SharedCalibrationProgress(model: model)

            if step == .done, let hint = model.setupHint {
                VStack(alignment: .leading, spacing: 4) {
                    Label(Copy.setupHintHeading, systemImage: "lightbulb").font(Theme.heading(13))
                    Text(Copy.setupHint(hint)).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(Theme.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.separator))
                .accessibilityElement(children: .combine)

                HStack {
                    Spacer()
                    Button(Copy.setupHintOK) { model.dismissSetupHint() }
                        .a11yTitle(Copy.setupHintOK)
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(PrimaryButtonStyle())
                }
            } else {
                buttons
            }
        }
        .padding(Theme.xl + 4)
        .frame(width: 460, alignment: .leading)
        .background(Theme.windowBackground)
    }

    @ViewBuilder private var buttons: some View {
        switch step {
        case .slouchUnclear:
            HStack(spacing: Theme.s) {
                if model.canKeepOldBaseline { keepOldBaseline(quiet: true) }
                Spacer()
                Button(Copy.useStandardLines) { model.useStandardLines() }
                    .a11yTitle(Copy.useStandardLines)
                    .buttonStyle(SharedControlStyle())
                tryAgain
            }
        case .failed:
            HStack(spacing: Theme.s) {
                Spacer()
                if model.canKeepOldBaseline { keepOldBaseline(quiet: false) }
                tryAgain
            }
        case .framing, .comfortable, .getReady, .slouch:
            // Recalibrate or Re-baseline can still be called off while it runs.
            if model.canKeepOldBaseline {
                HStack {
                    Spacer()
                    keepOldBaseline(quiet: true)
                }
            }
        case .done:
            EmptyView()
        }
    }

    private var tryAgain: some View {
        Button(Copy.tryAgain) { model.calibrationTryAgain() }
            .a11yTitle(Copy.tryAgain)
            .keyboardShortcut(.defaultAction)
            .buttonStyle(PrimaryButtonStyle())
    }

    @ViewBuilder private func keepOldBaseline(quiet: Bool) -> some View {
        let button = Button(Copy.keepOldBaseline) { model.keepOldBaseline() }.a11yTitle(Copy.keepOldBaseline)
        if quiet { button.buttonStyle(QuietButtonStyle()) } else { button.buttonStyle(SharedControlStyle()) }
    }
}

/// "What I see": the tracked nose, ears and shoulders as dots and the face as a rounded box,
/// mirrored so it matches the user's view of themselves, inside a frame at the camera's aspect,
/// over a faint guide of where the head and shoulders should sit. Green while the frame counts,
/// amber while it doesn't. Drawn from joint positions only: the camera image never appears
/// outside the Break room. Hidden from VoiceOver; the status line says the same in words.
private struct FramingDiagram: View {
    let model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let width: CGFloat = 260
    /// The guide, in frame heights: face centre and height, shoulder line and width. Well inside
    /// every `FramingIssue` limit (centred, face under `closeFaceH`, shoulders above the bottom).
    private static let guideFaceY = 0.36, guideFaceH = 0.26, guideShoulderY = 0.76, guideShoulderW = 0.56

    var body: some View {
        // Read here, not in the renderer, so Observation redraws the diagram as they change.
        let counts = model.calibrationCounts
        let tint = counts ? Theme.green : SharedCalibrationProgress.amber
        let lm = model.landmarks, face = model.face, aspect = max(0.5, model.frameAspect)
        Canvas { ctx, size in
            Self.drawGuide(&ctx, size)
            Self.drawSubject(&ctx, size, lm: lm, face: face, tint: tint)
        }
        .frame(width: Self.width, height: Self.width / aspect)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(tint, lineWidth: 2))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: counts)
        .accessibilityHidden(true)
    }

    /// A dashed head and shoulders, centred.
    private static func drawGuide(_ ctx: inout GraphicsContext, _ s: CGSize) {
        let h = s.height, cx = s.width / 2
        let faceH = guideFaceH * h, faceW = faceH * 0.78
        let head = Path(ellipseIn: CGRect(x: cx - faceW / 2, y: guideFaceY * h - faceH / 2, width: faceW, height: faceH))
        let half = guideShoulderW * h / 2, y = guideShoulderY * h, r = 0.09 * h
        var body = Path()
        body.move(to: CGPoint(x: cx - half, y: h))
        body.addLine(to: CGPoint(x: cx - half, y: y + r))
        body.addQuadCurve(to: CGPoint(x: cx - half + r, y: y), control: CGPoint(x: cx - half, y: y))
        body.addLine(to: CGPoint(x: cx + half - r, y: y))
        body.addQuadCurve(to: CGPoint(x: cx + half, y: y + r), control: CGPoint(x: cx + half, y: y))
        body.addLine(to: CGPoint(x: cx + half, y: h))
        let style = StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 5])
        let guide = GraphicsContext.Shading.color(Theme.secondaryText.opacity(0.45))
        ctx.stroke(head, with: guide, style: style)
        ctx.stroke(body, with: guide, style: style)
    }

    /// The face box, the shoulder line and a dot per joint seen, mirrored (raw image x → 1 − x).
    private static func drawSubject(_ ctx: inout GraphicsContext, _ s: CGSize, lm: Landmarks?, face: FaceBox?, tint: Color) {
        if let f = face {
            let rect = CGRect(x: (1 - f.x - f.w) * s.width, y: f.y * s.height, width: f.w * s.width, height: f.h * s.height)
            let corner = min(rect.width, rect.height) * 0.3
            ctx.stroke(Path(roundedRect: rect, cornerRadius: corner, style: .continuous), with: .color(tint.opacity(0.8)), lineWidth: 1.5)
        }
        guard let lm else { return }
        func point(_ j: Landmarks.Joint) -> CGPoint { CGPoint(x: (1 - lm[j].x) * s.width, y: lm[j].y * s.height) }
        // The calibrator's own gates, so a dot shows only for a joint it would use.
        func seen(_ j: Landmarks.Joint) -> Bool {
            lm[j].confidence >= (j == .leftEar || j == .rightEar ? Gates.vision.ear : Gates.vision.joint)
        }
        if seen(.leftShoulder) && seen(.rightShoulder) {
            var line = Path()
            line.move(to: point(.leftShoulder))
            line.addLine(to: point(.rightShoulder))
            ctx.stroke(line, with: .color(tint), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        let dots: [(Landmarks.Joint, Double)] = [(.nose, 4.5), (.leftEar, 3.5), (.rightEar, 3.5), (.leftShoulder, 6), (.rightShoulder, 6)]
        for (j, r) in dots where seen(j) {
            let p = point(j)
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), with: .color(tint))
        }
    }
}
