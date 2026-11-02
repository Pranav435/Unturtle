import SwiftUI

struct ConsentWindow: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            SharedTurtleGlyph(down: false, height: 44)
            Text(Copy.consentTitle).font(Theme.title(26))
            Text(Copy.consentBody).font(Theme.body(15))
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(Copy.consentFacts.enumerated()), id: \.offset) { i, fact in
                    VStack(alignment: .leading, spacing: 0) {
                        if i > 0 { Rectangle().fill(Theme.paper2).frame(height: 1) }
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(Theme.shell).frame(width: 8, height: 8)
                            Text(fact).font(Theme.body(14)).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 9)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, Theme.xs)

            if model.cameraDenied {
                Text(Copy.cameraDenied)
                    .font(Theme.body(13)).foregroundStyle(Theme.coralInk)
                    .fixedSize(horizontal: false, vertical: true)
                Button(Copy.openCameraSettings) { model.openCameraSettings() }.a11yTitle(Copy.openCameraSettings)
                    .buttonStyle(LinkButtonStyle())
            }

            HStack(spacing: Theme.s) {
                Button(Copy.turnOnCamera) { model.turnOnCamera() }.a11yTitle(Copy.turnOnCamera)
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                Button(Copy.notNow) { model.notNow() }.a11yTitle(Copy.notNow)
                    .buttonStyle(QuietButtonStyle())
            }
            .padding(.top, Theme.s)
        }
        .padding(Theme.xl + 4)
        .frame(width: 460, alignment: .leading)
        .background(Theme.paper)
    }
}
