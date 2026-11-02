import SwiftUI

// Phase 3 placeholders. The windows agent replaces this file.

struct MainWindow: View {
    let model: AppModel
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(model.statusText).font(Theme.title())
                Text(model.driftText + "  " + model.stateChip).font(Theme.mono(28, .bold))
                Text("level \(model.level)  ·  \(model.clockLabel)  ·  \(model.timingLabel)").font(Theme.mono())
                Text(model.privacyLine).font(Theme.mono(11))
                ForEach(Array(model.log.suffix(5).enumerated()), id: \.offset) { _, e in
                    Text("\(model.label(e.now))  \(e.text)").font(Theme.mono(11)).fontWeight(e.hi ? .bold : .regular)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack {
                CameraPreviewView(model: model).frame(width: 480, height: 270)
                Text(model.cameraLabel).font(Theme.mono(11))
            }
        }
        .padding(20)
        .frame(minWidth: 900, minHeight: 500)
        .background(Theme.paper)
    }
}

struct ConsentWindow: View {
    let model: AppModel
    var body: some View {
        VStack(spacing: 12) {
            Text(Copy.consentTitle).font(Theme.title())
            Text(Copy.consentBody).font(Theme.body())
            HStack {
                Button(Copy.turnOnCamera) { model.turnOnCamera() }.keyboardShortcut(.defaultAction)
                Button(Copy.notNow) { model.notNow() }
            }
            if model.cameraDenied { Text(Copy.cameraDenied) }
        }
        .padding(24).frame(width: 420)
    }
}

struct CalibrationWindow: View {
    let model: AppModel
    var body: some View {
        VStack(spacing: 12) {
            Text(Copy.calibrationTitle).font(Theme.title())
            ProgressView(value: model.calibrationFraction)
            Text(model.calibrationText).font(Theme.mono())
        }
        .padding(24).frame(width: 420)
    }
}

struct TodayWindow: View {
    let model: AppModel
    var body: some View {
        VStack { Text(Copy.todayTitle).font(Theme.title()); Text("prompts \(model.stats.prompts)") }.padding(24)
    }
}

struct SettingsWindow: View {
    let model: AppModel
    var body: some View {
        @Bindable var m = model
        Form { Toggle("Sound (chime)", isOn: $m.sound) }.padding(24)
    }
}
