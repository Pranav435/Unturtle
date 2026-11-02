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
        held ? Color(red: 0.79, green: 0.60, blue: 0.18) : model.isLive ? Theme.shell : Theme.muted
    }
    private var fill: Color { held ? Color(red: 0.79, green: 0.60, blue: 0.18).opacity(0.22) : model.isLive ? Theme.green.opacity(0.16) : Theme.paper2 }
    private var text: Color { held ? Theme.ink : model.isLive ? Theme.accent : Theme.ink }

    var body: some View {
        HStack(spacing: Theme.s) {
            Circle().fill(dot).frame(width: 9, height: 9)
            Text(model.statusText).font(Theme.heading(14))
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
        if model.mode == .calibrating { return (Theme.paper2, Theme.muted) }
        switch model.detectorState {
        case .ok: return (Theme.green.opacity(0.16), Theme.accent)
        case .drift: return (Theme.coral.opacity(0.06), Theme.coralInk)
        case .unsure, .away, .someoneElse: return (Theme.paper2, Theme.ink)
        case nil: return (Theme.paper2, Theme.muted)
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
                    .foregroundStyle(Theme.muted)
            }
            SharedStateChip(model: model)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(sharedDriftDescription(model))
    }
}

/// Mirrors the active panel's buttons by `shownLevel`, so the prompt can be answered from here.
struct SharedPromptSection: View {
    let model: AppModel

    private var level: Int { model.mode == .breaking && model.shownLevel == 0 ? 4 : model.shownLevel }

    var body: some View {
        if let scene = model.scenePrompt {
            VStack(alignment: .leading, spacing: Theme.s) {
                Text("Current prompt").font(Theme.mono(11, .bold)).foregroundStyle(Theme.muted).textCase(.uppercase)
                Text(Copy.sceneTitle(scene)).font(Theme.heading(15))
                Text(Copy.sceneBody).font(Theme.body(13)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Theme.s) {
                    Button(Copy.rebaseline) { model.rebaseline() }.a11yTitle(Copy.rebaseline).buttonStyle(PrimaryButtonStyle())
                    Button(Copy.keepBaseline) { model.keepBaseline() }.a11yTitle(Copy.keepBaseline).buttonStyle(SharedControlStyle())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.m)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.line, lineWidth: 1))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Current prompt")
        } else if level >= 1 {
            VStack(alignment: .leading, spacing: Theme.s) {
                Text("Current prompt").font(Theme.mono(11, .bold)).foregroundStyle(Theme.muted).textCase(.uppercase)
                switch level {
                case 1, 2:
                    Text(Copy.nudgeTitle(model.promptPosture)).font(Theme.heading(15))
                    Text(level == 1 ? Copy.nudgeSub(model.promptPosture) : Copy.nudgeSubChime).font(Theme.body(13)).foregroundStyle(Theme.muted)
                    HStack(spacing: Theme.s) {
                        Button(Copy.dismiss) { model.respond(.dismissNudge) }.a11yTitle(Copy.dismiss).buttonStyle(SharedControlStyle())
                        Button(Copy.notSlouching) { model.respond(.notSlouching) }.a11yTitle(Copy.notSlouching).buttonStyle(SharedControlStyle())
                    }
                case 3:
                    Text(Copy.breakTitle).font(Theme.heading(15)).fixedSize(horizontal: false, vertical: true)
                    Text(Copy.breakSub(model.promptPosture)).font(Theme.body(13)).foregroundStyle(Theme.muted)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Theme.s) {
                            Button(Copy.startBreak) { model.startBreak() }.a11yTitle(Copy.startBreak).buttonStyle(PrimaryButtonStyle())
                            Button(Copy.later) { model.respond(.later) }.a11yTitle(Copy.later).buttonStyle(SharedControlStyle())
                            Button(Copy.dismiss) { model.respond(.dismissBreak) }.a11yTitle(Copy.dismiss).buttonStyle(SharedControlStyle())
                        }
                        VStack(alignment: .leading, spacing: Theme.s) {
                            HStack(spacing: Theme.s) {
                                Button(Copy.startBreak) { model.startBreak() }.a11yTitle(Copy.startBreak).buttonStyle(PrimaryButtonStyle())
                                Button(Copy.dismiss) { model.respond(.dismissBreak) }.a11yTitle(Copy.dismiss).buttonStyle(SharedControlStyle())
                            }
                            Button(Copy.later) { model.respond(.later) }.a11yTitle(Copy.later).buttonStyle(SharedControlStyle())
                        }
                    }
                    DisclosureGroup(isExpanded: Binding(get: { model.whyExpanded }, set: { model.whyExpanded = $0 })) {
                        Text(model.reason).font(Theme.body(13)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 2)
                    } label: {
                        Text(Copy.why).font(Theme.medium(13)).foregroundStyle(Theme.accent)
                    }
                default:
                    HStack(alignment: .firstTextBaseline) {
                        Text(model.breakTracker?.title ?? Copy.breakingTitle).font(Theme.heading(15))
                        Spacer()
                        Text(model.breakTracker?.countdown ?? "2:00").font(Theme.mono(15, .bold))
                    }
                    HStack(spacing: Theme.s) {
                        Button(Copy.tookBreak) { model.endBreak(took: true) }.a11yTitle(Copy.tookBreak).buttonStyle(PrimaryButtonStyle())
                        Button(Copy.skip) { model.endBreak(took: false) }.a11yTitle(Copy.skip).buttonStyle(SharedControlStyle())
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.m)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.line, lineWidth: 1))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Current prompt")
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
            .background(selected ? Theme.green : Theme.paper2, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.97 : 1))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
    }
}

/// Pause / Meeting mode / Recalibrate / Today / Inside Unturtle / Settings / Quit.
struct SharedControls: View {
    let model: AppModel
    var showInside = true

    var body: some View {
        let live = model.isLive
        let paused = model.mode == .paused
        VStack(alignment: .leading, spacing: Theme.s) {
            if model.mode == .consent || model.mode == .off {
                Button(Copy.turnOnCamera + "…") { model.openConsent() }.a11yTitle(Copy.turnOnCamera + "…").buttonStyle(PrimaryButtonStyle())
            }
            HStack(spacing: Theme.s) {
                Button(paused ? "Resume" : "Pause") { model.togglePause() }.a11yTitle(paused ? "Resume" : "Pause")
                    .disabled(!live && !paused)
                Button("Meeting mode") { model.toggleMeeting() }.a11yTitle("Meeting mode")
                    .buttonStyle(SharedControlStyle(selected: model.held))
                    .accessibilityAddTraits(model.held ? .isSelected : [])
                    .accessibilityValue(model.held ? "on" : "off")
                    .disabled(!live)
                Button("Recalibrate") { model.recalibrate() }.a11yTitle("Recalibrate").disabled(!live)
            }
            HStack(spacing: Theme.s) {
                Button("Today") { model.openToday() }.a11yTitle("Today")
                if showInside { Button("Inside Unturtle") { model.openMain() }.a11yTitle("Inside Unturtle") }
                Button("Settings") { model.openSettings() }.a11yTitle("Settings")
            }
            Button("Quit Unturtle") { model.quit() }.a11yTitle("Quit Unturtle").buttonStyle(QuietButtonStyle()).padding(.leading, -Theme.m)
        }
        .buttonStyle(SharedControlStyle())
        .fixedSize(horizontal: false, vertical: true)
    }
}
