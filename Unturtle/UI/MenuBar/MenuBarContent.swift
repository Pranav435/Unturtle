import SwiftUI

/// The menu bar popover: status, drift, the current prompt, controls, privacy line.
struct MenuBarContent: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            SharedStatusPill(model: model)

            SharedDriftReadout(model: model, size: 30)

            if model.mode == .calibrating {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: model.calibrationFraction).tint(Theme.shell)
                    Text(model.calibrationText).font(Theme.mono(11)).foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
            }

            SharedPromptSection(model: model)

            Divider()
            SharedControls(model: model)
            Divider()

            Text(model.privacyLine)
                .font(Theme.mono(10))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.l)
        .frame(width: 320, alignment: .leading)
        .background(Theme.paper)
    }
}
