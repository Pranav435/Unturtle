import SwiftUI

// Phase 3 placeholders. The windows agent replaces this file.

struct MenuBarLabel: View {
    let model: AppModel
    var body: some View {
        Image(model.menuBarGlyph).accessibilityLabel(model.menuBarAccessibilityLabel)
    }
}

struct MenuBarContent: View {
    let model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.statusText).font(Theme.heading())
            if model.mode == .calibrating {
                ProgressView(value: model.calibrationFraction)
                Text(model.calibrationText).font(Theme.mono())
            }
            HStack { Text(model.driftText).font(Theme.mono(22, .bold)); Text(model.stateChip) }
            Text("level \(model.level)").font(Theme.mono())
            Button("Quit Unturtle") { model.quit() }
            Text(model.privacyLine).font(Theme.mono(10))
        }
        .padding(14)
        .frame(width: 300)
    }
}
