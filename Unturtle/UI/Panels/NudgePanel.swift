import SwiftUI

/// Levels 1–2: the corner nudge, naming the Posture. Level 2 (the soft chime) adds a coral outline.
/// When the user sits back up it reads "Back to your baseline" for 2 s.
struct NudgePanel: View {
    let model: AppModel

    var body: some View {
        let back = model.backNote
        let chime = model.shownLevel == 2 && !back
        PanelCard(outline: chime ? Theme.coral : nil) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 14) {
                    Image(back ? "mascot-up" : "mascot-down")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 54, height: 34)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(back ? Copy.backTitle : Copy.nudgeTitle(model.promptPosture))
                            .font(Theme.heading(17))
                            .foregroundStyle(Color.primary)
                        if !back {
                            Text(chime ? Copy.nudgeSubChime : Copy.nudgeSub(model.promptPosture))
                                .font(Theme.body(14))
                                .foregroundStyle(Theme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if !back {
                    HStack(spacing: 18) {
                        Button(Copy.dismiss) { model.respond(.dismissNudge) }.a11yTitle(Copy.dismiss)
                            .buttonStyle(LinkButtonStyle())
                        Button(Copy.notSlouching) { model.respond(.notSlouching) }.a11yTitle(Copy.notSlouching)
                            .buttonStyle(LinkButtonStyle())
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .padding(.leading, 68)
                }
            }
        }
    }
}
