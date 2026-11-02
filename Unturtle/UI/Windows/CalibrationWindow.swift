import SwiftUI

struct CalibrationWindow: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            Text(Copy.calibrationTitle(model.calibrationStep, rebaseline: model.rebaselining)).font(Theme.title(22))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(Copy.calibrationBody(model.calibrationStep, rebaseline: model.rebaselining)).font(Theme.body(14))
                .fixedSize(horizontal: false, vertical: true)

            ProgressView(value: model.calibrationFraction)
                .tint(Theme.green)
                .padding(.top, Theme.xs)
                .accessibilityLabel("Calibration progress")
                .accessibilityValue("\(Int(model.calibrationFraction * 100)) percent")

            Text(model.calibrationText).font(Theme.digits(12)).foregroundStyle(Theme.secondaryText)

            if model.calibrationStep == .done, let hint = model.setupHint {
                VStack(alignment: .leading, spacing: 4) {
                    Label(Copy.setupHintHeading, systemImage: "lightbulb").font(Theme.heading(13))
                    Text(Copy.setupHint(hint)).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(Theme.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.separator))
                .accessibilityElement(children: .combine)

                HStack {
                    Spacer()
                    Button(Copy.setupHintOK) { model.dismissSetupHint() }
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding(Theme.xl + 4)
        .frame(width: 460, alignment: .leading)
        .background(Theme.windowBackground)
    }
}
