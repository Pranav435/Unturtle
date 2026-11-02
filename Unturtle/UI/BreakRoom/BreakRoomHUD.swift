import SwiftUI
import UnturtleCore

/// White-on-dark controls for the Break room. Press scales to 0.97.
struct RoomButtonStyle: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background {
                if primary {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.green)
                } else {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.16))
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(primary ? 0 : 0.35), lineWidth: 1))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// Top left, bottom centre and top right of the Break room while a move is on.
struct BreakRoomHUD: View {
    let model: AppModel
    let guided: GuidedBreak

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

    var body: some View {
        ZStack {
            // Scrims keep white text above 4.5:1 whatever the room behind looks like.
            VStack {
                LinearGradient(colors: [.black.opacity(0.6), .clear], startPoint: .top, endPoint: .bottom).frame(height: 160)
                Spacer()
                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom).frame(height: 260)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            VStack {
                HStack(alignment: .top) {
                    header
                    Spacer()
                    if model.breakMusic { muteButton }
                }
                Spacer()
                footer
            }
            .padding(32)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Copy.roomMoveOf(index + 1, total))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.85))
            Text(guided.current?.name ?? "")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Color.white)
        }
        .shadow(color: .black.opacity(0.4), radius: 6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilitySortPriority(4)
    }

    private var muteButton: some View {
        Button { model.toggleMute() } label: {
            Image(systemName: model.musicMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 24, height: 24)
        }
        .buttonStyle(RoomButtonStyle())
        .accessibilityLabel(model.musicMuted ? Copy.roomUnmute : Copy.roomMute)
        .accessibilitySortPriority(1)
    }

    private var footer: some View {
        VStack(spacing: 18) {
            progress
            Text(watching ? Copy.roomWatch : "")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.85))
                .frame(height: watching ? nil : 0)
                .accessibilityHidden(true)
            Text(guided.current?.instruction ?? "")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 620)
                .shadow(color: .black.opacity(0.5), radius: 6)
                .accessibilitySortPriority(3)
            HStack(spacing: 12) {
                Button(Copy.roomSkipMove) { model.skipMove() }
                    .buttonStyle(RoomButtonStyle())
                    .accessibilityLabel(Copy.roomSkipMove)
                Button(Copy.roomEndBreak) { model.leaveBreak() }
                    .buttonStyle(RoomButtonStyle())
                    .accessibilityLabel(Copy.roomEndBreak)
            }
            .accessibilitySortPriority(2)
        }
    }

    @ViewBuilder private var progress: some View {
        switch guided.current?.kind {
        case .hold(let seconds):
            let fraction = watching ? 0 : min(1, max(0, guided.held / max(0.1, seconds)))
            HoldRing(fraction: fraction, label: Int(max(0, seconds - guided.held).rounded(.up)), showLabel: !watching)
        case .reps(let n):
            RepDots(done: watching ? 0 : guided.reps, of: n)
        case nil:
            EmptyView()
        }
    }
}

/// A ring that fills as the hold is matched; the number is seconds left.
struct HoldRing: View {
    let fraction: Double
    let label: Int
    let showLabel: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.3), lineWidth: 8)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Theme.green, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .linear(duration: 0.12), value: fraction)
            if showLabel {
                Text("\(label)")
                    .font(.system(size: 26, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white)
            }
        }
        .frame(width: 84, height: 84)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.roomHoldProgress)
        .accessibilityValue(Copy.roomHoldValue(Int((fraction * 100).rounded())))
    }
}

/// One dot per rep.
struct RepDots: View {
    let done: Int
    let of: Int

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                ForEach(0..<of, id: \.self) { i in
                    Circle()
                        .fill(i < done ? Theme.green : Color.white.opacity(0.3))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.8), lineWidth: 1.5))
                        .frame(width: 16, height: 16)
                }
            }
            Text(Copy.roomRepsOf(done, of))
                .font(.system(size: 17, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.roomRepsOf(done, of))
    }
}
