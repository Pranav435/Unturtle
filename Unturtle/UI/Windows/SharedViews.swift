import SwiftUI
import UnturtleCore

// Pieces shared by the main window and the menu bar popover. Prefixed `Shared` so they
// never collide with the panels' own views.

/// The mascot, drawn from the prototype's SVG (viewBox 64 x 40).
struct SharedTurtleGlyph: View {
    var down = false
    var height: CGFloat = 26

    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 64
            ctx.scaleBy(x: s, y: s)
            let shell = Theme.shell, line = Theme.shellLine, ink = Theme.ink, skin = Theme.skin
            func rr(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path {
                Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
            }
            func dot(_ x: Double, _ y: Double, _ r: Double) -> Path {
                Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
            }
            func seg(_ a: CGPoint, _ b: CGPoint) -> Path { var p = Path(); p.move(to: a); p.addLine(to: b); return p }
            let round = StrokeStyle(lineWidth: 2, lineCap: .round)
            if !down {
                var body = Path()
                body.move(to: CGPoint(x: 5, y: 30))
                body.addCurve(to: CGPoint(x: 44, y: 30), control1: CGPoint(x: 6, y: 13), control2: CGPoint(x: 40, y: 11))
                body.closeSubpath()
                ctx.fill(body, with: .color(shell))
                var r = Path()
                r.move(to: CGPoint(x: 13, y: 29)); r.addCurve(to: CGPoint(x: 26, y: 17), control1: CGPoint(x: 15, y: 20), control2: CGPoint(x: 21, y: 17))
                r.move(to: CGPoint(x: 26, y: 17)); r.addCurve(to: CGPoint(x: 37, y: 29), control1: CGPoint(x: 31, y: 17), control2: CGPoint(x: 36, y: 21))
                r.move(to: CGPoint(x: 18, y: 21)); r.addLine(to: CGPoint(x: 33, y: 21))
                ctx.stroke(r, with: .color(line), style: round)
                ctx.fill(rr(3, 29, 44, 4.5, 2.25), with: .color(ink))
                ctx.fill(rr(10, 32, 6, 6, 2.5), with: .color(skin))
                ctx.fill(rr(32, 32, 6, 6, 2.5), with: .color(skin))
                ctx.stroke(seg(CGPoint(x: 41, y: 27), CGPoint(x: 49, y: 12)), with: .color(skin), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                ctx.fill(dot(51, 9, 6.5), with: .color(skin))
                ctx.fill(dot(53.4, 7.6, 1.4), with: .color(ink))
            } else {
                var body = Path()
                body.move(to: CGPoint(x: 3, y: 32))
                body.addCurve(to: CGPoint(x: 42, y: 32), control1: CGPoint(x: 4, y: 15), control2: CGPoint(x: 38, y: 13))
                body.closeSubpath()
                ctx.fill(body, with: .color(shell))
                var r = Path()
                r.move(to: CGPoint(x: 11, y: 31)); r.addCurve(to: CGPoint(x: 24, y: 19), control1: CGPoint(x: 13, y: 22), control2: CGPoint(x: 19, y: 19))
                r.move(to: CGPoint(x: 24, y: 19)); r.addCurve(to: CGPoint(x: 35, y: 31), control1: CGPoint(x: 29, y: 19), control2: CGPoint(x: 34, y: 23))
                r.move(to: CGPoint(x: 16, y: 23)); r.addLine(to: CGPoint(x: 31, y: 23))
                ctx.stroke(r, with: .color(line), style: round)
                ctx.fill(rr(1, 31, 44, 4.5, 2.25), with: .color(ink))
                ctx.fill(rr(8, 34, 6, 5, 2.5), with: .color(skin))
                ctx.fill(rr(30, 34, 6, 5, 2.5), with: .color(skin))
                ctx.stroke(seg(CGPoint(x: 40, y: 29), CGPoint(x: 53, y: 27)), with: .color(skin), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                ctx.fill(dot(57, 28, 6.5), with: .color(skin))
                ctx.fill(dot(59.6, 27.4, 1.4), with: .color(ink))
            }
        }
        .frame(width: height * 1.6, height: height)
        .accessibilityHidden(true)
    }
}

/// Status pill: dot colour by state (green on, amber held, grey off).
struct SharedStatusPill: View {
    let model: AppModel

    private var held: Bool { model.held || model.mode == .paused }
    private var dot: Color {
        held ? Color(red: 0.79, green: 0.60, blue: 0.18) : model.isLive ? Theme.shell : Theme.secondaryText
    }
    private var fill: Color { held ? Color(red: 0.79, green: 0.60, blue: 0.18).opacity(0.22) : model.isLive ? Theme.green.opacity(0.16) : Color.secondary.opacity(0.16) }
    private var text: Color { held ? Theme.ink : model.isLive ? Theme.accent : Theme.ink }

