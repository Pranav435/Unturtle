import SwiftUI
import UnturtleCore

/// The Today dashboard: header, current sit, today's numbers and the Day strip. One pane.
struct MainWindow: View {
    let model: AppModel
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.l) {
            header
            hero
            statGrid
            DayStrip(segments: model.daySegments)
            Spacer(minLength: 0)
            footer
        }
        .padding(Theme.xl)
        .frame(minWidth: 680, idealWidth: 720, minHeight: 540, idealHeight: 560)
        .background(Theme.windowBackground)
        .onExitCommand { dismissWindow(id: "main") }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: Theme.m) {
            HStack(spacing: Theme.s) {
                SharedTurtleGlyph(down: false, height: 24)
                Text(Copy.wordmark).font(Theme.wordmark(24))
            }
            .accessibilityElement(children: .combine)
            Spacer()
            SharedStatusPill(model: model)
            SharedPauseMenu(model: model)
        }
    }

    // MARK: Hero

    @ViewBuilder private var hero: some View {
        if model.mode == .calibrating {
            calibrationCard
        } else {
            sitCard
        }
    }

    private var sitCard: some View {
        let limit = Double(model.sitLimitMinutes * 60)
        let fraction = limit > 0 ? min(1, model.currentSit / limit) : 0
        return HStack(alignment: .bottom, spacing: Theme.xl) {
            VStack(alignment: .leading, spacing: Theme.s) {
                Text(Copy.currentSit).font(Theme.heading(13)).foregroundStyle(Theme.secondaryText)
                SitReadout(seconds: model.currentSit)
                ProgressView(value: fraction)
                    .tint(Theme.green)
                    .accessibilityLabel(Copy.currentSit)
                    .accessibilityValue(Copy.duration(model.currentSit))
                Text(Copy.sitLimitNote(model.sitLimitMinutes))
                    .font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
            }
            VStack(alignment: .trailing, spacing: Theme.s) {
                if model.mode == .consent || model.mode == .off {
                    Button(Copy.turnOnCamera + "…") { model.openConsent() }
                        .controlSize(.large)
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.green)
                } else {
                    Button { model.takeBreakNow() } label: {
                        Label(Copy.takeBreakNow, systemImage: "figure.walk")
                    }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.green)
                    .disabled(model.mode != .monitoring)
                }
            }
        }
        .padding(Theme.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.separator))
    }

    private var calibrationCard: some View {
        VStack(alignment: .leading, spacing: Theme.s) {
            Text(Copy.calibratingHeading).font(Theme.heading(13)).foregroundStyle(Theme.secondaryText)
            Text(Copy.calibrationTitle(model.calibrationStep, rebaseline: model.rebaselining))
                .font(Theme.title(22)).fixedSize(horizontal: false, vertical: true)
            ProgressView(value: model.calibrationFraction).tint(Theme.green)
                .accessibilityLabel("Calibration progress")
                .accessibilityValue("\(Int(model.calibrationFraction * 100)) percent")
            Text(model.calibrationText).font(Theme.digits(12)).foregroundStyle(Theme.secondaryText)
        }
        .padding(Theme.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.separator))
    }

    // MARK: Stats

    private var statGrid: some View {
        let s = model.stats
        return HStack(spacing: Theme.m) {
            StatTile(label: Copy.statSitting, value: Copy.duration(model.todaySitting))
            StatTile(label: Copy.statLongest, value: Copy.duration(model.longestSit))
            StatTile(label: Copy.statBreaks, value: "\(s.breaks)")
            StatTile(label: Copy.statSatUp, value: "\(s.corrected)")
            StatTile(label: Copy.statNudges, value: "\(s.prompts)")
        }
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            Label(Copy.privacyFooter, systemImage: "lock.fill")
            Spacer()
            Text(Copy.notMedical)
        }
        .font(Theme.body(12))
        .foregroundStyle(Theme.secondaryText)
    }
}

/// "38 min" or "1 h 12 min" in large tabular numerals.
struct SitReadout: View {
    let seconds: TimeInterval

    var body: some View {
        let total = max(0, Int(seconds / 60))
        let h = total / 60, m = total % 60
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if h > 0 {
                Text("\(h)").font(Theme.digits(56, .semibold))
                Text("h").font(Theme.heading(20)).foregroundStyle(Theme.secondaryText).padding(.trailing, 6)
            }
            Text("\(m)").font(Theme.digits(56, .semibold))
            Text("min").font(Theme.heading(20)).foregroundStyle(Theme.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.currentSit)
        .accessibilityValue(Copy.duration(seconds))
    }
}

struct StatTile: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(Theme.digits(22, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(Theme.body(12)).foregroundStyle(Theme.secondaryText).lineLimit(1)
        }
        .padding(Theme.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.separator))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }
}

/// Today as one horizontal bar, coloured by kind, with an hour axis and a legend.
struct DayStrip: View {
    let segments: [DaySegment]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.s) {
            Text(Copy.dayHeading).font(Theme.heading(13)).foregroundStyle(Theme.secondaryText)
            if segments.isEmpty {
                Text(Copy.dayEmpty).font(Theme.body(13)).foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            } else {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    strip(now: context.date)
                }
            }
            legend
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.dayHeading)
        .accessibilityValue(Copy.daySummary(segments))
    }

    private func strip(now: Date) -> some View {
        let cal = Calendar.current
        let nowSec = now.timeIntervalSince(cal.startOfDay(for: now))
        let first = segments.map(\.start).min() ?? nowSec
        let last = max(nowSec, segments.map(\.end).max() ?? nowSec)
        let lo = (first / 3600).rounded(.down) * 3600
        let hi = max((last / 3600).rounded(.up) * 3600, lo + 3 * 3600)
        let span = hi - lo
        let hours = Int((hi - lo) / 3600)
        let step = max(1, Int((Double(hours) / 6).rounded(.up)))
        return VStack(spacing: 4) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.secondary.opacity(0.14))
                    ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                        let x = (seg.start - lo) / span * g.size.width
                        let w = max(1.5, (seg.end - seg.start) / span * g.size.width)
                        Rectangle().fill(Theme.dayColor(seg.kind)).frame(width: w).offset(x: x)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .frame(height: 28)
            GeometryReader { g in
                ForEach(Array(stride(from: 0, through: hours, by: step)), id: \.self) { i in
                    let x = Double(i) * 3600 / span * g.size.width
                    Text(hourLabel(lo + Double(i) * 3600, cal: cal, now: now))
                        .font(Theme.digits(10)).foregroundStyle(Theme.secondaryText)
                        .fixedSize()
                        .position(x: min(max(x, 14), g.size.width - 14), y: 7)
                }
            }
            .frame(height: 14)
        }
    }

    private func hourLabel(_ sec: Double, cal: Calendar, now: Date) -> String {
        cal.startOfDay(for: now).addingTimeInterval(sec).formatted(.dateTime.hour())
    }

    private var legend: some View {
        let present = DaySegment.Kind.allCases.filter { k in segments.contains { $0.kind == k } }
        return HStack(spacing: Theme.m) {
            ForEach(present, id: \.self) { k in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 2).fill(Theme.dayColor(k)).frame(width: 10, height: 10)
                    Text(Copy.kindName(k)).font(Theme.body(11)).foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }
}
