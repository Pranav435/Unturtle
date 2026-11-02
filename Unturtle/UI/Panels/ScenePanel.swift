import SwiftUI

/// The Camera moved prompt (DECISIONS 24): re-baseline, or keep the Baseline.
struct ScenePanel: View {
    let model: AppModel

    var body: some View {
        PanelCard(width: 360) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Copy.sceneTitle(model.scenePrompt ?? .moved))
                        .font(Theme.heading(17))
                        .foregroundStyle(Color.primary)
                        .accessibilityAddTraits(.isHeader)
                    Text(Copy.sceneBody)
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                HStack(spacing: 0) {
                    Button(Copy.rebaseline) { model.rebaseline() }.a11yTitle(Copy.rebaseline)
                        .buttonStyle(PrimaryButtonStyle())
                    Button(Copy.keepBaseline) { model.keepBaseline() }.a11yTitle(Copy.keepBaseline)
                        .buttonStyle(QuietButtonStyle())
                }
            }
        }
    }
}
