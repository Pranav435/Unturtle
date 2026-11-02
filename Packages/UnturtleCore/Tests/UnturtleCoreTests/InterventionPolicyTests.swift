import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct InterventionPolicyTests {
    private let head = drifting()
    private let lean = drifting(me.with { $0.leanIn = 0.3 })
    private let ok = calm()

    /// Ticks once a second from `from` to `to` (inclusive) with `d`.
    @discardableResult
    private func run(_ p: inout InterventionPolicy, _ d: PostureDetector, _ from: Int, _ to: Int, held: Bool = false, endurance: Endurance? = nil) -> Int {
        var l = p.level
        for t in from...to { l = p.tick(now: Double(t), detector: d, held: held, dtSim: 1, endurance: endurance) }
        return l
    }

    @Test func driftNudgesAndNamesThePosture() {
        var p = InterventionPolicy()
        do { let ok = run(&p, head, 0, 0) == 1; #expect(ok) }
        #expect(p.posture == .headDrop)
        #expect(p.reason.hasPrefix("Your head has been about 18% lower than your own baseline"))
        #expect(texts(p).last!.contains("Head drop past your line"))
    }

    @Test func chimeAfterThirtySecondsThenBreakAMinuteLater() {
        var p = InterventionPolicy()
        run(&p, head, 0, 29)
        #expect(p.level == 1)
        do { let ok = run(&p, head, 30, 30) == 2; #expect(ok) }
        do { let ok = run(&p, head, 31, 89) == 2; #expect(ok) }
        do { let ok = run(&p, head, 90, 90) == 3; #expect(ok) }
        #expect(p.reason == "You've stayed with your head low through a nudge and a chime.")
    }

    @Test func soundOffGoesFromNudgeToBreakAfterNinetySeconds() {
        var p = InterventionPolicy(sound: false)
        do { let ok = run(&p, head, 0, 89) == 1; #expect(ok) }
        do { let ok = run(&p, head, 90, 90) == 3; #expect(ok) }
    }

    @Test func sittingUpClearsTheNudgeAndCountsIt() {
        var p = InterventionPolicy()
        run(&p, head, 0, 5)
        do { let ok = run(&p, ok, 6, 6) == 0; #expect(ok) }
        #expect(p.selfCorrections == 1)
        #expect(texts(p).last == "Back near your baseline. Nudge cleared.")
    }

    @Test func dismissQuietsThatPostureOnly() {
        var p = InterventionPolicy()
        run(&p, head, 0, 0)
        p.respond(.dismissNudge, now: 1)
        do { let ok = run(&p, head, 2, 300) == 0; #expect(ok) }          // head drop quiet for 5 min
        do { let ok = run(&p, lean, 301, 301) == 1; #expect(ok) }        // leaning in may still nudge
        #expect(p.posture == .leanIn)
    }

    @Test func firstRepeatIsANudgeSecondDismissalBringsABreak() {
        var p = InterventionPolicy()
        run(&p, head, 0, 0)
        p.respond(.dismissNudge, now: 1)
        do { let ok = run(&p, head, 2, 301) == 1; #expect(ok) }          // after the quiet: a normal nudge
        p.respond(.dismissNudge, now: 302)
        do { let ok = run(&p, head, 303, 602) == 3; #expect(ok) }
        #expect(p.reason == "You've dismissed two nudges since 10:40. Another reminder won't help, so here's a break instead.")
        #expect(p.dismissals.isEmpty)
    }

    @Test func dismissalsOlderThanAnHourDontCount() {
        var p = InterventionPolicy()
        run(&p, head, 0, 0)
        p.respond(.dismissNudge, now: 1)
        run(&p, ok, 2, 3700)
        run(&p, head, 3701, 3701)
        p.respond(.dismissNudge, now: 3702)
        run(&p, ok, 3703, 4100)
        do { let ok = run(&p, head, 4101, 4101) == 1; #expect(ok) }
    }

    @Test func unsureHoldsTheTimers() {
        var p = InterventionPolicy()
        run(&p, head, 0, 20)
        run(&p, unsure(), 21, 200)
        #expect(p.level == 1)
        do { let ok = run(&p, head, 201, 209) == 1; #expect(ok) }        // 29 s of seen drift: no chime yet
        do { let ok = run(&p, head, 210, 210) == 2; #expect(ok) }
    }

    @Test func heldDoesNothing() {
        var p = InterventionPolicy()
        do { let ok = run(&p, head, 0, 500, held: true) == 0; #expect(ok) }
    }

    @Test func breakCardTimesOutAfterSixMinutesEvenOnceDriftClears() {
        var p = InterventionPolicy()
        run(&p, head, 0, 90)
        #expect(p.level == 3)
        run(&p, ok, 91, 449)
        #expect(p.level == 3)
        do { let ok = run(&p, ok, 450, 450) == 0; #expect(ok) }
        #expect(p.cooldownUntil == 450 + 600)
    }

    @Test func notSlouchingQuietsThatPosture() {
        var p = InterventionPolicy()
        run(&p, lean, 0, 0)
        p.respond(.falseAlert, now: 1)
        #expect(p.level == 0)
        do { let ok = run(&p, lean, 2, 300) == 0; #expect(ok) }
    }

    @Test func enduranceOffersABreakOnceBeforeTheUsualSlouch() {
        var e = Endurance(holds: [40 * 60, 42 * 60, 38 * 60])
        e.fresh()
        _ = e.advance(dtSim: 37 * 60, measuring: true, drifting: false)
        var p = InterventionPolicy()
        do { let ok = run(&p, ok, 0, 0, endurance: e) == 3; #expect(ok) }
        #expect(p.reason == "Your posture usually holds about 40 minutes after a break. It's been 37.")
        #expect(p.posture == nil)
        p.respond(.later, now: 1)
        run(&p, ok, 1300, 1300, endurance: e)
        #expect(p.level == 0)                        // once per fresh start
        p.freshStart()
        do { let ok = run(&p, ok, 1301, 1301, endurance: e) == 3; #expect(ok) }
    }

    @Test func enduranceWaitsForThreeHolds() {
        var e = Endurance(holds: [600, 600])
        e.fresh()
        _ = e.advance(dtSim: 3600, measuring: true, drifting: false)
        var p = InterventionPolicy()
        do { let ok = run(&p, ok, 0, 0, endurance: e) == 0; #expect(ok) }
    }

    @Test func breakResponses() {
        var p = InterventionPolicy()
        run(&p, head, 0, 90)
        p.respond(.later, now: 91)
        #expect(p.snoozeUntil == 91 + 1200)
        p.respond(.dismissBreak, now: 100)
        #expect(p.cooldownUntil == 100 + 900)
        p.respond(.dismissBreak, now: 2000)
        #expect(p.cooldownUntil == 2000 + 2700)
        p.respond(.breakDone, now: 5000)
        #expect(p.cooldownUntil == 5600)
    }
}

@Suite struct EnduranceTests {
    @Test func recordsTheFirstDriftAfterAFreshStart() {
        var e = Endurance()
        e.fresh()
        do { let ok = !e.advance(dtSim: 600, measuring: true, drifting: false); #expect(ok) }
        do { let ok = !e.advance(dtSim: 100, measuring: false, drifting: false); #expect(ok) }   // away: not counted
        do { let ok = e.advance(dtSim: 1, measuring: true, drifting: true); #expect(ok) }
        #expect(e.holds == [601])
        do { let ok = !e.advance(dtSim: 1, measuring: true, drifting: true); #expect(ok) }      // only the first drift
    }

    @Test func keepsTheLastSevenAndUsesTheMedian() {
        var e = Endurance(holds: (1...9).map { Double($0) * 600 })
        #expect(e.holds.count == 7)
        #expect(e.typical == 3600.0)
        e.fresh()
        _ = e.advance(dtSim: 6 * 600 - 181, measuring: true, drifting: false)
        #expect(!e.due)
        _ = e.advance(dtSim: 1, measuring: true, drifting: false)
        #expect(e.due)
    }

    @Test func neverBeforeTenMinutes() {
        var e = Endurance(holds: [300, 300, 300])
        e.fresh()
        _ = e.advance(dtSim: 599, measuring: true, drifting: false)
        #expect(!e.due)
    }
}
