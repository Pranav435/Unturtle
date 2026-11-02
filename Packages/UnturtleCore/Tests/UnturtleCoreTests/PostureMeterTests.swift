import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct PostureMeterTests {
    private func value(_ p: Posture, _ person: SyntheticPerson, base: Baseline = testBase) -> Double? {
        PostureMeter.read(geometry(person), base: base).values[p]
    }

    @Test func comfortableReadsZeroEverywhere() {
        for p in Posture.allCases { #expect(abs(value(p, me)!) < 1e-9, "\(p)") }
    }

    @Test func eachPostureReadsItsOwnKnob() {
        #expect(abs(value(.headDrop, me.with { $0.headDrop = 0.25 })! - 0.25) < 1e-9)
        #expect(abs(value(.leanIn, me.with { $0.leanIn = 0.3 })! - 0.3) < 1e-9)
        #expect(abs(value(.sink, me.with { $0.sink = 0.9 })! - 0.9) < 1e-9)
        // Shoulders 14°, head rolls 7° more: 14 + ½ × 7.
        #expect(abs(value(.sideLean, me.with { $0.sideLean = 14 })! - 17.5) < 1e-6)
    }

    @Test func leaningInDoesNotReadAsHeadDrop() {
        // The Phase 1 flaw: dividing by shoulder width mixed distance into head height.
        #expect(abs(value(.headDrop, me.with { $0.leanIn = 0.3 })!) < 1e-9)
    }

    @Test func leaningInFadesSinkingOut() {
        let both = me.with { $0.leanIn = 0.2; $0.sink = 0.9 }
        #expect(value(.sink, both)! == 0)
        #expect(abs(value(.sink, me.with { $0.leanIn = 0.1; $0.sink = 0.9 })! - 0.45) < 1e-9)
    }

    @Test func chinDownStrengthensHeadDropButNeverStartsIt() {
        let dropped = me.with { $0.headDrop = 0.2; $0.pitch = 17 }  // 15° below the Baseline's 2°
        #expect(abs(value(.headDrop, dropped)! - 0.3) < 1e-9)
        #expect(abs(value(.headDrop, me.with { $0.pitch = 30 })!) < 1e-9)
    }

    @Test func withoutAFaceHeadDropUsesShouldersConvertedByTheRatio() {
        let v = value(.headDrop, me.with { $0.headDrop = 0.2; $0.faceHidden = true })!
        #expect(abs(v - 0.2) < 1e-9)
        #expect(value(.leanIn, me.with { $0.leanIn = 0.3; $0.faceHidden = true })! > 0.29)
    }

    @Test func freezesOnHandTurnAndStretch() {
        #expect(PostureMeter.read(geometry(me.with { $0.wristNearFace = true }), base: testBase).freeze == .handNearFace)
        #expect(PostureMeter.read(geometry(me.with { $0.yaw = 25 }), base: testBase).freeze == .headTurned)
        #expect(PostureMeter.read(geometry(me.with { $0.armsUp = true }), base: testBase).freeze == .armsUp)
        #expect(PostureMeter.read(geometry(me.with { $0.yaw = 15 }), base: testBase).freeze == nil)  // 25° off: still measured
    }

    @Test func headTurnIsRelativeToTheBaselineNotStraightAhead() {
        // The stock clip's camera sits off to the side: yaw −41° while comfortable.
        let offAxis = me.with { $0.yaw = -41 }
        let base = calibrated(offAxis)
        #expect(PostureMeter.read(geometry(offAxis.with { $0.yaw = -35 }), base: base).freeze == nil)
        #expect(PostureMeter.read(geometry(offAxis.with { $0.yaw = 0 }), base: base).freeze == .headTurned)
    }

    @Test func eachPostureNeedsOnlyItsOwnJoints() {
        var r = GeometryReader()
        var rng = SeededRandom(seed: 1)
        var lm = me.landmarks(using: &rng)
        lm[.rightShoulder].confidence = 0.2  // one weak shoulder
        let g = r.read(lm, face: me.face(using: &rng), aspect: me.aspect, dt: 0.1)
        let v = PostureMeter.read(g, base: testBase).values
        #expect(v[.headDrop] == nil && v[.sink] == nil && v[.sideLean] == nil)
        #expect(v[.leanIn] != nil)  // the face alone still reads Leaning in
    }

    @Test func earSourceSwitchesOnlyAfterHalfASecond() {
        var r = GeometryReader()
        var rng = SeededRandom(seed: 1)
        func frame(leftOnly: Bool) -> Geometry {
            var lm = me.landmarks(using: &rng)
            if leftOnly { lm[.rightEar].confidence = 0 }
            return r.read(lm, face: nil, aspect: me.aspect, dt: 0.1)
        }
        #expect(frame(leftOnly: false).ear == .both)
        for _ in 0..<4 { #expect(frame(leftOnly: true).ear == .both) }   // 0.4 s: still both
        #expect(frame(leftOnly: true).ear == .left)                      // 0.5 s: switched
        #expect(frame(leftOnly: false).ear == .left)                     // one frame of both doesn't flip back
    }

    @Test func tiltIsAspectCorrect() {
        let g = geometry(me.with { $0.sideLean = 10 })
        #expect(abs(g.tilt! - 10) < 1e-9)
    }
}