    var body: some View {
        HStack(spacing: Theme.s) {
            Circle().fill(dot).frame(width: 9, height: 9)
            Text(model.statusText).font(Theme.heading(13))
        }
        .foregroundStyle(text)
        .padding(.horizontal, Theme.m)
        .padding(.vertical, 6)
        .background(fill, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

struct SharedStateChip: View {
    let model: AppModel
    var size: CGFloat = 13

    private var colors: (Color, Color) {
        if model.mode == .calibrating { return (Color.secondary.opacity(0.16), Theme.secondaryText) }
        switch model.detectorState {
        case .ok: return (Theme.green.opacity(0.16), Theme.accent)
        case .drift: return (Theme.coral.opacity(0.06), Theme.coralInk)
        case .unsure, .away, .someoneElse: return (Color.secondary.opacity(0.16), Color.primary)
        case nil: return (Color.secondary.opacity(0.16), Theme.secondaryText)
        }
    }

    var body: some View {
        Text(model.stateChip)
            .font(Theme.heading(size))
            .foregroundStyle(colors.1)
            .padding(.horizontal, 10).padding(.vertical, 3)
            .background(colors.0, in: Capsule())
    }
}

/// "Head drop at 60% of your line, fine".
func sharedDriftDescription(_ model: AppModel) -> String {
    guard model.mode != .calibrating, let p = model.furthest else { return "Not measuring, \(model.stateChip)" }
    return "\(p.name) at \(model.furthestText) of your line, \(model.stateChip)"
}

/// The furthest Posture as "% of your line" (big, mono), its name, and the chip (DECISIONS 32).
struct SharedDriftReadout: View {
    let model: AppModel
    var size: CGFloat = 34

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.m) {
            Text(model.furthestText)
                .font(Theme.mono(size, .bold))
                .foregroundStyle(model.detectorState == .drift ? Theme.coralInk : Theme.ink)
                .contentTransition(.identity)
            if let p = model.furthest {
                Text("\(p.name.lowercased()) · of your line")
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.secondaryText)
            }
            SharedStateChip(model: model)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(sharedDriftDescription(model))
    }
}

/// Calibration's progress bar and status line: "Counting… 12 s left", or what's holding the
/// count with a warning sign. Shared by the Calibration window, the dashboard card and the menu bar.
struct SharedCalibrationProgress: View {
    let model: AppModel
    var size: CGFloat = 13

    /// The Status pill's amber.
    static let amber = Color(red: 0.79, green: 0.60, blue: 0.18)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: model.calibrationFraction)
                .tint(Theme.green)
                .accessibilityLabel(Copy.calibrationProgress)
                .accessibilityValue(Copy.percent(model.calibrationFraction))
            if let status = model.calibrationStatus {
                Label {
                    Text(Copy.calibrationStatus(status))
                        .foregroundStyle(status.isProblem ? Theme.ink : Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: Self.symbol(status))
                        .foregroundStyle(status.isProblem ? Self.amber : Theme.secondaryText)
                }
                .font(Theme.digits(size))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Copy.calibrationStatus(status))
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }

    private static func symbol(_ s: AppModel.CalibrationStatus) -> String {
        switch s {
        case .looking: "viewfinder"
        case .counting: "checkmark.circle"
        case .startsIn: "hourglass"
        case .held, .failed: "exclamationmark.triangle.fill"
        }
    }
}

/// Mirrors the active panel's buttons by `shownLevel`, so the prompt can be answered from here.
struct SharedPromptSection: View {
    let model: AppModel

    private static func moveIndex(_ phase: GuidedBreak.Phase) -> Int? {
        switch phase {
        case .watch(let i), .move(let i), .upNext(let i): i
        default: nil
        }
    }

    private var level: Int { model.mode == .breaking && model.shownLevel == 0 ? 4 : model.shownLevel }

