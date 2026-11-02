import SwiftUI

/// Left: status and controls. Right: Inside Unturtle (decision 4).
struct MainWindow: View {
    let model: AppModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        HStack(spacing: 0) {
            leftColumn
                .frame(width: 400)
            Rectangle().fill(Theme.line).frame(width: 1)
            InsideUnturtleColumn(model: model)
                .frame(minWidth: 480, maxWidth: .infinity)
        }
        .frame(minWidth: 900, minHeight: 640)
        .background(Theme.paper)
        .onExitCommand { dismissWindow(id: "main") }
        .background {
            Button("") { dismissWindow(id: "main") }
                .keyboardShortcut(.cancelAction).opacity(0).accessibilityHidden(true).focusable(false)
        }
    }

    private var leftColumn: some View {
        VStack(alignment: .leading, spacing: Theme.l) {
            HStack(spacing: Theme.s) {
                SharedTurtleGlyph(down: false, height: 28)
                Text("Unturtle").font(Theme.title(24))
            }
            .accessibilityElement(children: .combine)

            SharedStatusPill(model: model)

            if model.demo {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.clockLabel).font(Theme.mono(18, .bold))
                    Text(model.timingLabel).font(Theme.mono(11)).foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
            } else {
                Text(model.clockLabel).font(Theme.mono(18, .bold))
            }

            SharedDriftReadout(model: model, size: 40)

            if model.mode == .calibrating {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: model.calibrationFraction).tint(Theme.shell)
                    Text(model.calibrationText).font(Theme.mono(11)).foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
            }

            SharedPromptSection(model: model)

            SharedControls(model: model, showInside: false)

            Spacer(minLength: 0)

            todayRow

            Text(model.privacyLine)
                .font(Theme.mono(10)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.xl)
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }

    private var todayRow: some View {
        let values = model.todayValues
        return VStack(alignment: .leading, spacing: Theme.s) {
            Text(Copy.todayTitle).font(Theme.mono(11, .bold)).foregroundStyle(Theme.muted).textCase(.uppercase)
            // Two rows of three: six labels side by side break words in this column.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.s, alignment: .topLeading), count: 3),
                      alignment: .leading, spacing: Theme.s) {
                ForEach(0..<values.count, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(values[i])").font(Theme.mono(22, .bold))
                        Text(Copy.statLabels[i]).font(Theme.body(10.5)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Copy.statLabels[i])
                    .accessibilityValue("\(values[i])")
                }
            }
        }
    }
}
