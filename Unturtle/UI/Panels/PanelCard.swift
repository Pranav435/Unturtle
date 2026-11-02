import SwiftUI

/// Shared card chrome for the corner panels: material card, 14 pt corners, a soft neutral shadow
/// inside padding so the hosting window never clips it. No entry animation (PanelController fades).
struct PanelCard<Content: View>: View {
    var width: CGFloat = 372
    var outline: Color? = nil
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(width: width, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay {
                if let outline {
                    RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                        .strokeBorder(outline, lineWidth: 2)
                }
            }
            .shadow(color: .black.opacity(0.16), radius: 14, x: 0, y: 6)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 32)
    }
}
