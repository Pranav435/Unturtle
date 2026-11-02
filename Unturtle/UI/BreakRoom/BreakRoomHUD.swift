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

/// Top left, bottom bar and top right of the Break room while a move is on.
struct BreakRoomHUD: View {
    let model: AppModel
    let guided: GuidedBreak
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var watchStart = 0.0
    @State private var celebration: Celebration?

    struct Celebration: Equatable {
        let id = UUID()
        let label: String
    }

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
    private var countdown: Int {
        max(1, Int(ceil(GuidedBreak.watchSeconds - (guided.elapsed - watchStart))))
    }

    var body: some View {
        ZStack {
            // A light scrim behind the header keeps white text legible over a bright room.
            VStack {
                LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom).frame(height: 170)
                Spacer()
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            VStack(alignment: .leading) {
                HStack(alignment: .top) {
                    header
                    Spacer()
                    if model.breakMusic { muteButton }
                }
                Spacer()
                bar
                    .frame(maxWidth: 940)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 36)
            .padding(.top, 32)
            .padding(.bottom, 28)
        }
        .onChange(of: guided.phase, initial: true) { _, phase in
            if case .watch = phase { watchStart = guided.elapsed }
        }
        .onChange(of: guided.outcomes) { old, new in
            guard let i = new.indices.first(where: { new[$0] == .matched && old[$0] != .matched }) else { return }
            let isHold: Bool = { if case .hold = guided.routine.moves[i].kind { return true } else { return false } }()
            let c = Celebration(label: isHold ? Copy.roomHeld : Copy.roomNice)
            if reduceMotion { celebration = c } else { withAnimation(.spring(duration: 0.3, bounce: 0.35)) { celebration = c } }
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        }
        .task(id: celebration?.id) {
            guard celebration != nil else { return }
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.35)) { celebration = nil }
        }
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
        .accessibilitySortPriority(4)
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

    // MARK: Bar

    private var bar: some View {
        HStack(spacing: 22) {
            slot
                .frame(width: 76, height: 76)
                .overlay(alignment: .top) { celebrationLabel }
            VStack(alignment: .leading, spacing: 4) {
                if watching {
                    Text(Copy.roomWatch)
                        .font(.system(size: 13, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.8))
                        .accessibilityHidden(true)
                }
                Text(guided.current?.instruction ?? "")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Color.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilitySortPriority(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
            .accessibilitySortPriority(2)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .roomGlass()
    }

    /// "Held" or "Nice", floating just above the ring, then gone.
    @ViewBuilder private var celebrationLabel: some View {
        if let celebration {
            Text(celebration.label)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(Capsule().fill(Theme.green))
                .offset(y: -44)
                .transition(reduceMotion ? .opacity : .asymmetric(insertion: .scale(scale: 0.8).combined(with: .opacity), removal: .opacity))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var slot: some View {
        if celebration != nil {
            DoneRing(pop: !reduceMotion)
        } else if watching {
            CountdownRing(number: countdown,
                          fraction: min(1, max(0, (guided.elapsed - watchStart) / GuidedBreak.watchSeconds)))
        } else {
            switch guided.current?.kind {
            case .hold(let seconds):
                HoldRing(fraction: min(1, max(0, guided.held / max(0.1, seconds))),
                         label: Int(max(0, seconds - guided.held).rounded(.up)),
                         matched: guided.fit?.matched ?? false)
            case .reps(let n):
                RepRing(done: guided.reps, of: n)
            case nil:
                EmptyView()
            }
        }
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

/// A ring that fills as the hold is matched; the number is seconds left. It dims while the match is lost.
struct HoldRing: View {
    let fraction: Double
    let label: Int
    let matched: Bool

    var body: some View {
        ZStack {
            RingShape(fraction: fraction, color: matched ? Theme.green : Color.white.opacity(0.75))
            Text("\(label)")
                .font(.system(size: 26, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.roomHoldProgress)
        .accessibilityValue(Copy.roomHoldValue(Int((fraction * 100).rounded())))
        .accessibilitySortPriority(5)
    }
}

/// Reps as dots around a circle; the number is reps left.
struct RepRing: View {
    let done: Int
    let of: Int

    var body: some View {
        ZStack {
            Canvas { ctx, size in
                let r = min(size.width, size.height) / 2 - 6
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                for i in 0..<of {
                    let a = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(of)
                    let p = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
                    let rect = CGRect(x: p.x - 5.5, y: p.y - 5.5, width: 11, height: 11)
                    ctx.fill(Path(ellipseIn: rect), with: .color(i < done ? Theme.green : .white.opacity(0.25)))
                }
            }
            Text("\(max(0, of - done))")
                .font(.system(size: 26, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.roomRepsOf(done, of))
        .accessibilitySortPriority(5)
    }
}

/// The 3-2-1 before a move counts.
struct CountdownRing: View {
    let number: Int
    let fraction: Double

    var body: some View {
        ZStack {
            RingShape(fraction: 1 - fraction, color: Color.white.opacity(0.85))
            Text("\(number)")
                .font(.system(size: 30, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white)
        }
        .accessibilityHidden(true)
    }
}

/// The finished ring: full green with a tick, a brief spring pop.
struct DoneRing: View {
    let pop: Bool
    @State private var big = false

    var body: some View {
        ZStack {
            Circle().fill(Theme.green.opacity(0.28))
            RingShape(fraction: 1)
            Image(systemName: "checkmark")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Color.white)
        }
        .scaleEffect(pop && big ? 1.14 : 1)
        .onAppear {
            guard pop else { return }
            withAnimation(.spring(duration: 0.3, bounce: 0.4)) { big = true }
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                withAnimation(.spring(duration: 0.3, bounce: 0.2)) { big = false }
            }
        }
        .accessibilityHidden(true)
    }
}
