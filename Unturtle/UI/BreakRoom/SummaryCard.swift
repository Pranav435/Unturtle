import SwiftUI
import UnturtleCore

/// The end of a break: "4 of 5 moves", "On your feet 1 min 10 s", Done / Close.
struct SummaryCard: View {
    let model: AppModel
    let guided: GuidedBreak
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        RoomCard {
            VStack(spacing: 26) {
                VStack(spacing: 12) {
                    MovePills(outcomes: guided.outcomes, current: nil)
                    Text(Copy.summaryTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text(Copy.summaryMoves(guided.matchedCount, guided.routine.moves.count))
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color.white)
                    if guided.onFeet >= 1 {
                        Text(Copy.summaryOnFeet(guided.onFeet))
                            .font(.system(size: 17))
                            .foregroundStyle(Color.white.opacity(0.9))
                    }
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Copy.announceSummary(guided.matchedCount, guided.routine.moves.count, onFeet: guided.onFeet))
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)

                VStack(spacing: 6) {
                    Button { model.finishBreak(done: true) } label: {
                        Text(Copy.summaryDone).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RoomButtonStyle(kind: .primary))
                    .roomControl()
                    .accessibilityLabel(Copy.summaryDone)
                    Button(Copy.summaryClose) { model.finishBreak(done: false) }
                        .buttonStyle(RoomButtonStyle(kind: .plain))
                        .roomControl()
                        .accessibilityLabel(Copy.summaryClose)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .onAppear { titleFocused = true }
    }
}
