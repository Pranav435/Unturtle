import Testing
@testable import UnturtleCore

@Suite struct SessionTests {
    private func config(saved: Bool, speed: Double = 30) -> SessionConfig {
        var c = SessionConfig()
        c.speed = speed; c.calSpeed = 10
        c.fixes = false; c.gates = .mediaPipe
        c.clock = SimClock(demo: true)
        if saved { c.savedBaseline = testBase }
        return c
    }

    @discardableResult
    private func run(_ s: inout Session, raw: Double?, seconds: Int, dtReal: Double = 1.0 / 30) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        for _ in 0..<seconds { fx += s.tick(features: raw.map { feat($0) }, dtReal: dtReal) }
        return fx
    }

    /// Drifts until the Break suggestion (level 3) is up, dismissing any nudge on the way
    /// (a dismissed nudge turns the next drift into a break suggestion).
    private func reachBreakSuggestion(_ s: inout Session, maxTicks: Int = 40_000) {
        for _ in 0..<maxTicks where s.shownLevel != 3 {
            if s.shownLevel == 1 || s.shownLevel == 2 { _ = s.perform(.dismissNudge) }
            run(&s, raw: 0.16, seconds: 1)
        }
        #expect(s.shownLevel == 3)
    }

    private func bucket(_ s: Session) -> String { s.config.clock.bucket(s.sim) }

    @Test func startsInConsentAndTicksNothing() {
        var s = Session(config: config(saved: false))
        #expect(s.mode == .consent)
        #expect(s.tick(features: feat(0), dtReal: 0.03) == [])
        #expect(s.sim == 0)
    }

    @Test func consentWithoutSavedBaselineCalibrates() {
        var s = Session(config: config(saved: false))
        #expect(s.perform(.consent) == [.hidePrompts])
        #expect(s.mode == .calibrating)
        #expect(s.detector == nil)
    }

    @Test func consentWithSavedBaselineSkipsCalibration() {
        var c = config(saved: true); c.savedTrigger = 0.16
        var s = Session(config: c)
        #expect(s.perform(.consent) == [])
        #expect(s.mode == .monitoring)
        #expect(s.detector?.base == testBase)
        #expect(s.detector?.trigger == 0.16)
        #expect(s.policy.log.last == LogEntry(now: 0, text: "Baseline loaded from this Mac. Recalibrate any time.", hi: false))
        var d = Session(config: config(saved: true))
        _ = d.perform(.consent)
        #expect(d.detector?.trigger == 0.12)
    }

    @Test func declineConsentTurnsOff() {
        var s = Session(config: config(saved: false))
        _ = s.perform(.declineConsent)
        #expect(s.mode == .off)
        #expect(s.tick(features: feat(0), dtReal: 0.1) == [])
    }

    @Test func calibrationFailureToastsAndRestarts() {
        var s = Session(config: config(saved: false))
        _ = s.perform(.consent)
        let fx = run(&s, raw: nil, seconds: 20, dtReal: 0.1)
        #expect(fx == [.toast("Couldn't see you clearly. Try more light or move the Mac back."), .hidePrompts])
        #expect(s.mode == .calibrating)
        #expect(s.calibrator.t == 0)
    }

    @Test func calibrationSuccessPersistsAndMonitors() {
        var s = Session(config: config(saved: false))
        _ = s.perform(.consent)
        let fx = run(&s, raw: 0, seconds: 20, dtReal: 0.1)
        #expect(s.mode == .monitoring)
        #expect(fx.count == 1)
        guard case .persist(let b, let trig) = fx[0] else { Issue.record("expected persist"); return }
        #expect(b.n == 20 && trig == 0.12)
        #expect(s.policy.log.last == LogEntry(now: 20, text: "Baseline set from 20 steady samples. Yours, not \"ideal\".", hi: true))
    }

    @Test func dtRealIsCappedAtTenthOfASecond() {
        var s = Session(config: config(saved: true, speed: 1))
        _ = s.perform(.consent)
        _ = s.tick(features: feat(0), dtReal: 5)
        #expect(abs(s.sim - 0.1) < 1e-12)
    }

    @Test func levelsRenderTheRightEffectsAndStats() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        var seen: [[SessionEffect]] = []
        var lastLevel = 0
        for _ in 0..<400 {
            let fx = s.tick(features: feat(0.16), dtReal: 1.0 / 30)
            if !fx.isEmpty { seen.append(fx) }
            lastLevel = s.shownLevel
        }
        #expect(lastLevel == 3)
        #expect(seen == [
            [.hidePrompts, .showPrompt(level: 1), .event(EventSummary(bucket: "10:40", level: 1, action: .shown))],
            [.showPrompt(level: 2), .chime, .event(EventSummary(bucket: "10:40", level: 2, action: .shown))],
            [.hidePrompts, .showPrompt(level: 3), .event(EventSummary(bucket: "10:45", level: 3, action: .shown))],
        ])
        #expect(s.stats.prompts == 3)
    }

    @Test func nudgeActionsEmitEventsStatsAndPersist() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        run(&s, raw: 0.16, seconds: 110)
        #expect(s.shownLevel == 1)
        #expect(s.perform(.dismissNudge) == [.event(EventSummary(bucket: "10:40", level: 1, action: .dismissed)), .hidePrompts])
        #expect(s.stats.dismissed == 1 && s.shownLevel == 0)

        var w = Session(config: config(saved: true))
        _ = w.perform(.consent)
        run(&w, raw: 0.16, seconds: 110)
        let fx = w.perform(.falseAlert)
        #expect(fx.count == 3)
        #expect(fx[0] == .event(EventSummary(bucket: "10:40", level: 1, action: .markedWrong)))
        #expect(fx[1] == .hidePrompts)
        guard case .persist(_, let t) = fx[2] else { Issue.record("persist"); return }
        #expect(abs(t - 0.14) < 1e-12)
        #expect(w.stats.wrong == 1)
    }

    @Test func breakFlowAndEndBreakKeepsTheRaisedTrigger() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        run(&s, raw: 0.16, seconds: 110)
        _ = s.perform(.falseAlert)
        reachBreakSuggestion(&s)
        let b = bucket(s)
        #expect(s.perform(.startBreak) == [.event(EventSummary(bucket: b, level: 3, action: .accepted)), .hidePrompts])
        #expect(s.mode == .breaking && s.shownLevel == 4 && s.policy.level == 4)
        #expect(s.breakTracker != nil)
        let fx = s.perform(.endBreak(took: true))
        #expect(fx == [.hidePrompts, .event(EventSummary(bucket: b, level: 4, action: .confirmedByYou)), .toast("Nice. Back to it.")])
        #expect(s.stats.breaks == 1)
        #expect(s.mode == .monitoring && s.breakTracker == nil && s.shownLevel == 0)
        #expect(abs((s.detector?.trigger ?? 0) - 0.14) < 1e-12)
        #expect(s.detector?.d == 0)

        var k = Session(config: config(saved: true))
        _ = k.perform(.consent)
        reachBreakSuggestion(&k)
        _ = k.perform(.startBreak)
        #expect(k.perform(.endBreak(took: false)).contains(.event(EventSummary(bucket: bucket(k), level: 4, action: .skipped))))
        #expect(k.stats.breaks == 0)
    }

    @Test func breakSignalsWriteNotesAndEmitSignals() {
        var s = Session(config: config(saved: true, speed: 1))
        _ = s.perform(.consent)
        reachBreakSuggestion(&s)
        _ = s.perform(.startBreak)
        var fx = s.tick(features: feat(0, shY: 0.5), dtReal: 0.1)
        #expect(fx == [.signal(.stood)])
        fx = []
        for _ in 0..<300 { fx += s.tick(features: nil, dtReal: 0.1) }   // 30 sim s, lost > 25
        #expect(fx == [.signal(.away)])
        #expect(s.tick(features: feat(0), dtReal: 0.1) == [.signal(.back)])
        let t = s.policy.log.map(\.text)
        #expect(t.suffix(3) == ["Movement signal: shoulders rose above seated height.", "Movement signal: no seated pose in frame.", "Seated pose is back. Asking you, not assuming."])
        #expect(s.policy.log.last?.hi == true)
    }

    @Test func laterAndDismissBreakCountStats() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        reachBreakSuggestion(&s)
        #expect(s.perform(.later) == [.event(EventSummary(bucket: bucket(s), level: 3, action: .snoozed)), .hidePrompts])
        reachBreakSuggestion(&s)
        let dismissedBefore = s.stats.dismissed
        #expect(s.perform(.dismissBreak) == [.event(EventSummary(bucket: bucket(s), level: 3, action: .dismissed)), .hidePrompts])
        #expect(s.stats.snoozed == 1 && s.stats.dismissed == dismissedBefore + 1)
    }

    @Test func meetingModeHidesAndHoldsThenReleases() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        run(&s, raw: 0.16, seconds: 110)
        #expect(s.perform(.toggleMeeting) == [.hidePrompts])
        #expect(s.held && s.shownLevel == 0 && s.policy.level == 0)
        #expect(s.policy.log.last == LogEntry(now: s.sim, text: "Meeting mode on \u{2192} every prompt held.", hi: true))
        #expect(run(&s, raw: 0.16, seconds: 60).isEmpty)
        #expect(s.perform(.toggleMeeting) == [])
        #expect(s.policy.log.last?.text == "Meeting mode off.")
        #expect(s.held == false)
    }

    @Test func pauseStopsTheClockAndResumeReturnsToTheModeBefore() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        _ = s.perform(.togglePause)
        #expect(s.mode == .paused)
        let sim = s.sim
        #expect(s.tick(features: feat(0), dtReal: 0.1) == [])
        #expect(s.sim == sim)
        _ = s.perform(.togglePause)
        #expect(s.mode == .monitoring)
        reachBreakSuggestion(&s)
        _ = s.perform(.startBreak); _ = s.perform(.togglePause); _ = s.perform(.togglePause)
        #expect(s.mode == .breaking)
    }

    @Test func promptActionsOnlyActOnTheirOwnVisiblePrompt() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        // Nothing shown: every prompt action is a no-op.
        for a in [SessionAction.dismissNudge, .falseAlert, .later, .dismissBreak, .startBreak] {
            #expect(s.perform(a).isEmpty)
        }
        #expect(s.stats == TodayStats() && s.mode == .monitoring)
        // A Break suggestion up, but paused: Start break must not resume the camera.
        reachBreakSuggestion(&s)
        _ = s.perform(.togglePause)
        #expect(s.perform(.startBreak).isEmpty)
        #expect(s.mode == .paused)
        // Nudge actions don't act on a Break suggestion.
        _ = s.perform(.togglePause)
        #expect(s.perform(.dismissNudge).isEmpty && s.perform(.falseAlert).isEmpty)
    }

    @Test func idleKeepsTheRealClockTrueAndHoldsTheLadder() {
        var c = config(saved: true)
        c.clock = SimClock(demo: false)
        var s = Session(config: c)
        _ = s.perform(.consent)
        run(&s, raw: 0.16, seconds: 110)
        #expect(s.shownLevel == 1)
        let sim = s.sim, shown = s.policy.shownAt
        s.idle(seconds: 1800)   // a 30-minute pause
        #expect(s.sim == sim + 1800)
        #expect(s.policy.shownAt == shown + 1800)
        // Demo mode: its clock is the sim clock, so idle time doesn't count.
        var d = Session(config: config(saved: true))
        _ = d.perform(.consent)
        d.idle(seconds: 1800)
        #expect(d.sim == 0)
    }

    @Test func recalibrateAndResetDetector() {
        var s = Session(config: config(saved: true))
        _ = s.perform(.consent)
        run(&s, raw: 0.16, seconds: 110)
        _ = s.perform(.resetDetector)
        #expect(s.detector?.d == 0 && s.detector?.base == testBase)
        #expect(s.perform(.recalibrate) == [.hidePrompts])
        #expect(s.mode == .calibrating && s.shownLevel == 0 && s.policy.level == 0)
    }
}
