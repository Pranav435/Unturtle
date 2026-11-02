import SwiftUI

/// A small material pill. PanelController removes it after 2.6 s.
struct ToastPanel: View {
    let toast: ToastText

    var body: some View {
        Text(toast.text)
            .fixedSize()
            .font(Theme.medium(14))
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.regularMaterial, in: Capsule())
            .shadow(color: .black.opacity(0.16), radius: 12, x: 0, y: 5)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .accessibilityElement(children: .combine)
    }
}
