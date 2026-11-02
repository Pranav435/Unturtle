import SwiftUI

/// Level 3: the break suggestion.
struct BreakCardPanel: View {
    let model: AppModel

    var body: some View {
        PanelCard(width: 392) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Copy.breakTitle)
                        .font(Theme.title(21))
                        .tracking(-0.3)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(Copy.breakSub(model.promptPosture))
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)

                HStack(spacing: 0) {
                    Button(Copy.startBreak) { model.startBreak() }.a11yTitle(Copy.startBreak)
                        .buttonStyle(PrimaryButtonStyle())
                    Button(Copy.later) { model.respond(.later) }.a11yTitle(Copy.later)
                        .buttonStyle(QuietButtonStyle())
                    Button(Copy.dismiss) { model.respond(.dismissBreak) }.a11yTitle(Copy.dismiss)
                        .buttonStyle(QuietButtonStyle())
                }
                .padding(.top, 16)

                Button(Copy.why) { model.toggleWhy() }.a11yTitle(Copy.why)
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
