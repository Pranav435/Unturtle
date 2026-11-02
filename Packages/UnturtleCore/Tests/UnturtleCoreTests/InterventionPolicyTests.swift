import Testing
@testable import UnturtleCore

@Suite struct InterventionPolicyTests {
    private func policy(sound: Bool = true, fixes: Bool = false) -> InterventionPolicy {
        InterventionPolicy(sound: sound, fixes: fixes, clock: SimClock(demo: true))
    }
    @discardableResult
    private func tick(_ p: inout InterventionPolicy, _ now: Double, _ d: DriftDetector, held: Bool = false) -> Int {
        p.tick(now: now, detector: d, held: held, dtSim: 1)
    }

    @Test func driftShowsLevel1WithReasonAndNote() {
        var p = policy()
        #expect(tick(&p, 100, drifting()) == 1)
        let d = drifting()
        let pct = Int((d.d * 100).rounded())
        #expect(p.reason == "Your head has been about \(pct)% lower than your own baseline for 1\u{00BD} minutes.")
        #expect(p.log == [LogEntry(now: 100, text: "Drift held 90 s (\u{2212}\(pct)%) \u{2192} level 1, corner nudge.", hi: true)])
    }

    @Test func level1BecomesLevel2AfterTwoMinutes() {
        var p = policy(); let d = drifting()
        tick(&p, 100, d)
        #expect(tick(&p, 219, d) == 1)
        #expect(tick(&p, 220, d) == 2)
        #expect(p.log.last == LogEntry(now: 220, text: "Nudge ignored 2 min \u{2192} level 2, one soft chime.", hi: true))
    }

    @Test func soundOffGoesFromLevel1ToLevel3() {
        var p = policy(sound: false); let d = drifting()
        tick(&p, 100, d)
        #expect(tick(&p, 220, d) == 3)
        #expect(p.log.last == LogEntry(now: 220, text: "Nudge ignored 2 min, sound is off \u{2192} suggest a break.", hi: true))
    }

    @Test func level2BecomesLevel3WithReason() {
        var p = policy(); let d = drifting()
        tick(&p, 100, d); tick(&p, 220, d)
        #expect(tick(&p, 340, d) == 3)
        #expect(p.reason == "You've stayed leaned in through a nudge and a chime.")
        #expect(p.log.last == LogEntry(now: 340, text: "Still drifting after chime \u{2192} level 3, suggest a break.", hi: true))
    }

    @Test func level3TimesOutAfterSixMinutesWithTenMinuteCooldown() {
        var p = policy(); let d = drifting()
        tick(&p, 100, d); tick(&p, 220, d); tick(&p, 340, d)
        #expect(tick(&p, 699, d) == 3)
        #expect(tick(&p, 700, d) == 0)
        #expect(p.cooldownUntil == 1300)
        #expect(p.log.last == LogEntry(now: 700, text: "Break card ignored 6 min \u{2192} hide it, quiet for 10 min. No further escalation.", hi: false))
        #expect(tick(&p, 1299, d) == 0)
        #expect(tick(&p, 1300, d) == 1)
    }

    @Test func clearsOnItsOwnWhenNoLongerDrifting() {
        var p = policy()
        tick(&p, 100, drifting())
        #expect(tick(&p, 130, fed(0, ticks: 1)) == 0)
        #expect(p.log.last == LogEntry(now: 130, text: "Back near your baseline. Nudge cleared on its own.", hi: false))
    }

    @Test func unsureAndAwayMakeNoEscalation() {
        var p = policy(); let d = drifting()
        tick(&p, 100, d)
        #expect(tick(&p, 500, unsure()) == 1)
        #expect(tick(&p, 500, away()) == 1)
        #expect(p.log.count == 1)
        var q = policy()
        #expect(tick(&q, 100, unsure()) == 0)
    }

    @Test func meetingModeHoldsTheLadder() {
        var p = policy(); let d = drifting()
        #expect(tick(&p, 100, d, held: true) == 0)
        tick(&p, 100, d)
        #expect(tick(&p, 400, d, held: true) == 1)
        #expect(p.log.count == 1)
    }

    @Test func dismissNudge() {
        var p = policy(); tick(&p, 100, drifting())
        p.respond(.dismissNudge, now: 110)
        #expect(p.level == 0)
        #expect(p.cooldownUntil == 290)
        #expect(p.lastDismissAt == 110)
        #expect(p.log.last == LogEntry(now: 110, text: "You dismissed level 1. Quiet for 3 min; won't repeat the same nudge.", hi: true))
        #expect(tick(&p, 289, drifting()) == 0)
    }

    @Test func dismissalReasonMentionsTheTimeAndGoesToLevel3() {
        var p = policy(); let d = drifting()
        tick(&p, 100, d)
        p.respond(.dismissNudge, now: 110)      // 10:40 + 110 s = 10:41
        #expect(tick(&p, 290, d) == 3)
        #expect(p.reason == "You dismissed the nudge at 10:41. Repeating it won't help, so this time it's a break instead of another reminder.")
        #expect(p.log.last == LogEntry(now: 290, text: "Drift again. Nudge was dismissed last time \u{2192} offer a break instead.", hi: true))
    }

