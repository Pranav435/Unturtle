import SwiftUI
import UnturtleCore

/// Shared dark card chrome for the Keep going and Summary cards.
struct RoomCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(32)
            .frame(width: 420)
            .background(Color(white: 0.08).opacity(0.94), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 24, y: 8)
    }
}

/// After the first move: Continue or That's enough.
struct KeepGoingCard: View {
    let model: AppModel
    let guided: GuidedBreak
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        RoomCard {
            VStack(spacing: 20) {
                VStack(spacing: 6) {
                    Text(Copy.keepGoingTitle)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(Color.white)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($titleFocused)
                    Text(Copy.keepGoingSub(remainingMoves))
                        .font(.system(size: 16))
                        .foregroundStyle(Color.white.opacity(0.85))
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                HStack(spacing: 12) {
                    Button(Copy.keepGoingContinue) { model.keepGoing() }
                        .buttonStyle(RoomButtonStyle(primary: true))
                        .accessibilityLabel(Copy.keepGoingContinue)
                    Button(Copy.keepGoingEnough) { model.enough() }
                        .buttonStyle(RoomButtonStyle())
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
