import AppKit
import SwiftUI
import UnturtleCore

/// Controls in the Break room never take keyboard focus: Space, Return and Esc always go to the
/// room (`RoomPanel`), whatever was clicked last. VoiceOver still reaches and activates them.
extension View {
    func roomControl() -> some View {
        self.focusable(false).focusEffectDisabled()
    }
}

/// White-on-dark controls for the Break room. Press scales to 0.97.
struct RoomButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, plain }
    var kind: Kind = .secondary
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.white.opacity(kind == .plain ? 0.85 : 1))
            .padding(.horizontal, kind == .plain ? 12 : 18)
            .padding(.vertical, 10)
            .background {
                switch kind {
                case .primary: Capsule().fill(Theme.green)
                case .secondary: Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.24 : 0.14))
                case .plain: Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0))
                }
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(Capsule())
    }
}

/// The dark glass every Break room panel shares.
struct RoomGlass: ViewModifier {
    var radius: CGFloat
    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(.ultraThinMaterial)
                    // Keeps white text above 4.5:1 over a bright room.
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.black.opacity(0.38))
                }
                .environment(\.colorScheme, .dark)
            }
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
            .shadow(color: .black.opacity(0.3), radius: 20, y: 6)
    }
}

extension View {
    func roomGlass(radius: CGFloat = 24) -> some View { modifier(RoomGlass(radius: radius)) }
}

/// One pill per move: done green, current white, ahead dim.
struct MovePills: View {
    let outcomes: [GuidedBreak.Outcome]
    /// The move on now, or nil when none is.
    let current: Int?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(outcomes.indices, id: \.self) { i in
                Capsule()
                    .fill(fill(i))
                    .frame(width: 34, height: 6)
            }
        }
        .accessibilityHidden(true)
    }

    private func fill(_ i: Int) -> Color {
        switch outcomes[i] {
        case .matched: return Theme.green
        case .skipped, .timedOut: return Color.white.opacity(0.5)
        case .notReached: return i == current ? Color.white : Color.white.opacity(0.22)
        }
    }
}

extension MoveID {
    enum Side { case left, right }

    /// The user's own side for a one-sided move. The room is a mirror, so it's also the screen's side.
    var side: Side? {
        switch self {
        case .neckTiltLeft, .headTurnLeft, .crossBodyLeft, .sideBendLeft: .left
        case .neckTiltRight, .headTurnRight, .crossBodyRight, .sideBendRight: .right
        case .shoulderShrugs, .shoulderRolls, .handsBehindHead, .reachOverhead, .standUp, .standAndReach: nil
        }
    }
}

/// The Break room while a move is watched or done. Top left: "Move 2 of 5", the pills, the name,
/// then the numbered steps. Top right: mute. Right, during Watch only: the Ghost on its own
/// looping the move, with 3-2-1 to Go. Lower centre: the fix hint over the big count (kept below
/// the face). Bottom right: Skip move and End break.
struct BreakRoomHUD: View {
    let model: AppModel
    let guided: GuidedBreak
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// `guided.elapsed` when the Watch began; nil until the first phase change is seen.
    @State private var watchStart: Double?
    @State private var goFlash: UUID?

    private var index: Int {
        switch guided.phase {
        case .watch(let i), .move(let i): i
        default: 0
        }
    }
    private var total: Int { guided.routine.moves.count }
    private var watching: Bool {
        if case .watch = guided.phase { return true }
        return false
    }
    /// Seconds until the move starts counting.
    private var watchLeft: Double {
        max(0, GuidedBreak.watchSeconds - (guided.elapsed - (watchStart ?? guided.elapsed)))
    }

