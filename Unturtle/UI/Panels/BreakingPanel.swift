import SwiftUI
import UnturtleCore

/// Level 4: the break in progress, then "Welcome back. Take one?".
struct BreakingPanel: View {
    let model: AppModel
    @AccessibilityFocusState private var titleFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let tracker = model.breakTracker
        PanelCard(width: 392) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(tracker?.title ?? Copy.breakingTitle)
                        .font(Theme.title(21))
                        .tracking(-0.3)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($titleFocused)
                    Spacer(minLength: 8)
                    Text(tracker?.countdown ?? "2:00")
                        .font(Theme.mono(24, .bold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.accent)
                }

                (Text(Copy.breakingIdeas + " ") + Text(Copy.breakingSeated).foregroundStyle(Theme.muted))
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.ink)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)

                VStack(alignment: .leading, spacing: 4) {
                    signalRow("Stood up", done: tracker?.stood ?? false)
                    signalRow("Away from the desk", done: tracker?.away ?? false)
                    signalRow("Back in your seat", done: tracker?.back ?? false)
                    Text(Copy.breakingFine)
                        .font(Theme.body(12))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                .padding(.top, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
                .padding(.top, 14)

                HStack(spacing: 4) {
                    Button(Copy.tookBreak) { model.endBreak(took: true) }.a11yTitle(Copy.tookBreak)
                        .buttonStyle(PrimaryButtonStyle())
                        .keyboardShortcut(.defaultAction)
                    Button(Copy.skip) { model.endBreak(took: false) }.a11yTitle(Copy.skip)
                        .buttonStyle(QuietButtonStyle())
                }
                .padding(.top, 16)
            }
        }
        .onAppear { titleFocused = true }
    }

    private func signalRow(_ text: String, done: Bool) -> some View {
        HStack(spacing: 10) {
            Circle()
                .strokeBorder(done ? Theme.green : Theme.muted, lineWidth: 2)
                .background(Circle().fill(done ? Theme.green : .clear))
                .frame(width: 18, height: 18)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: done)
            Text(text)
                .font(Theme.medium(14))
                .foregroundStyle(done ? Theme.ink : Theme.muted)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(text), \(done ? "done" : "not yet")")
    }
}
