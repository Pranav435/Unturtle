import Foundation
import Testing
@testable import UnturtleCore

private struct Golden: Decodable {
    var t: Double
    var raw: Double
    var act: String?
    var d: Double
    var state: String
    var drifting: Bool
    var level: Int
    var log: [String]?
}

@Suite struct GoldenParityTests {
    private func load(_ n: Int) throws -> [Golden] {
        let url = try #require(Bundle.module.url(forResource: "golden-\(n)", withExtension: "jsonl", subdirectory: "Fixtures"))
        let text = try String(contentsOf: url, encoding: .utf8)
        return try text.split(separator: "\n").map { try JSONDecoder().decode(Golden.self, from: Data($0.utf8)) }
    }

    /// Replays a golden file through Session and returns the final session.
    @discardableResult
    private func replay(_ n: Int, sound: Bool = true) throws -> Session {
        let lines = try load(n)
        var c = SessionConfig()
        c.speed = 30; c.calSpeed = 30
        c.fixes = false
        c.gates = .mediaPipe
        c.clock = SimClock(demo: true)
        c.sound = sound
        c.savedBaseline = testBase
        var s = Session(config: c)
        _ = s.perform(.consent)
        var logIndex = s.policy.log.count      // skip the "Baseline loaded" note; the generator does not write it
        for (i, g) in lines.enumerated() {
            _ = s.tick(features: feat(g.raw), dtReal: 1.0 / 30)
            switch g.act {
            case "dismiss-nudge": _ = s.perform(.dismissNudge)
            case "false-alert": _ = s.perform(.falseAlert)
            case "start-break": _ = s.perform(.startBreak)
            case "break-done": _ = s.perform(.endBreak(took: true))
            case nil: break
            default: Issue.record("unknown action \(g.act!)")
            }
            let det = try #require(s.detector)
            let at = "line \(i + 1)"
            #expect(abs(s.sim - g.t) < 1e-9, "\(at) t")
            #expect(s.policy.level == g.level, "\(at) level")
            #expect(det.state.rawValue == g.state, "\(at) state")
            #expect(det.drifting == g.drifting, "\(at) drifting")
            #expect(abs(det.d - g.d) < 1e-9, "\(at) d")
            let got = s.policy.log[logIndex...].map(\.text)
            logIndex = s.policy.log.count
            let want = (g.log ?? []).map { $0.replacingOccurrences(of: "on this laptop only", with: "on this Mac only") }
            #expect(got == want, "\(at) log")
        }
        return s
    }

    @Test func scenario1ContinuousDriftLadderTimeoutCooldownLevel1Again() throws {
        let lines = try load(1)
        #expect(lines.compactMap { $0.log?.first }.count == 5)
        try replay(1)
    }

    @Test func scenario2DismissThenLevel3WithReasonThenBreak() throws {
        let s = try replay(2)
        #expect(s.mode == .monitoring)
        #expect(s.stats.breaks == 1 && s.stats.dismissed == 1)
        let g = try load(2)
        #expect(g.contains { ($0.log ?? []).contains("Drift again. Nudge was dismissed last time \u{2192} offer a break instead.") })
    }

    @Test func scenario3FalseAlertRaisesTriggerToPoint14() throws {
        let s = try replay(3)
        #expect(abs((s.detector?.trigger ?? 0) - 0.14) < 1e-12)
        #expect(s.stats.wrong == 1)
    }

    @Test func scenario4SoundOffGoesLevel1ToLevel3() throws {
        let s = try replay(4, sound: false)
        #expect(s.policy.level == 3)
        let g = try load(4)
        #expect(g.contains { ($0.log ?? []).contains("Nudge ignored 2 min, sound is off \u{2192} suggest a break.") })
    }
}
