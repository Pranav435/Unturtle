import SwiftUI
import UnturtleCore

/// The end of a break: "4 of 5 moves", "On your feet 1 min 10 s", Done / Close.
struct SummaryCard: View {
    let model: AppModel
    let guided: GuidedBreak
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        RoomCard {
            VStack(spacing: 22) {
                VStack(spacing: 8) {
                    Text(Copy.summaryTitle)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text(Copy.summaryMoves(guided.matchedCount, guided.routine.moves.count))
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Color.white)
                    if guided.onFeet >= 1 {
                        Text(Copy.summaryOnFeet(guided.onFeet))
                            .font(.system(size: 17))
                            .foregroundStyle(Color.white.opacity(0.9))
                    }
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)

                HStack(spacing: 12) {
                    Button(Copy.summaryDone) { model.finishBreak(done: true) }
                        .buttonStyle(RoomButtonStyle(primary: true))
                        .accessibilityLabel(Copy.summaryDone)
                    Button(Copy.summaryClose) { model.finishBreak(done: false) }
                        .buttonStyle(RoomButtonStyle())
                        .accessibilityLabel(Copy.summaryClose)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .onAppear { titleFocused = true }
    }
}
