import Foundation
import UnturtleCore

// The synthetic suite: one scene per pitfall the Phase 2 grill named.

public enum Scenes {
    static let me = SyntheticPerson()

    static func fine(_ s: Double, _ p: SyntheticPerson = me, others: [SyntheticPerson] = [], shift: Double = 0) -> Scene.Segment {
        Scene.Segment(s, p, others: others, backgroundShift: shift)
    }

    static func slouch(_ s: Double, _ posture: Posture, _ change: (inout SyntheticPerson) -> Void) -> Scene.Segment {
        Scene.Segment(s, me.with(change), slouch: posture)
    }

    /// 30 minutes upright with the things people do: second-monitor glances, drinks, a stretch, sway.
    public static let busyButFine: Scene = {
        var segs: [Scene.Segment] = []
        for i in 0..<15 {
            segs.append(fine(50))
            segs.append(fine(6, me.with { $0.yaw = 45; $0.leanIn = -0.04 }))                     // glance at the other screen
            segs.append(fine(20))
            segs.append(fine(8, me.with { $0.wristNearFace = true; $0.headDrop = 0.15 }))         // drink
            segs.append(fine(30))
            if i % 5 == 4 { segs.append(fine(10, me.with { $0.armsUp = true; $0.sink = -0.5 })) } // stretch
        }
        return Scene("Upright 30 min: glances, drinks, stretches", segs)
    }()

    public static let headDrop = Scene("Head drop", [
        fine(120), slouch(120, .headDrop) { $0.headDrop = 0.25; $0.pitch = 12 }, fine(60),
    ])

    public static let leanIn = Scene("Leaning in", [
        fine(120), slouch(120, .leanIn) { $0.leanIn = 0.30 }, fine(60),
    ])

    public static let sink = Scene("Sinking", [
        fine(120), slouch(120, .sink) { $0.sink = 0.9 }, fine(60),
    ])

    public static let sideLean = Scene("Side lean", [
        fine(120), slouch(120, .sideLean) { $0.sideLean = 14 }, fine(60),
    ])

    public static let farOff = Scene("Far past the line", [
        fine(120), slouch(60, .headDrop) { $0.headDrop = 0.45; $0.pitch = 18 }, fine(60),
    ])

    /// Below every Line: must stay quiet.
    public static let mildDrift = Scene("Mild drift under the line", [
        fine(60), fine(300, me.with { $0.headDrop = 0.05; $0.leanIn = 0.05 }), fine(60),
    ])

    /// Slouch, sit up, slouch again.
    public static let repeated = Scene("Slouch, sit up, repeat", [
        fine(90), slouch(60, .headDrop) { $0.headDrop = 0.25 }, fine(90),
        slouch(60, .leanIn) { $0.leanIn = 0.3 }, fine(90),
    ])

    /// A smaller person walks past behind; a colleague then leans in beside the user for a minute
    /// while the user slouches. Prompts wait until they've gone.
    public static let colleague: Scene = {
        let passer = SyntheticPerson().with { $0.x = 0.15; $0.faceH = 0.10; $0.shY = 0.5 }
        let colleague = SyntheticPerson().with { $0.x = 0.85; $0.faceH = 0.24; $0.shY = 0.7 }
        let slumped = me.with { $0.headDrop = 0.25 }
        return Scene("Colleague beside you", [
            fine(60), fine(6, others: [passer]), fine(60),
            fine(20, others: [colleague]),
            Scene.Segment(60, slumped, others: [colleague], slouch: nil),
            slouch(60, .headDrop) { $0.headDrop = 0.25 }, fine(60),
        ])
    }()

    /// The lid tilts after two minutes: the background shifts and everything reads lower.
    public static let cameraMoved = Scene("Camera moved", [
        fine(120), fine(120, me.with { $0.shY = 0.86; $0.x = 0.56 }, shift: 0.08),
    ])

    /// The user leaves; someone with other proportions sits down and slouches.
    public static let someoneElse = Scene("Someone else in the seat", [
        fine(60), Scene.Segment(30, nil),
        Scene.Segment(120, SyntheticPerson().with { $0.build = 2.5; $0.faceH = 0.19; $0.headDrop = 0.3 }),
    ])

    public static let all: [Scene] = [busyButFine, headDrop, leanIn, sink, sideLean, farOff, mildDrift, repeated, colleague, cameraMoved, someoneElse]
}
