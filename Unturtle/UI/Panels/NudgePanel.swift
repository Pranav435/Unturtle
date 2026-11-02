import SwiftUI

/// Levels 1–2: the corner nudge. Level 2 (the soft chime) adds a coral outline.
struct NudgePanel: View {
    let model: AppModel

    var body: some View {
        let chime = model.shownLevel == 2
        PanelCard(outline: chime ? Theme.coral : nil) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 14) {
                    Image("mascot-down")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 54, height: 34)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Copy.nudgeTitle)
                            .font(Theme.heading(17))
                            .foregroundStyle(Theme.ink)
                        Text(chime ? Copy.nudgeSubChime : Copy.nudgeSub)
                            .font(Theme.body(14))
                            .foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
                HStack(spacing: 18) {
                    Button(Copy.dismiss) { model.respond(.dismissNudge) }.a11yTitle(Copy.dismiss)
                        .buttonStyle(LinkButtonStyle())
                    Button(Copy.notSlouching) { model.respond(.notSlouching) }.a11yTitle(Copy.notSlouching)
                        .buttonStyle(LinkButtonStyle())
                        .foregroundStyle(Theme.muted)
                }
                .padding(.leading, 68)
            }
        }
    }
}