    var body: some View {
        if let scene = model.scenePrompt {
            VStack(alignment: .leading, spacing: Theme.s) {
                Text(Copy.currentPrompt).font(Theme.mono(11, .bold)).foregroundStyle(Theme.secondaryText).textCase(.uppercase)
                Text(Copy.sceneTitle(scene)).font(Theme.heading(15))
                Text(Copy.sceneBody).font(Theme.body(13)).foregroundStyle(Theme.secondaryText).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Theme.s) {
                    Button(Copy.rebaseline) { model.rebaseline() }.a11yTitle(Copy.rebaseline).buttonStyle(PrimaryButtonStyle())
                    Button(Copy.keepBaseline) { model.keepBaseline() }.a11yTitle(Copy.keepBaseline).buttonStyle(SharedControlStyle())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.m)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.separator, lineWidth: 1))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Copy.currentPrompt)
        } else if level >= 1 {
            VStack(alignment: .leading, spacing: Theme.s) {
                Text(Copy.currentPrompt).font(Theme.mono(11, .bold)).foregroundStyle(Theme.secondaryText).textCase(.uppercase)
                switch level {
                case 1, 2:
                    Text(Copy.nudgeTitle(model.promptPosture)).font(Theme.heading(15))
                    Text(level == 1 ? Copy.nudgeSub(model.promptPosture) : Copy.nudgeSubChime).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                    HStack(spacing: Theme.s) {
                        Button(Copy.dismiss) { model.respond(.dismissNudge) }.a11yTitle(Copy.dismiss).buttonStyle(SharedControlStyle())
                        Button(Copy.notSlouching) { model.respond(.notSlouching) }.a11yTitle(Copy.notSlouching).buttonStyle(SharedControlStyle())
                    }
                case 3:
                    Text(Copy.inviteTitle(model.inviteReason)).font(Theme.heading(15)).fixedSize(horizontal: false, vertical: true)
                    Text(Copy.inviteSub(model.inviteReason, fallback: model.promptPosture)).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Theme.s) {
                            Button(Copy.inviteStart) { model.startBreak() }.a11yTitle(Copy.inviteStart).buttonStyle(PrimaryButtonStyle())
                            Button(Copy.inviteLater) { model.respond(.later) }.a11yTitle(Copy.inviteLater).buttonStyle(SharedControlStyle())
                            Button(Copy.dismiss) { model.respond(.dismissBreak) }.a11yTitle(Copy.dismiss).buttonStyle(SharedControlStyle())
                        }
                        VStack(alignment: .leading, spacing: Theme.s) {
                            HStack(spacing: Theme.s) {
                                Button(Copy.inviteStart) { model.startBreak() }.a11yTitle(Copy.inviteStart).buttonStyle(PrimaryButtonStyle())
                                Button(Copy.dismiss) { model.respond(.dismissBreak) }.a11yTitle(Copy.dismiss).buttonStyle(SharedControlStyle())
                            }
                            Button(Copy.inviteLater) { model.respond(.later) }.a11yTitle(Copy.inviteLater).buttonStyle(SharedControlStyle())
                        }
                    }
                    DisclosureGroup(isExpanded: Binding(get: { model.whyExpanded }, set: { model.whyExpanded = $0 })) {
                        Text(model.reason).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 2)
                    } label: {
                        Text(Copy.why).font(Theme.medium(13)).foregroundStyle(Theme.accent)
                    }
                default:
                    // The Break room is on screen; this mirrors its way out.
                    if let g = model.guided, g.phase == .summary {
                        Text(Copy.summaryTitle).font(Theme.heading(15))
                        Text(Copy.summaryMoves(g.matchedCount, g.routine.moves.count)).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                        HStack(spacing: Theme.s) {
                            Button(Copy.summaryDone) { model.finishBreak(done: true) }.a11yTitle(Copy.summaryDone).buttonStyle(PrimaryButtonStyle())
                            Button(Copy.summaryClose) { model.finishBreak(done: false) }.a11yTitle(Copy.summaryClose).buttonStyle(SharedControlStyle())
                        }
                    } else if let g = model.guided, g.phase == .keepGoing {
                        Text(Copy.keepGoingTitle).font(Theme.heading(15))
                        Text(Copy.keepGoingSub(g.routine.moves.count - 1)).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                        HStack(spacing: Theme.s) {
                            Button(Copy.keepGoingContinue) { model.keepGoing() }.a11yTitle(Copy.keepGoingContinue).buttonStyle(PrimaryButtonStyle())
                            Button(Copy.keepGoingEnough) { model.enough() }.a11yTitle(Copy.keepGoingEnough).buttonStyle(SharedControlStyle())
                        }
                    } else {
                        Text(Copy.breakingTitle).font(Theme.heading(15))
                        if let g = model.guided, let m = g.current ?? g.upcoming, let i = Self.moveIndex(g.phase) {
                            Text("\(Copy.roomMoveOf(i + 1, g.routine.moves.count)) · \(m.name)").font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                        }
                        Button(Copy.roomEndBreak) { model.leaveBreak() }.a11yTitle(Copy.roomEndBreak).buttonStyle(SharedControlStyle())
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.m)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.separator, lineWidth: 1))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Copy.currentPrompt)
        }
    }
}

/// Secondary button: soft fill, optional selected state (Meeting mode).
struct SharedControlStyle: ButtonStyle {
    var selected = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.medium(13))
            .foregroundStyle(selected ? Color.white : Theme.ink)
            .padding(.horizontal, Theme.m).padding(.vertical, 6)
            .frame(minHeight: 28)
            .background(selected ? Theme.green : Color.secondary.opacity(0.16), in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.97 : 1))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
    }
}

/// Pause ▾ (30 min, 1 h, until tomorrow, Resume). Shared by the dashboard header and the menu bar popover.
struct SharedPauseMenu: View {
    let model: AppModel

    private var isPaused: Bool { model.mode == .paused }

    var body: some View {
        Menu {
            Button(Copy.pauseHalfHour) { model.pause(for: .halfHour) }
            Button(Copy.pauseHour) { model.pause(for: .hour) }
            Button(Copy.pauseUntilTomorrow) { model.pause(for: .untilTomorrow) }
            if isPaused || model.pausedUntil != nil {
                Divider()
                Button(Copy.resume) { model.resume() }
            }
        } label: {
            Label(isPaused ? Copy.paused : Copy.pause, systemImage: isPaused ? "pause.circle.fill" : "pause.circle")
        }
        .menuStyle(.borderedButton)
        .fixedSize()
        .disabled(!model.isLive && !isPaused)
    }
}
