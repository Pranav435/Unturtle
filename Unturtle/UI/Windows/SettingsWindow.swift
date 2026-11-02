import SwiftUI
import UnturtleCore

/// The native Settings scene (⌘,): six tabs.
struct SettingsView: View {
    let model: AppModel

    var body: some View {
        TabView {
            GeneralTab(model: model)
                .tabItem { Label(Copy.tabGeneral, systemImage: "gearshape") }
            CameraTab(model: model)
                .tabItem { Label(Copy.tabCamera, systemImage: "camera") }
            PromptsTab(model: model)
                .tabItem { Label(Copy.tabPrompts, systemImage: "bell") }
            BreaksTab(model: model)
                .tabItem { Label(Copy.tabBreaks, systemImage: "figure.cooldown") }
            PrivacyTab(model: model)
                .tabItem { Label(Copy.tabPrivacy, systemImage: "hand.raised") }
            AboutTab()
                .tabItem { Label(Copy.tabAbout, systemImage: "info.circle") }
        }
        .frame(width: 540, height: 520)
    }
}

private struct GeneralTab: View {
    let model: AppModel

    var body: some View {
        @Bindable var m = model
        Form {
            Section {
                Toggle(Copy.launchAtLogin, isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
                Toggle(isOn: $m.chime) {
                    Text(Copy.chime)
                    Text(Copy.chimeNote)
                }
                Toggle(Copy.breakMusic, isOn: $m.breakMusic)
            }
            Section(Copy.workHours) {
                Toggle(Copy.workHoursOn, isOn: $m.workHours.enabled)
                if m.workHours.enabled {
                    HStack(spacing: 6) {
                        ForEach(Self.weekdayOrder, id: \.self) { d in
                            Toggle(Calendar.current.veryShortStandaloneWeekdaySymbols[d - 1], isOn: Binding(
                                get: { m.workHours.weekdays.contains(d) },
                                set: { on in if on { m.workHours.weekdays.insert(d) } else { m.workHours.weekdays.remove(d) } }))
                                .toggleStyle(.button)
                                .accessibilityLabel(Calendar.current.standaloneWeekdaySymbols[d - 1])
                        }
                    }
                    DatePicker(Copy.workStart, selection: timeBinding(\.start), displayedComponents: .hourAndMinute)
                    DatePicker(Copy.workEnd, selection: timeBinding(\.end), displayedComponents: .hourAndMinute)
                    Text(Copy.workHoursNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .formStyle(.grouped)
    }

    /// Monday first, following the calendar's first weekday.
    private static var weekdayOrder: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    private func timeBinding(_ key: WritableKeyPath<WorkHours, Int>) -> Binding<Date> {
        Binding(
            get: {
                let minutes = model.workHours[keyPath: key]
                return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                var w = model.workHours
                w[keyPath: key] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
                model.workHours = w
            })
    }
}

private struct CameraTab: View {
    let model: AppModel
    @State private var local: [AppModel.CameraOption] = CameraList.available()
    @State private var watcher: CameraWatcher?

    private var options: [AppModel.CameraOption] { model.cameras.isEmpty ? local : model.cameras }

    var body: some View {
        Form {
            Section {
                Picker(Copy.cameraPicker, selection: Binding(get: { model.selectedCameraID }, set: { model.selectCamera($0) })) {
                    Text(Copy.systemDefault).tag(String?.none)
                    ForEach(options) { Text($0.name).tag(String?.some($0.id)) }
                }
                Text(Copy.cameraNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
            }
            Section {
                HStack {
                    Button(Copy.recalibrate) { model.recalibrate() }
                        .disabled(!model.isLive && model.mode != .consent && model.mode != .off)
                    Button(Copy.rebaselineButton) { model.rebaseline() }
                        .disabled(model.mode != .monitoring)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            local = CameraList.available()
            watcher = CameraWatcher { local = CameraList.available() }
        }
        .onDisappear { watcher?.stop(); watcher = nil }
    }
}

private struct PromptsTab: View {
    let model: AppModel
    @State private var customizing = false

    var body: some View {
        @Bindable var m = model
        Form {
            Section {
                Picker(Copy.howOften, selection: Binding(
                    get: { model.timing.preset },
                    set: { p in if let p { model.timing = .preset(p) } else { customizing = true } })) {
                    ForEach(PromptTiming.Preset.allCases, id: \.self) { Text(Copy.presetName($0)).tag(PromptTiming.Preset?.some($0)) }
                    Text(Copy.custom).tag(PromptTiming.Preset?.none)
                }
                .pickerStyle(.segmented)
                Text(Copy.howOftenNote(model.timing.preset)).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
                DisclosureGroup(Copy.customize, isExpanded: $customizing) {
                    menu(Copy.nudgeAfter, \.nudgeAfter, PromptTiming.nudgeChoices)
                    menu(Copy.chimeAfter, \.chimeAfter, PromptTiming.chimeChoices)
                    menu(Copy.inviteAfter, \.inviteAfter, PromptTiming.inviteChoices)
                    menu(Copy.inviteGap, \.inviteGap, PromptTiming.gapChoices)
                    menu(Copy.quietAfterBreak, \.quietAfterBreak, PromptTiming.quietAfterBreakChoices)
                    menu(Copy.laterLasts, \.later, PromptTiming.laterChoices)
                    menu(Copy.nudgeQuiet, \.nudgeQuiet, PromptTiming.nudgeQuietChoices)
                    menu(Copy.breakQuiet, \.breakQuiet, PromptTiming.breakQuietChoices)
                    Text(Copy.customizeNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
                }
                Toggle(isOn: $m.enduranceInvites) {
                    Text(Copy.enduranceInvites)
                    Text(Copy.enduranceInvitesNote)
                }
            }
            Section {
                Toggle(isOn: $m.holdDuringCalls) {
                    Text(Copy.holdDuringCalls)
                    Text(Copy.holdDuringCallsNote)
                }
                Toggle(Copy.holdWhenSomeoneNear, isOn: $m.holdWhenSomeoneNear)
                Toggle(Copy.edgeGlow, isOn: $m.edgeGlow)
                Text(Copy.hotkeyNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
            }
            if !model.lines.isEmpty {
                Section(Copy.linesHeading) {
                    ForEach(Posture.allCases, id: \.self) { p in
                        LabeledContent(p.name, value: lineText(p))
                    }
                    Text(Copy.linesNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
                    HStack {
                        Button(Copy.undoLoosening) { model.undoLoosening() }
                        Button(Copy.resetLoosening) { model.resetLoosening() }
                    }
                    .disabled(model.loosening.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
    }

    /// One Customize menu. VoiceOver reads it as "Nudge after slouching for, 20 seconds".
    private func menu(_ title: String, _ key: WritableKeyPath<PromptTiming, Double>, _ choices: [Double]) -> some View {
        Picker(title, selection: Binding(get: { model.timing[keyPath: key] }, set: { model.timing[keyPath: key] = $0 })) {
            ForEach(choices, id: \.self) { Text(Copy.timeChoice($0)).tag($0) }
        }
    }

    private func menu(_ title: String, _ key: WritableKeyPath<PromptTiming, Double?>, _ choices: [Double?]) -> some View {
        Picker(title, selection: Binding(get: { model.timing[keyPath: key] }, set: { model.timing[keyPath: key] = $0 })) {
            ForEach(choices, id: \.self) { Text(Copy.timeChoice($0)).tag($0) }
        }
    }

    /// "12%", or "15% · loosened ×1".
    private func lineText(_ p: Posture) -> String {
        let steps = model.loosening.filter { $0 == p }.count
        let line = p.format(model.lines[p] ?? p.defaultLine)
        return steps > 0 ? "\(line) · loosened ×\(steps)" : line
    }
}

/// Phase 5: the sit limit, break length, hold length, seated only and the moves the planner may pick.
private struct BreaksTab: View {
    let model: AppModel

    var body: some View {
        @Bindable var m = model
        Form {
            Section {
                LabeledContent(Copy.sitLimit) {
                    HStack {
                        Slider(value: Binding(get: { Double(m.sitLimitMinutes) }, set: { m.sitLimitMinutes = Int($0.rounded()) }),
                               in: 20...90, step: 5) { Text(Copy.sitLimit) }
                            .frame(width: 160)
                        Text(Copy.minutes(m.sitLimitMinutes)).font(Theme.digits(13)).frame(width: 56, alignment: .trailing)
                    }
                }
            }
            Section {
                Picker(Copy.breakLength, selection: $m.breakPrefs.length) {
                    ForEach(BreakPrefs.Length.allCases, id: \.self) { Text(Copy.lengthName($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                Text(Copy.breakLengthNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
                Picker(Copy.holdLength, selection: $m.breakPrefs.hold) {
                    ForEach(BreakPrefs.HoldLength.allCases, id: \.self) { Text(Copy.holdName($0)).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle(isOn: $m.breakPrefs.seatedOnly) {
                    Text(Copy.seatedOnly)
                    Text(Copy.seatedOnlyNote)
                }
                .disabled(!model.breakPrefs.seatedOnly && !model.breakPrefs.canGoSeatedOnly)
            }
            Section(Copy.movesHeading) {
                ForEach(MoveGroup.allCases, id: \.self) { g in
                    Toggle(Copy.groupName(g), isOn: Binding(
                        get: { !model.breakPrefs.off.contains(g) },
                        set: { on in if on { model.breakPrefs.off.remove(g) } else { model.breakPrefs.off.insert(g) } }))
                        .disabled(model.breakPrefs.isLocked(g) || (g.standing && model.breakPrefs.seatedOnly))
                }
                Text(Copy.movesNote).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
            }
        }
        .formStyle(.grouped)
    }
}

private struct PrivacyTab: View {
    let model: AppModel
    @State private var confirmDelete = false

    var body: some View {
        @Bindable var m = model
        Form {
            Section {
                Toggle(Copy.keepHistory, isOn: $m.keepHistory)
            }
            Section(Copy.storedHeading) {
                ForEach(Copy.storedItems, id: \.self) { Label($0, systemImage: "checkmark") }
                Label(Copy.notStored, systemImage: "xmark")
            }
            Section {
                Button(Copy.deleteHistory, role: .destructive) { confirmDelete = true }
                    .confirmationDialog(Copy.deleteHistory + "?", isPresented: $confirmDelete) {
                        Button(Copy.deleteHistory, role: .destructive) { model.deleteHistory() }
                    }
            }
        }
        .formStyle(.grouped)
    }
}

private struct AboutTab: View {
    var body: some View {
        VStack(spacing: Theme.m) {
            SharedTurtleGlyph(down: false, height: 44)
            Text(Copy.wordmark).font(Theme.wordmark(28))
            VStack(spacing: 2) {
                Text(Copy.team).font(Theme.heading(14))
                ForEach(Copy.members, id: \.self) { Text($0).font(Theme.body(13)).foregroundStyle(Theme.secondaryText) }
            }
            .accessibilityElement(children: .combine)
            Text(Copy.aid).font(Theme.body(12)).foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
