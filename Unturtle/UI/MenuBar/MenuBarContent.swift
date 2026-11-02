import SwiftUI

/// The menu bar popover: status, current sit, the current prompt, and controls.
struct MenuBarContent: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            HStack {
                SharedStatusPill(model: model)
                Spacer()
            }

            if model.mode == .calibrating {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: model.calibrationFraction).tint(Theme.green)
                    Text(model.calibrationText).font(Theme.digits(11)).foregroundStyle(Theme.secondaryText)
                }
                .accessibilityElement(children: .combine)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text(Copy.currentSit).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                    Spacer()
                    Text(Copy.duration(model.currentSit)).font(Theme.digits(17, .semibold))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Copy.currentSit)
                .accessibilityValue(Copy.duration(model.currentSit))
            }

            SharedPromptSection(model: model)

            HStack {
                Button { model.takeBreakNow() } label: {
                    Label(Copy.takeBreakNow, systemImage: "figure.walk")
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.green)
                .disabled(model.mode != .monitoring)
                Spacer()
                SharedPauseMenu(model: model)
            }
            .controlSize(.regular)

            Divider()

            VStack(alignment: .leading, spacing: 2) {
                MenuRow(title: Copy.openUnturtle) { model.openMain() }
                SettingsLink { Text(Copy.settingsEllipsis).frame(maxWidth: .infinity, alignment: .leading) }
                    .buttonStyle(MenuRowStyle())
                    .simultaneousGesture(TapGesture().onEnded { NSApp.activate() })
                MenuRow(title: Copy.quit) { model.quit() }
            }
        }
        .padding(Theme.l)
        .frame(width: 320, alignment: .leading)
    }
}

private struct MenuRow: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { Text(title).frame(maxWidth: .infinity, alignment: .leading) }
            .buttonStyle(MenuRowStyle())
    }
}

/// A plain full-width row that highlights on hover, like a menu item.
private struct MenuRowStyle: ButtonStyle {
    @State private var hover = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(13))
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(hover || configuration.isPressed ? Color.primary.opacity(0.1) : .clear,
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .contentShape(Rectangle())
            .onHover { hover = $0 }
    }
}
