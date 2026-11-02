import SwiftUI
import UnturtleCore

/// Level 3: the Break invite. One 20-second ask, worded by why it came.
struct InvitePanel: View {
    let model: AppModel

    private var title: String {
        switch model.inviteReason {
        case .longSit(let minutes): Copy.inviteTitleLongSit(minutes)
        case .endurance: Copy.inviteTitleEndurance
        case .manual: Copy.inviteTitleManual
        case .posture, nil: Copy.inviteTitlePosture
        }
    }

    private var subtitle: String {
        switch model.inviteReason {
        case .posture(let p): Copy.inviteSubPosture(p)
        case .longSit: Copy.inviteSubLongSit
        case .endurance, .manual: Copy.inviteSubEndurance
        case nil: Copy.inviteSubPosture(model.promptPosture)
        }
    }

    var body: some View {
        PanelCard(width: 392) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(Theme.title(21))
                        .tracking(-0.3)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)

                HStack(spacing: 0) {
                    Button(Copy.inviteStart) { model.startBreak() }.a11yTitle(Copy.inviteStart)
                        .buttonStyle(PrimaryButtonStyle())
                    Button(Copy.inviteLater) { model.respond(.later) }.a11yTitle(Copy.inviteLater)
                        .buttonStyle(QuietButtonStyle())
                    Button(Copy.inviteDismiss) { model.respond(.dismissBreak) }.a11yTitle(Copy.inviteDismiss)
                        .buttonStyle(QuietButtonStyle())
                }
                .padding(.top, 16)

                Button(Copy.inviteWhy) { model.toggleWhy() }.a11yTitle(Copy.inviteWhy)
                    .buttonStyle(LinkButtonStyle())
                    .font(Theme.medium(13))
                    .padding(.top, 12)
                    .accessibilityValue(model.whyExpanded ? "expanded" : "collapsed")

                if model.whyExpanded {
                    Text(model.reason)
                        .font(Theme.body(13))
                        .foregroundStyle(Theme.ink)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .padding(.top, 10)
                }
            }
        }
    }
}
