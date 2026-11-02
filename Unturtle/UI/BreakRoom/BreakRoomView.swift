import SwiftUI
import UnturtleCore

/// The Break room, back to front: the mirror, the Ghost, the HUD, then the card for the phase.
struct BreakRoomView: View {
    let model: AppModel

    var body: some View {
        ZStack {
            MirrorView(model: model)
                .accessibilityHidden(true)
            if let guided = model.guided {
                switch guided.phase {
                case .watch, .move:
                    GhostOverlay(model: model, guided: guided)
                    BreakRoomHUD(model: model, guided: guided)
                case .upNext:
                    Color.black.opacity(0.35).accessibilityHidden(true)
                    UpNextCard(model: model, guided: guided)
                case .keepGoing:
                    Color.black.opacity(0.35).accessibilityHidden(true)
                    KeepGoingCard(model: model, guided: guided)
                case .summary:
                    Color.black.opacity(0.35).accessibilityHidden(true)
                    SummaryCard(model: model, guided: guided)
                }
            }
        }
        .ignoresSafeArea()
        .background(Color.black)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Break room")
    }
}
