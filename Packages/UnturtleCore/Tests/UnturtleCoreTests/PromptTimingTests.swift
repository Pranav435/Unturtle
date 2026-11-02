import Foundation
import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct PromptTimingTests {
    let head = drifting()
    let ok = calm()

    @discardableResult
    func run(_ p: inout InterventionPolicy, _ d: PostureDetector, _ from: Int, _ to: Int, endurance: Endurance? = nil,
             sittingDue: Bool = false, sitMinutes: Int = 0) -> Int {
        var l = p.level
        for t in from...to {
            l = p.tick(now: Double(t), detector: d, held: false, dtSim: 1, endurance: endurance, sittingDue: sittingDue, sitMinutes: sitMinutes)
        }
        return l
    }

    @Test func balancedIsTheEarlierTiming() {
        let b = PromptTiming.balanced
        #expect(b.nudgeAfter == 20 && b.farAfter == 5)
        #expect(b.chimeAfter == 30 && b.inviteAfter == 90)
        #expect(b.inviteGap == 1800 && b.quietAfterBreak == 600 && b.later == 1200)
        #expect(b.nudgeQuiet == 300 && b.breakQuiet == 900)
        #expect(PromptTiming() == .balanced)
    }

    @Test func presetsMatchTheirTable() {
        let g = PromptTiming.gentle
        #expect(g.nudgeAfter == 40 && g.farAfter == 10 && g.chimeAfter == 60 && g.inviteAfter == 180)
        #expect(g.inviteGap == 45 * 60 && g.quietAfterBreak == 15 * 60 && g.later == 30 * 60)
        #expect(g.nudgeQuiet == 10 * 60 && g.breakQuiet == 20 * 60)
        let p = PromptTiming.persistent
        #expect(p.nudgeAfter == 10 && p.farAfter == 3 && p.chimeAfter == 15 && p.inviteAfter == 45)
        #expect(p.inviteGap == 20 * 60 && p.quietAfterBreak == 5 * 60 && p.later == 10 * 60)
        #expect(p.nudgeQuiet == 3 * 60 && p.breakQuiet == 10 * 60)
    }

    @Test func aPresetIsRecognisedAndAnyChangeIsCustom() {
        for preset in PromptTiming.Preset.allCases { #expect(PromptTiming.preset(preset).preset == preset) }
        var t = PromptTiming.gentle
        t.later = 10 * 60
        #expect(t.preset == nil)
    }

    @Test func everyPresetValueIsOneOfTheMenuChoices() {
        for preset in PromptTiming.Preset.allCases {
            let t = PromptTiming.preset(preset)
            #expect(PromptTiming.nudgeChoices.contains(t.nudgeAfter))
            #expect(PromptTiming.chimeChoices.contains(t.chimeAfter))
            #expect(PromptTiming.inviteChoices.contains(t.inviteAfter))
            #expect(PromptTiming.gapChoices.contains(t.inviteGap))
            #expect(PromptTiming.quietAfterBreakChoices.contains(t.quietAfterBreak))
            #expect(PromptTiming.laterChoices.contains(t.later))
            #expect(PromptTiming.nudgeQuietChoices.contains(t.nudgeQuiet))
            #expect(PromptTiming.breakQuietChoices.contains(t.breakQuiet))
        }
        #expect(PromptTiming.chimeChoices.contains(nil) && PromptTiming.inviteChoices.contains(nil))
    }

    @Test func itRoundTripsThroughJSON() throws {
        var t = PromptTiming.persistent
        t.chimeAfter = nil
        let back = try JSONDecoder().decode(PromptTiming.self, from: JSONEncoder().encode(t))
        #expect(back == t)
    }

    @Test func gentleChimesAfterAMinuteAndInvitesThreeMinutesAfterTheNudge() {
        var p = InterventionPolicy(timing: .gentle)
        run(&p, head, 0, 0)
        do { let l = run(&p, head, 1, 59); #expect(l == 1) }
        do { let l = run(&p, head, 60, 60); #expect(l == 2) }
        do { let l = run(&p, head, 61, 179); #expect(l == 2) }
        do { let l = run(&p, head, 180, 180); #expect(l == 3) }
        #expect(p.reason == "You've stayed with your head low through a nudge and a chime.")
    }

    @Test func persistentEscalatesFaster() {
        var p = InterventionPolicy(timing: .persistent)
        run(&p, head, 0, 0)
        do { let l = run(&p, head, 1, 15); #expect(l == 2) }
        do { let l = run(&p, head, 16, 45); #expect(l == 3) }
    }

    @Test func chimeNeverSkipsTheChimeButStillInvites() {
        var t = PromptTiming.balanced
        t.chimeAfter = nil
        var p = InterventionPolicy(timing: t)
        run(&p, head, 0, 0)
        do { let l = run(&p, head, 1, 89); #expect(l == 1) }
        do { let l = run(&p, head, 90, 90); #expect(l == 3) }
        #expect(p.reason == "You've stayed with your head low through a nudge.")
    }

    @Test func inviteNeverStopsTheLadderAtTheChime() {
        var t = PromptTiming.balanced
        t.inviteAfter = nil
        var p = InterventionPolicy(timing: t)
        do { let l = run(&p, head, 0, 3000); #expect(l == 2) }
    }

    @Test func inviteNeverAlsoStopsTheTwoDismissalsEscalation() {
        var t = PromptTiming.balanced
        t.inviteAfter = nil
        var p = InterventionPolicy(timing: t)
        run(&p, head, 0, 0)
        p.respond(.dismissNudge, now: 1)
        run(&p, head, 302, 302)
        p.respond(.dismissNudge, now: 303)
        do { let l = run(&p, head, 604, 604); #expect(l == 1) }
    }

    @Test func aLongSitStillInvitesWhenSlouchInvitesAreNever() {
        var t = PromptTiming.balanced
        t.inviteAfter = nil
        var p = InterventionPolicy(timing: t)
        do { let l = run(&p, ok, 0, 0, sittingDue: true, sitMinutes: 50); #expect(l == 3) }
    }

    @Test func aChimeDueAfterTheInviteNeverPlays() {
        var t = PromptTiming.balanced
        t.chimeAfter = 60
        t.inviteAfter = 45
        var p = InterventionPolicy(timing: t)
        run(&p, head, 0, 0)
        do { let l = run(&p, head, 1, 44); #expect(l == 1) }
        do { let l = run(&p, head, 45, 45); #expect(l == 3) }
    }

    @Test func quietTimesFollowTheTiming() {
        var p = InterventionPolicy(timing: .gentle)
        run(&p, head, 0, 0)
        p.respond(.dismissNudge, now: 1)
        #expect(p.quietUntil[.headDrop] == 601)
        #expect(texts(p).last!.contains("quiet for 10 min"))
        p.respond(.later, now: 10)
        #expect(p.snoozeUntil == 10 + 1800)
        #expect(texts(p).last == "Remind me later \u{2192} nothing for 30 min.")
        p.respond(.dismissBreak, now: 20)
        #expect(p.cooldownUntil == 20 + 1200)
        p.respond(.dismissBreak, now: 30)
        #expect(p.cooldownUntil == 30 + 3600)
        p.respond(.breakDone, now: 40)
        #expect(p.cooldownUntil == 40 + 900)
        p.respond(.breakSkipped, now: 50)
        #expect(p.cooldownUntil == 50 + 900)
    }

    @Test func theInviteGapFollowsTheTiming() {
        var p = InterventionPolicy(timing: .persistent)
        run(&p, ok, 0, 0, sittingDue: true, sitMinutes: 50)
        p.respond(.startBreak, now: 1)
        p.respond(.breakSkipped, now: 2)                       // quiet 5 min
        do { let l = run(&p, ok, 3, 1199, sittingDue: true, sitMinutes: 50); #expect(l == 0) }
        do { let l = run(&p, ok, 1200, 1200, sittingDue: true, sitMinutes: 50); #expect(l == 3) }   // 20 min gap
    }

    @Test func timingCanChangeMidLadder() {
        var p = InterventionPolicy()
        run(&p, head, 0, 10)
        p.timing = .persistent
        do { let l = run(&p, head, 11, 15); #expect(l == 2) }
    }

    @Test func theNudgeReasonUsesTheRealWindow() {
        var p = InterventionPolicy(timing: .gentle)
        run(&p, head, 0, 0)
        #expect(p.reason.hasSuffix("for about 40 seconds."))
        #expect(texts(p).last!.contains("past your line 40 s"))
    }

    @Test func enduranceInvitesCanBeTurnedOff() {
        var e = Endurance(holds: [40 * 60, 42 * 60, 38 * 60])
        e.fresh()
        _ = e.advance(dtSim: 37 * 60, measuring: true, drifting: false)
        var p = InterventionPolicy()
        p.enduranceInvites = false
        do { let l = run(&p, ok, 0, 0, endurance: e); #expect(l == 0) }
        p.enduranceInvites = true
        do { let l = run(&p, ok, 1, 1, endurance: e); #expect(l == 3) }
    }

    @Test func theDetectorWindowFollowsTheNudgeDelay() {
        var fast = PostureDetector(baseline: testBase)
        fast.window = PromptTiming.persistent.nudgeAfter
        fast.farWindow = PromptTiming.persistent.farAfter
        feed(&fast, me.with { $0.headDrop = 0.18 }, seconds: 8)
        #expect(fast.drifting)
        var slow = PostureDetector(baseline: testBase)
        slow.window = PromptTiming.gentle.nudgeAfter
        slow.farWindow = PromptTiming.gentle.farAfter
        feed(&slow, me.with { $0.headDrop = 0.18 }, seconds: 25)
        #expect(!slow.drifting)
        feed(&slow, me.with { $0.headDrop = 0.18 }, seconds: 5)
        #expect(slow.drifting)
    }
}
