import SwiftUI
import UnturtleCore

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
                Toggle(Copy.holdWhenSomeoneNear, isOn: $m.holdWhenSomeoneNear)
            }
            .toggleStyle(.switch)
            .tint(Theme.green)
            .font(Theme.medium(14))

            Text("⌃⇧U acts on the current prompt from any app.")
                .font(Theme.body(13)).foregroundStyle(Theme.muted)

            if !model.lines.isEmpty {
                Rectangle().fill(Theme.line).frame(height: 1)
                VStack(alignment: .leading, spacing: Theme.s) {
                    Text(Copy.linesHeading).font(Theme.heading(15)).accessibilityAddTraits(.isHeader)
                    Text(Copy.linesNote).font(Theme.body(12)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(Posture.allCases, id: \.self) { p in
                        HStack {
                            Text(p.name)
                            Spacer()
                            Text(lineText(p)).foregroundStyle(Theme.muted)
                        }
                        .font(Theme.body(13))
                        .accessibilityElement(children: .combine)
                    }
                    HStack(spacing: Theme.s) {
                        Button(Copy.undoLoosening) { model.undoLoosening() }.a11yTitle(Copy.undoLoosening)
                        Button(Copy.resetLoosening) { model.resetLoosening() }.a11yTitle(Copy.resetLoosening)
                    }
                    .buttonStyle(SharedControlStyle())
                    .disabled(model.loosening.isEmpty)
                }
            }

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

    /// "12%", or "15% · loosened ×1".
    private func lineText(_ p: Posture) -> String {
        let steps = model.loosening.filter { $0 == p }.count
        let line = p.format(model.lines[p] ?? p.defaultLine)
        return steps > 0 ? "\(line) · loosened ×\(steps)" : line
    }
}
