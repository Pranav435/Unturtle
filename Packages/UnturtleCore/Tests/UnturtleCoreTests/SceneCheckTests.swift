import Foundation
import Testing
@testable import UnturtleCore
import UnturtleReplay

/// Slouching with the camera still must never read as a moved camera (bug: frequent false prompts).
@Suite struct SceneCheckTests {
    private func check(_ shift: Double, match: Double, still: Double) -> BackgroundCheck {
        BackgroundCheck(t: 0, dx: shift, dy: 0, match: match, still: still)
    }

    /// A real move lines up again at its shift and not without it (stock clip, camera panned 6%).
    private var moved: BackgroundCheck { check(0.06, match: 0.97, still: 0.78) }
    /// Leaning in on the stock clip, camera still: little background left, the best shift is far and poor.
    private var leaningIn: BackgroundCheck { check(0.30, match: 0.80, still: 0.70) }

    @Test func aFarShiftCountsOnlyWhereTheBackgroundLinesUp() {
        #expect(SceneCheck.moved(moved))
        #expect(!SceneCheck.moved(leaningIn))
        // A repeating pattern lines up about as well unshifted.
        #expect(!SceneCheck.moved(check(0.06, match: 0.95, still: 0.93)))
        // Under the limit.
        #expect(!SceneCheck.moved(check(0.02, match: 0.99, still: 0.85)))
    }

    @Test func aSlouchBetweenMovesStartsTheRunAgain() {
        var s = SceneCheck()
        let raised = [moved, moved, leaningIn, moved, moved, moved].map { s.background($0) }
        #expect(raised == [false, false, false, false, false, true])
        #expect(s.prompt == .moved)
    }

    @Test func strayMatchesThatLandSomewhereNewEachTimeAreNotARun() {
        var s = SceneCheck()
        let elsewhere = check(0.25, match: 0.88, still: 0.70)
        let raised = [moved, elsewhere, moved, elsewhere, moved].map { s.background($0) }
        #expect(!raised.contains(true))
        // The same small wobble a still camera on a desk makes is still one place.
        let wobble = BackgroundCheck(t: 0, dx: 0.07, dy: 0.015, match: 0.95, still: 0.75)
        var still = SceneCheck()
        #expect([moved, wobble, moved].map { still.background($0) } == [false, false, true])
    }

    @Test func aLongSlouchWithTheCameraStillNeverAsks() {
        var s = SceneCheck()
        let raised = (0..<60).map { _ in s.background(leaningIn) }
        #expect(!raised.contains(true))
        #expect(s.prompt == nil)
    }

    @Test func slouchingAfterLaunchWaitsForYouToSitUp() {
        for slouch in [me.with { $0.sink = 0.7 }, me.with { $0.leanIn = 0.4 }] {
            var r = Rig(Rig.config(saved: calibrated()))
            _ = r.perform(.consent)
            do { let asked = r.run(25, slouch).has(.scenePrompt(.looksDifferent)); #expect(!asked) }
            #expect(r.s.scene.checkingLaunch)
            do { let ok = r.run(8, me).has(.backgroundReference); #expect(ok) }
            #expect(r.s.scene.prompt == nil)
            #expect(!r.s.scene.checkingLaunch)
        }
    }

    @Test func lookingDifferentForHalfAMinuteAsks() {
        var r = Rig(Rig.config(saved: calibrated()))
        _ = r.perform(.consent)
        let lidTilted = me.with { $0.shY = 0.95; $0.x = 0.7 }
        do { let asked = r.run(25, lidTilted).has(.scenePrompt(.looksDifferent)); #expect(!asked) }
        do { let asked = r.run(8, lidTilted).has(.scenePrompt(.looksDifferent)); #expect(asked) }
        #expect(r.s.promptsHeld)
    }
}