    @Test func dismissalOlderThanAnHourGoesBackToLevel1() {
        var p = policy(); let d = drifting()
        tick(&p, 100, d)
        p.respond(.dismissNudge, now: 110)
        #expect(tick(&p, 110 + 3600, d) == 1)
    }

    @Test func startBreak() {
        var p = policy(); tick(&p, 100, drifting()); tick(&p, 220, drifting())
        p.respond(.startBreak, now: 300)
        #expect(p.level == 4)
        #expect(p.log.last == LogEntry(now: 300, text: "Break accepted \u{2192} level 4, break in progress.", hi: true))
    }

    @Test func later() {
        var p = policy()
        p.respond(.later, now: 100)
        #expect(p.snoozeUntil == 1300)
        #expect(p.level == 0)
        #expect(p.log.last == LogEntry(now: 100, text: "Remind me later \u{2192} nothing for 20 min.", hi: false))
        #expect(tick(&p, 1299, drifting()) == 0)
        #expect(tick(&p, 1300, drifting()) == 1)
    }

    @Test func firstBreakDismissalIs15MinutesSecondIs45() {
        var p = policy()
        p.respond(.dismissBreak, now: 100)
        #expect(p.cooldownUntil == 1000)
        #expect(p.log.last == LogEntry(now: 100, text: "Break dismissed \u{2192} quiet for 15 min.", hi: false))
        p.respond(.dismissBreak, now: 2000)
        #expect(p.cooldownUntil == 2000 + 2700)
        #expect(p.log.last == LogEntry(now: 2000, text: "Break dismissed twice \u{2192} backing off for 45 min. Prompts get rarer, not louder.", hi: false))
    }

    @Test func breakDoneResetsDismissalAndCoolsDown10Min() {
        var p = policy()
        p.respond(.dismissNudge, now: 50)
        p.respond(.breakDone, now: 100)
        #expect(p.cooldownUntil == 700)
        #expect(p.lastDismissAt == -.infinity)
        #expect(p.log.last == LogEntry(now: 100, text: "Break confirmed by you. Won't prompt again for 10 min.", hi: true))
        #expect(tick(&p, 700, drifting()) == 1)   // not level 3: dismissal forgotten
    }

    @Test func breakSkipped() {
        var p = policy()
        p.respond(.breakSkipped, now: 100)
        #expect(p.cooldownUntil == 700)
        #expect(p.log.last == LogEntry(now: 100, text: "Break skipped. Quiet for 10 min.", hi: false))
    }

    @Test func falseAlert() {
        var p = policy()
        p.respond(.falseAlert, now: 100)
        #expect(p.cooldownUntil == 400)
        #expect(p.level == 0)
        #expect(p.log.last == LogEntry(now: 100, text: "Marked as wrong \u{2192} alert line raised 2 points, on this Mac only.", hi: true))
    }

    @Test func f1Level3TimeoutAlsoFiresAfterDriftClears() {
        let clear = fed(0, ticks: 1)
        var fixed = policy(fixes: true); let d = drifting()
        tick(&fixed, 100, d); tick(&fixed, 220, d); tick(&fixed, 340, d)
        #expect(fixed.level == 3)
        #expect(tick(&fixed, 699, clear) == 3)
        #expect(tick(&fixed, 700, clear) == 0)
        #expect(fixed.cooldownUntil == 1300)
        #expect(fixed.log.last?.text == "Break card ignored 6 min \u{2192} hide it, quiet for 10 min. No further escalation.")

        var buggy = policy(fixes: false)
        tick(&buggy, 100, d); tick(&buggy, 220, d); tick(&buggy, 340, d)
        #expect(tick(&buggy, 5000, clear) == 3)   // bug-for-bug: the card stays up forever
    }

    @Test func f2FreezesTimersWhileUnsureOrAway() {
        var fixed = policy(fixes: true); let d = drifting()
        tick(&fixed, 100, d)
        for i in 0..<300 { fixed.tick(now: 101 + Double(i), detector: unsure(), held: false, dtSim: 1) }
        #expect(fixed.shownAt == 400)
        #expect(tick(&fixed, 401, d) == 1)          // no instant jump after returning
        #expect(tick(&fixed, 519, d) == 1)
        #expect(tick(&fixed, 520, d) == 2)

        var buggy = policy(fixes: false)
        tick(&buggy, 100, d)
        for i in 0..<300 { buggy.tick(now: 101 + Double(i), detector: unsure(), held: false, dtSim: 1) }
        #expect(buggy.shownAt == 100)
        #expect(tick(&buggy, 401, d) == 2)          // the JS jumps a level the moment you return
    }
}