    var body: some View {
        ZStack {
            // Light scrims keep white text legible over a bright room: header above, count and controls below.
            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom).frame(height: 170)
                Spacer()
                LinearGradient(colors: [.clear, .black.opacity(0.35)], startPoint: .top, endPoint: .bottom).frame(height: 240)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .top) {
                    header
                    Spacer()
                    if model.breakMusic { muteButton }
                }
                if let move = guided.current {
                    let steps = move.steps.isEmpty ? [move.instruction] : move.steps
                    StepsCard(steps: steps, active: activeStep(move, count: steps.count))
                        .frame(maxWidth: 400, alignment: .leading)
                        .accessibilitySortPriority(4)
                }
                Spacer()
                HStack {
                    Spacer()
                    controls
                }
            }
            .padding(.horizontal, 36)
            .padding(.top, 32)
            .padding(.bottom, 28)

            if watching, let move = guided.current {
                HStack {
                    Spacer()
                    WatchPanel(move: move, left: watchLeft)
                }
                .padding(.trailing, 36)
                .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                .accessibilitySortPriority(3)
            }

            VStack(spacing: 18) {
                Spacer()
                hintPill
                centre
                    .frame(width: BigCount.size, height: BigCount.size)
            }
            .padding(.bottom, 36)
            .animation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.25), value: guided.hint)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: watching)
        .onChange(of: guided.phase, initial: true) { old, phase in
            if case .watch = phase { watchStart = guided.elapsed }
            if case .move = phase, case .watch = old { goFlash = UUID() }
        }
        .task(id: goFlash) {
            guard goFlash != nil else { return }
            try? await Task.sleep(for: .seconds(0.8))
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { goFlash = nil }
        }
    }

    /// The step to do now: none during Watch (all read alike); the action (step 2) until the move
    /// matches, then the last. Reps stay on the last step once one has counted.
    private func activeStep(_ move: Move, count: Int) -> Int? {
        guard !watching else { return nil }
        guard count > 1 else { return 0 }
        let started: Bool
        switch move.kind {
        case .hold: started = model.moveCounting
        case .reps: started = model.moveCounting || guided.reps > 0
        }
        return started ? count - 1 : 1
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Copy.roomMoveOf(index + 1, total))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.9))
            MovePills(outcomes: guided.outcomes, current: index)
            Text(guided.current?.name ?? "")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Color.white)
                .padding(.top, 2)
        }
        .shadow(color: .black.opacity(0.4), radius: 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Copy.roomMoveOf(index + 1, total)). \(guided.current?.name ?? "")")
        .accessibilityAddTraits(.isHeader)
        .accessibilitySortPriority(7)
    }

    private var muteButton: some View {
        Button { model.toggleMute() } label: {
            Image(systemName: model.musicMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 22, height: 22)
        }
        .buttonStyle(RoomButtonStyle())
        .roomControl()
        .accessibilityLabel(model.musicMuted ? Copy.roomUnmute : Copy.roomMute)
        .accessibilitySortPriority(1)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button(Copy.roomSkipMove) { model.skipMove() }
                .buttonStyle(RoomButtonStyle())
                .roomControl()
                .accessibilityLabel(Copy.roomSkipMove)
            Button(Copy.roomEndBreak) { model.leaveBreak() }
                .buttonStyle(RoomButtonStyle())
                .roomControl()
                .accessibilityLabel(Copy.roomEndBreak)
        }
        .padding(8)
        .roomGlass(radius: 27)
        .accessibilitySortPriority(2)
    }

    // MARK: Lower centre

    @ViewBuilder private var hintPill: some View {
        if !watching, let hint = guided.hint {
            let id = guided.current?.id
            HintPill(text: Copy.hint(hint, id), symbol: HintPill.symbol(hint, id))
                .id(hint)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                .accessibilitySortPriority(6)
        }
    }

    @ViewBuilder private var centre: some View {
        if goFlash != nil {
            GoBadge(pop: !reduceMotion)
                .transition(.opacity)
        } else if !watching, let move = guided.current {
            Group {
                switch move.kind {
                case .hold(let seconds):
                    BigCount(value: .hold(left: Int(max(0, seconds - guided.held).rounded(.up)),
                                          fraction: min(1, max(0, guided.held / max(0.1, seconds))),
                                          counting: model.moveCounting))
                case .reps(let n):
                    BigCount(value: .reps(done: guided.reps, of: n))
                }
            }
            .transition(.opacity)
            .accessibilitySortPriority(5)
        }
    }
}

/// The one thing to change, big: a green arrow disc and dark text on a white pill (the highest
/// contrast over any room). Core shows a hint once the same problem has held 1.5 s and clears it
/// on a match.
struct HintPill: View {
    let text: String
    let symbol: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: 42, height: 42)
                .background(Circle().fill(Theme.green))
            Text(text)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Color.black)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 10)
        .padding(.trailing, 26)
        .padding(.vertical, 9)
        .background(Capsule().fill(Color.white))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
        .frame(maxWidth: 680)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    /// The arrow as seen in the mirror, where the user's left is the screen's left: tilts, turns
    /// and leans point to the move's side; a cross-body arm points across, to the other side.
    static func symbol(_ hint: MoveHint, _ move: MoveID?) -> String {
        let side = move?.side
        let toward = side == .right ? "arrow.right" : "arrow.left"
        let across = side == .right ? "arrow.left" : "arrow.right"
        switch hint {
        case .comeIntoView: return "person.fill.viewfinder"
        case .tiltFurther, .tiltOtherWay, .turnFurther, .turnOtherWay, .leanFurther, .leanOtherWay: return toward
        case .armAcross: return across
        case .shouldersHigher, .elbowsUp, .armToChest, .armsHigher, .bothArms, .standUp: return "arrow.up"
        case .shouldersDown: return "arrow.down"
        case .elbowsWider: return "arrow.left.and.right"
        }
    }
}

/// The numbered steps of the move. During Watch every step reads alike; during the move the step
/// to do now is bright with a green number and the rest are dimmed.
struct StepsCard: View {
    let steps: [String]
    /// The step to do now; nil: none singled out.
    let active: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(steps.indices, id: \.self) { i in
                let on = active == i
                let lit = active == nil || on
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(i + 1)")
                        .font(.system(size: 15, weight: .bold).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(lit ? 1 : dim))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(on ? Theme.green : Color.white.opacity(0.16)))
                    Text(steps[i])
                        .font(.system(size: 19, weight: on ? .semibold : .regular))
                        .foregroundStyle(Color.white.opacity(lit ? 1 : dim))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
        .roomGlass(radius: 22)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: active)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.roomStepsLabel(steps))
        .accessibilityValue(active.map { Copy.roomStepNow($0 + 1) } ?? "")
    }

    private var dim: Double { contrast == .increased ? 0.8 : 0.6 }
}

