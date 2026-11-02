import SwiftUI

// Phase 3 placeholders. The panels agent replaces this file.

struct NudgePanel: View {
    let model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Copy.nudgeTitle).font(Theme.heading())
            Text(model.shownLevel == 2 ? Copy.nudgeSubChime : Copy.nudgeSub).font(Theme.body())
            HStack {
                Button(Copy.dismiss) { model.respond(.dismissNudge) }
                Button(Copy.notSlouching) { model.respond(.notSlouching) }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }
}

struct BreakCardPanel: View {
    let model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Copy.breakTitle).font(Theme.heading())
            Text(Copy.breakSub).font(Theme.body())
            HStack {
                Button(Copy.startBreak) { model.startBreak() }
                Button(Copy.later) { model.respond(.later) }
                Button(Copy.dismiss) { model.respond(.dismissBreak) }
            }
            Button(Copy.why) { model.toggleWhy() }
            if model.whyExpanded { Text(model.reason).font(Theme.body(13)) }
        }
        .padding(14)
        .frame(width: 340)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }
}

struct BreakingPanel: View {
    let model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(model.breakTracker?.title ?? Copy.breakingTitle).font(Theme.heading())
            Text(model.breakTracker?.countdown ?? "2:00").font(Theme.mono(20))
            HStack {
                Button(Copy.tookBreak) { model.endBreak(took: true) }.keyboardShortcut(.defaultAction)
                Button(Copy.skip) { model.endBreak(took: false) }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }
}

struct ToastPanel: View {
    let toast: ToastText
    var body: some View {
        Text(toast.text).font(Theme.medium()).padding(12)
            .background(Theme.ink, in: RoundedRectangle(cornerRadius: 10)).foregroundStyle(Theme.paper)
    }
}

struct EdgeGlowView: View {
    var body: some View { Rectangle().strokeBorder(Theme.coral, lineWidth: 6) }
}
