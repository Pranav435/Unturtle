import SwiftUI

struct TodayWindow: View {
    let model: AppModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        @Bindable var m = model
        let s = model.stats
        let values = [s.prompts, s.breaks, s.snoozed, s.dismissed, s.wrong]
        VStack(alignment: .leading, spacing: Theme.l) {
            Text(Copy.todayTitle).font(Theme.title(26))

            HStack(alignment: .top, spacing: Theme.m) {
                ForEach(0..<5, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(values[i])").font(Theme.mono(38, .bold))
                        Text(Copy.statLabels[i]).font(Theme.body(13)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Copy.statLabels[i])
                    .accessibilityValue("\(values[i])")
                }
            }

            VStack(alignment: .leading, spacing: Theme.s) {
                Text(Copy.storedHeading).font(Theme.heading(15))
                let recent = Array(model.events.suffix(7).reversed())
                if recent.isEmpty {
                    Text(Copy.historyEmpty).font(Theme.body(13)).foregroundStyle(Theme.muted)
                        .padding(.vertical, 6)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(recent.enumerated()), id: \.offset) { _, e in
                            HStack(spacing: 0) {
                                Text(e.bucket).frame(width: 110, alignment: .leading)
                                Text("level \(e.level)").frame(width: 100, alignment: .leading)
                                Text(e.action.rawValue).frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .font(Theme.mono(12))
                            .padding(.vertical, 6)
                            .overlay(alignment: .bottom) { Rectangle().fill(Theme.paper2).frame(height: 1) }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .overlay(alignment: .top) { Rectangle().fill(Theme.paper2).frame(height: 1.5) }
                }
            }

            HStack {
                Toggle(Copy.keepHistory, isOn: $m.keepHistory).toggleStyle(.switch).tint(Theme.green)
                    .font(Theme.medium(14))
                Spacer()
                Button(Copy.deleteHistory) { model.deleteHistory() }.a11yTitle(Copy.deleteHistory)
                    .buttonStyle(SharedControlStyle())
            }

            Text(Copy.notAScore).font(Theme.body(12)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.xl + 4)
        .frame(width: 700, alignment: .leading)
        .background(Theme.paper)
        .onExitCommand { dismissWindow(id: "today") }
        .background {
            Button("") { dismissWindow(id: "today") }
                .keyboardShortcut(.cancelAction).opacity(0).accessibilityHidden(true).focusable(false)
        }
    }
}
