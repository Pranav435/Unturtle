import SwiftUI

/// The turtle template glyph plus the sit time ("38m", "paused", "on a call") in fixed-width digits.
struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 4) {
            Image(model.menuBarGlyph)
            if !model.menuBarText.isEmpty {
                Text(model.menuBarText).monospacedDigit()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.menuBarAccessibilityLabel)
    }
}
