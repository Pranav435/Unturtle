import Testing
@testable import UnturtleCore
import UnturtleReplay

/// The synthetic suite (DECISIONS 20): every slouch caught, nothing while sitting fine.
@Suite struct ReplayTests {
    @Test(arguments: Scenes.all.map(\.name))
    func noMissesAndNoFalsePrompts(_ name: String) {
        let r = Replay.run(Scenes.all.first { $0.name == name }!)
        #expect(r.missed == 0, "\(r.log.joined(separator: "\n"))")
        #expect(r.falsePrompts == 0, "\(r.log.joined(separator: "\n"))")
    }

    @Test func eachSlouchIsNamedAndCaughtWithinTheWindow() {
        for (scene, posture) in [(Scenes.headDrop, Posture.headDrop), (Scenes.leanIn, .leanIn), (Scenes.sink, .sink), (Scenes.sideLean, .sideLean)] {
            let r = Replay.run(scene)
            #expect(r.prompts.first?.posture == posture, "\(scene.name)")
            #expect(r.medianDetect! <= 20, "\(scene.name)")
        }
    }

    @Test func farPastTheLineIsCaughtInUnderSixSeconds() {
        #expect(Replay.run(Scenes.farOff).medianDetect! < 6)
    }

    @Test func theScenesThatCheckPeopleAndTheCameraSeeThem() {
        #expect(Replay.run(Scenes.colleague).sawSomeoneNear)
        #expect(Replay.run(Scenes.someoneElse).sawSomeoneElse)
        #expect(Replay.run(Scenes.cameraMoved).scenePrompt == .moved)
        #expect(Replay.run(Scenes.busyButFine).scenePrompt == nil)
    }

    @Test func sittingUpAfterANudgeSaysBack() {
        #expect(Replay.run(Scenes.repeated).backToBaseline == 2)
    }

    @Test func noiseDoesNotChangeTheVerdicts() {
        for seed in 2...4 as ClosedRange<UInt64> {
            let r = Replay.run(Scenes.busyButFine, seed: seed, noise: 0.006)
            #expect(r.falsePrompts == 0, "seed \(seed)")
        }
    }
}
