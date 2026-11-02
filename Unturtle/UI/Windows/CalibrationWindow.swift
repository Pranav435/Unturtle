import SwiftUI

struct CalibrationWindow: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.m) {
            Text(Copy.calibrationTitle(model.calibrationStep, rebaseline: model.rebaselining)).font(Theme.title(24))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(Copy.calibrationBody(model.calibrationStep, rebaseline: model.rebaselining)).font(Theme.body(15))
                .fixedSize(horizontal: false, vertical: true)

            ZStack(alignment: .leading) {
                Capsule().fill(Theme.paper2)
                GeometryReader { g in
                    Capsule().fill(Theme.shell).frame(width: g.size.width * model.calibrationFraction)
                }
            }
            .frame(height: 12)
            .padding(.top, Theme.s)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Calibration progress")
            .accessibilityValue("\(Int(model.calibrationFraction * 100)) percent")

            Text(model.calibrationText).font(Theme.mono(12)).foregroundStyle(Theme.muted)
        }
        .padding(Theme.xl + 4)
        .frame(width: 460, alignment: .leading)
        .background(Theme.paper)
    }
}
