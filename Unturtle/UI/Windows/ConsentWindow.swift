import SwiftUI

struct ConsentWindow: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            SharedTurtleGlyph(down: false, height: 40)
            Text(Copy.consentTitle).font(Theme.title(24))
            Text(Copy.consentBody).font(Theme.body(14))
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: Theme.s) {
                ForEach(Array(Copy.consentFacts.enumerated()), id: \.offset) { _, fact in
                    Label {
                        Text(fact).font(Theme.body(13)).fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, Theme.xs)

            Text(Copy.notAScore).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if model.cameraDenied {
                Text(Copy.cameraDenied)
                    .font(Theme.body(13)).foregroundStyle(Theme.coralInk)
                    .fixedSize(horizontal: false, vertical: true)
                Button(Copy.openCameraSettings) { model.openCameraSettings() }
            }

            HStack(spacing: Theme.s) {
                Spacer()
                Button(Copy.notNow) { model.notNow() }
                Button(Copy.turnOnCamera) { model.turnOnCamera() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.green)
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
            .padding(.top, Theme.s)
        }
        .padding(Theme.xl + 4)
        .frame(width: 460, alignment: .leading)
        .background(Theme.windowBackground)
    }
}
