import SwiftUI

struct SettingsWindow: View {
    let model: AppModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        @Bindable var m = model
        VStack(alignment: .leading, spacing: Theme.l) {
            Text("Settings").font(Theme.title(24))

            VStack(alignment: .leading, spacing: Theme.m) {
                Toggle("Sound (chime)", isOn: $m.sound)
                Toggle(Copy.keepHistory, isOn: $m.keepHistory)
                Toggle("Launch at login", isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
                Toggle("Edge glow", isOn: $m.edgeGlow)
            }
            .toggleStyle(.switch)
            .tint(Theme.green)
            .font(Theme.medium(14))

            Text("⌃⇧U acts on the current prompt from any app.")
                .font(Theme.body(13)).foregroundStyle(Theme.muted)

            Rectangle().fill(Theme.line).frame(height: 1)

            VStack(alignment: .leading, spacing: 4) {
                Text(Copy.team).font(Theme.heading(15))
                ForEach(Copy.members, id: \.self) { Text($0).font(Theme.body(13)) }
                Text(Copy.aid).font(Theme.body(12)).foregroundStyle(Theme.muted).padding(.top, 4)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(Theme.xl + 4)
        .frame(width: 420, alignment: .leading)
        .background(Theme.paper)
        .onExitCommand { dismissWindow(id: "settings") }
        .background {
            Button("") { dismissWindow(id: "settings") }
                .keyboardShortcut(.cancelAction).opacity(0).accessibilityHidden(true).focusable(false)
        }
    }
}
