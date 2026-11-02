import SwiftUI

struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        Image(model.menuBarGlyph)
            .accessibilityLabel(model.menuBarAccessibilityLabel)
    }
}
