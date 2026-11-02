import SwiftUI
import UnturtleCore

/// Shared glass card for the Keep going and Summary cards: centred, generous padding.
struct RoomCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, 48)
            .padding(.vertical, 40)
            .frame(width: 480)
            .roomGlass(radius: 28)
    }
}

/// After the first move: Continue or That's enough.
struct KeepGoingCard: View {
    let model: AppModel
    let guided: GuidedBreak
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        RoomCard {
            VStack(spacing: 26) {
                VStack(spacing: 14) {
                    MovePills(outcomes: guided.outcomes, current: nil)
                    Text(Copy.keepGoingTitle)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Color.white)
                    Text(Copy.keepGoingSub(remainingMoves))
                        .font(.system(size: 17))
                        .foregroundStyle(Color.white.opacity(0.85))
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Copy.keepGoingTitle) \(Copy.keepGoingSub(remainingMoves))")
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)

                VStack(spacing: 6) {
                    Button { model.keepGoing() } label: {
                        Text(Copy.keepGoingContinue).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RoomButtonStyle(kind: .primary))
                    .roomControl()
                    .accessibilityLabel(Copy.keepGoingContinue)
                    Button(Copy.keepGoingEnough) { model.enough() }
                        .buttonStyle(RoomButtonStyle(kind: .plain))
                        .roomControl()
                        .accessibilityLabel(Copy.keepGoingEnough)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .onAppear { titleFocused = true }
    }

    /// Moves not yet reached: outcomes still `.notReached`.
    private var remainingMoves: Int { guided.outcomes.filter { $0 == .notReached }.count }
}
