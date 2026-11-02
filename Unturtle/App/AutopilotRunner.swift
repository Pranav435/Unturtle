import Foundation
import QuartzCore
import UnturtleCore

/// Runs Core's Autopilot script through AppModel actions (no simulated clicks).
/// Prints "MARK <name> <seconds>"; exits 0 when every mark arrives in order, 1 on any 60 s wait.
final class AutopilotRunner {
    private unowned let model: AppModel
    private let t0 = CACurrentMediaTime()
    private var index = 0
    private var phaseStart = CACurrentMediaTime()
    private var delayDone = false
    private var finished = false

    init(model: AppModel) {
        self.model = model
        out("AUTOPILOT start demo=\(model.demo) speed=\(model.speed) calSpeed=\(model.calSpeed)")
    }

    func tick() {
        guard !finished, index < Autopilot.steps.count else { return }
        let step = Autopilot.steps[index]
        let now = CACurrentMediaTime()
        // The stock clip's lean is a clear slouch, but if Calibration ever asks, take the standard lines.
        if model.autopilotSession.calibrator.step == .slouchUnclear {
            out("AUTOPILOT slouch unclear, using standard lines")
            model.perform(.useStandardLines)
        }
        if !delayDone {
            guard now - phaseStart >= step.delay else { return }
            delayDone = true
            phaseStart = now
        }
        if let condition = step.waitFor, !Autopilot.isMet(condition, by: model.autopilotSession) {
            if now - phaseStart > Autopilot.timeout { fail("timeout waiting for \(condition) before MARK \(step.mark)") }
            return
        }
        if let action = step.action { run(action) }
        out(String(format: "MARK %@ %.1f", step.mark, now - t0))
        evidence(after: step.mark)
        index += 1
        delayDone = false
        phaseStart = now
        if index == Autopilot.steps.count { finish() }
    }

    private func run(_ action: Autopilot.Action) {
        switch action {
        case .session(.consent): model.turnOnCamera()
        case .session(let a): model.perform(a)
        case .openWhy: model.whyExpanded = true
        case .openToday: model.openToday()
        }
    }

    /// Extra lines that show the flow did what Acceptance B asks, not just that it reached each mark.
    private func evidence(after mark: String) {
        let s = model.autopilotSession
        switch mark {
        case "why": out("REASON \(s.policy.reason)")
        case "first-move", "summary":
            guard let g = s.guided else { break }
            let outcomes = g.outcomes.map(\.rawValue).joined(separator: ",")
            out("BREAK \(g.routine.moves.map(\.id.rawValue).joined(separator: ",")) outcomes=\(outcomes) matched=\(g.matchedCount) onFeet=\(Int(g.onFeet))s")
        case "meeting-on": out("HELD \(s.held) level=\(s.policy.level) shown=\(s.shownLevel)")
        case "end":
            for e in s.policy.log { out("LOG \(s.label(e.now)) \(e.hi ? "*" : " ") \(e.text)") }
            out("STATS prompts=\(s.stats.prompts) corrected=\(s.stats.corrected) breaks=\(s.stats.breaks) dismissed=\(s.stats.dismissed) snoozed=\(s.stats.snoozed) wrong=\(s.stats.wrong)")
        default: break
        }
    }

    private func finish() {
        finished = true
        out(String(format: "INFERENCE_MS_AVG %.2f", model.inferenceMsMean))
        out(String(format: "INFERENCE_MS_ROLLING %.2f", model.inferenceMs))
        out("FRAMES_READ \(model.framesRead)")
        out("AUTOPILOT pass")
        exit(0)
    }

    private func fail(_ why: String) {
        finished = true
        out("AUTOPILOT FAIL \(why)")
        exit(1)
    }

    private func out(_ line: String) {
        print(line)
        fflush(stdout)
    }
}
