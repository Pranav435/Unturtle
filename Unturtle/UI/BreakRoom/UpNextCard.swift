import SwiftUI
import UnturtleCore

/// The 2 s before each move after the Keep going question: how the last one went, then the next
/// by name with its pose. Space or Skip move skips the move named here.
struct UpNextCard: View {
    let model: AppModel
    let guided: GuidedBreak
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// `guided.elapsed` when this move was named; nil until first seen.
    @State private var start: Double?
    @State private var popped = false

    private var index: Int {
        if case .upNext(let i) = guided.phase { return i }
        return 0
    }

    /// 1 → 0 over the card's 2 s.
    private var remaining: Double {
        min(1, max(0, 1 - (guided.elapsed - (start ?? guided.elapsed)) / GuidedBreak.upNextSeconds))
    }

    var body: some View {
        RoomCard {
            VStack(spacing: 22) {
                VStack(spacing: 14) {
                    MovePills(outcomes: guided.outcomes, current: index)
                    previous
                }
                VStack(spacing: 6) {
                    Text(Copy.roomUpNext)
                        .font(.system(size: 13, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.8))
                    Text(guided.upcoming?.name ?? "")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color.white)
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Copy.announceUpNext(guided.upcoming?.name ?? ""))
                .accessibilityAddTraits(.isHeader)

                if let move = guided.upcoming {
                    GhostPreview(move: move, animate: false)
                        .frame(width: 170, height: 180)
                }

                Capsule()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 220, height: 5)
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.85)).frame(width: 220 * remaining, height: 5)
                    }
                    .accessibilityHidden(true)

                Button(Copy.roomSkipMove) { model.skipMove() }
                    .buttonStyle(RoomButtonStyle(kind: .plain))
                    .roomControl()
                    .accessibilityLabel(Copy.roomSkipMove)
            }
        }
        .accessibilityElement(children: .contain)
        .onChange(of: index, initial: true) { _, _ in start = guided.elapsed }
        .onAppear {
            guard !reduceMotion else { popped = true; return }
            withAnimation(.spring(duration: 0.35, bounce: 0.4)) { popped = true }
        }
    }

    /// The move just finished: a green "Held" or "Nice" when it matched, "Moved on" when the
    /// camera couldn't confirm it, nothing when it was skipped.
    @ViewBuilder private var previous: some View {
        let moves = guided.routine.moves
        if index > 0, moves.indices.contains(index - 1) {
            switch guided.outcomes[index - 1] {
            case .matched:
                let isHold: Bool = { if case .hold = moves[index - 1].kind { return true } else { return false } }()
                Label(isHold ? Copy.roomHeld : Copy.roomNice, systemImage: "checkmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Capsule().fill(Theme.green))
                    .scaleEffect(popped ? 1 : 0.7)
                    .opacity(popped ? 1 : 0)
            case .timedOut:
                Text(Copy.roomMovedOn)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.8))
            case .skipped, .notReached:
                EmptyView()
            }
        }
    }
}