/// During Watch, beside the mirror: the Ghost on its own and bigger, looping the whole move (the
/// held pose with Reduce Motion), then 3-2-1 to Go.
struct WatchPanel: View {
    let move: Move
    /// Seconds until the move starts counting.
    let left: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var number: Int { max(1, Int(left.rounded(.up))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(Copy.roomWatchTitle(move.name))
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.white)
                .fixedSize(horizontal: false, vertical: true)
            GhostPreview(move: move)
                .frame(width: 300, height: 330)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.05)))
            HStack(alignment: .firstTextBaseline) {
                Text(left > 3 ? Copy.roomGetReady : Copy.roomGoIn)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
                if left <= 3 {
                    Text("\(number)")
                        .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText(countsDown: true))
                }
            }
            .frame(height: 52)
            .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: number)
            // Drains over the Watch.
            Capsule()
                .fill(Color.white.opacity(0.18))
                .frame(height: 6)
                .overlay(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.85))
                        .frame(width: 300 * min(1, max(0, left / GuidedBreak.watchSeconds)), height: 6)
                }
        }
        .padding(24)
        .frame(width: 348)
        .roomGlass(radius: 24)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.roomWatchTitle(move.name))
    }
}

/// A ring drawn as a Canvas so a progress change redraws one path, not a view tree.
private struct RingShape: View {
    var fraction: Double
    var track: Color = .white.opacity(0.22)
    var color: Color = Theme.green
    var width: CGFloat = 7

    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2 - width / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(track), lineWidth: width)
            if fraction > 0 {
                var p = Path()
                p.addArc(center: c, radius: r, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * min(1, fraction)), clockwise: false)
                ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
        }
    }
}

/// The big count in the lower centre. A hold shows its seconds left, dim with "Match the guide"
/// until the pose matches, then bright with a green ring filling and "Holding". Reps show how
/// many are done, of the total, with a dot per rep around the ring.
struct BigCount: View {
    enum Value: Equatable {
        case hold(left: Int, fraction: Double, counting: Bool)
        case reps(done: Int, of: Int)
    }

    static let size: CGFloat = 184

    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    private var dim: Double { contrast == .increased ? 0.7 : 0.45 }

    var body: some View {
        ZStack {
            Circle().fill(.ultraThinMaterial).environment(\.colorScheme, .dark)
            Circle().fill(Color.black.opacity(0.4))
            switch value {
            case .hold(let left, let fraction, let counting):
                RingShape(fraction: fraction, track: .white.opacity(0.18),
                          color: counting ? Theme.green : .white.opacity(dim), width: 10)
                    .padding(6)
                VStack(spacing: 0) {
                    Text("\(left)")
                        .font(.system(size: 80, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white.opacity(counting ? 1 : dim))
                        .contentTransition(.numericText(countsDown: true))
                    Text(counting ? Copy.roomCounting : Copy.roomNotCounting)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(counting ? Theme.accent : Color.white.opacity(contrast == .increased ? 0.9 : 0.75))
                }
                .offset(y: 6)
            case .reps(let done, let of):
                RepDots(done: done, of: of)
                    .padding(6)
                VStack(spacing: 0) {
                    Text("\(done)")
                        .font(.system(size: 80, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText())
                    Text(Copy.roomOfTotal(of))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.8))
                }
                .offset(y: 6)
            }
        }
        .frame(width: Self.size, height: Self.size)
        .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 20, y: 6)
        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var accessibilityLabel: String {
        if case .reps = value { return Copy.roomReps }
        return Copy.roomHoldProgress
    }

    private var accessibilityValue: String {
        switch value {
        case .hold(let left, _, let counting): Copy.roomHoldValue(left, counting: counting)
        case .reps(let done, let of): Copy.roomRepsOf(done, of)
        }
    }
}

/// One dot per rep around the big count: done green, to come dim.
private struct RepDots: View {
    let done: Int
    let of: Int

    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2 - 8
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            for i in 0..<of {
                let a = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(max(1, of))
                let p = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)),
                         with: .color(i < done ? Theme.green : .white.opacity(0.25)))
            }
        }
    }
}

/// "Go" in the big count's place as a move starts counting, for 0.8 s, with a spring pop.
struct GoBadge: View {
    let pop: Bool
    @State private var big = false

    var body: some View {
        ZStack {
            Circle().fill(Theme.green)
            Text(Copy.roomGo)
                .font(.system(size: 64, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.white)
        }
        .frame(width: BigCount.size, height: BigCount.size)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 6)
        .scaleEffect(pop && !big ? 0.6 : 1)
        .onAppear {
            guard pop else { return }
            withAnimation(.spring(duration: 0.35, bounce: 0.45)) { big = true }
        }
        .accessibilityHidden(true)
    }
}
