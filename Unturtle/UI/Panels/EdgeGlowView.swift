import SwiftUI

/// A 6 pt coral edge around the screen. Click-through; the controller sizes the window.
struct EdgeGlowView: View {
    var body: some View {
        Rectangle()
            .strokeBorder(Theme.coral.opacity(0.75), lineWidth: 6)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
