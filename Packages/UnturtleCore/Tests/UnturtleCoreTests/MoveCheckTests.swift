import Foundation
import Testing
@testable import UnturtleCore

@Suite struct MoveCheckTests {
    typealias R = MoveRig

    @Test func neutralMatchesNoMove() {
        let r = R.render(R.neutral)
        for id in MoveID.allCases {
            #expect(!R.fit(id, r).matched, "\(id)")
        }
    }

    @Test func neckTiltFollowsTheUsersSide() {
        let left = R.tilted(22)
        #expect(R.fit(.neckTiltLeft, left).matched)
        #expect(!R.fit(.neckTiltRight, left).matched)
        #expect(R.fit(.neckTiltRight, left).hint == .tiltOtherWay)
        let right = R.tilted(-22)
        #expect(R.fit(.neckTiltRight, right).matched)
        #expect(!R.fit(.neckTiltLeft, right).matched)
    }

    @Test func neckTiltIsLenient() {
        // 70% of the 15° target matches; less says "further".
        #expect(R.fit(.neckTiltLeft, R.tilted(11)).matched)
        let part = R.fit(.neckTiltLeft, R.tilted(7.5))
        #expect(!part.matched && part.hint == .tiltFurther)
        #expect(abs(part.progress - 7.5 / 10.5) < 0.05)
        #expect(R.fit(.neckTiltLeft, R.render(R.neutral)).progress < 0.05)
    }

    @Test func neckTiltReadsRollEvenWhenTheLowerEarFades() {
        var r = R.render(R.neutral, tiltLeft: 22)
        r.landmarks[.rightEar].confidence = 0
        #expect(R.fit(.neckTiltLeft, r).matched)
        #expect(!R.fit(.neckTiltRight, r).matched)
    }

    @Test func theEarLineNeedsNoRoll() {
        var r = R.render(R.neutral([.leftEar: [0.3, -0.62], .rightEar: [-0.3, -0.95]]))
        r.face.roll = nil
        var reader = GeometryReader()
        r.geometry = reader.read(r.landmarks, face: r.face, aspect: R.aspect, dt: 1)
        #expect(R.fit(.neckTiltLeft, r).matched)
        #expect(!R.fit(.neckTiltRight, r).matched)
    }

    @Test func headTurnMatchesAtSeventyPercentOfThirtyDegreesFromBaselineYaw() {
        #expect(R.fit(.headTurnLeft, R.render(R.neutral, turnLeft: 35)).matched)
        #expect(!R.fit(.headTurnRight, R.render(R.neutral, turnLeft: 35)).matched)
        #expect(R.fit(.headTurnRight, R.render(R.neutral, turnLeft: 35)).hint == .turnOtherWay)
        #expect(R.fit(.headTurnLeft, R.render(R.neutral, turnLeft: 22)).matched)
        #expect(!R.fit(.headTurnLeft, R.render(R.neutral, turnLeft: 20)).matched)
        #expect(R.fit(.headTurnRight, R.render(R.neutral, turnLeft: -35)).matched)
    }

    @Test func shrugMatchesWhenShouldersRiseAndReleasesWhenTheyReturn() {
        // Shoulders up 0.25 shoulder widths = 0.44 face heights.
        let up = R.render(R.neutral([.leftShoulder: [0.5, -0.25], .rightShoulder: [-0.5, -0.25]]))
        let f = R.fit(.shoulderShrugs, up)
        #expect(f.matched && !f.released && f.hint == .shouldersDown)
        #expect(R.fit(.shoulderRolls, up).matched)
        let rest = R.fit(.shoulderShrugs, R.render(R.neutral))
        #expect(!rest.matched && rest.released && rest.hint == .shouldersHigher)
        // A small lift (0.09 face heights) is neither up nor back.
        let mid = R.fit(.shoulderShrugs, R.render(R.neutral([.leftShoulder: [0.5, -0.05], .rightShoulder: [-0.5, -0.05]])))
        #expect(!mid.matched && !mid.released)
    }

    @Test func aRollNeedsLessLiftThanAShrug() {
        // 0.13 face heights: past a roll's 0.105, short of a shrug's 0.154.
        let lift = R.render(R.neutral([.leftShoulder: [0.5, -0.075], .rightShoulder: [-0.5, -0.075]]))
        #expect(R.fit(.shoulderRolls, lift).matched)
        #expect(!R.fit(.shoulderShrugs, lift).matched)
    }

    @Test func repsCompareWithWhereTheShouldersRestNowNotTheBaseline() {
        // Sunk 0.15 shoulder widths in the chair (head and shoulders lower together).
        func sunk(_ lift: Double) -> R.Rendered {
            var j = R.neutral.mapValues { $0 + SIMD2(0, 0.15) }
            j[.leftShoulder]!.y -= lift; j[.rightShoulder]!.y -= lift
            return R.render(j)
        }
        // Against the Baseline a shrug from there barely registers…
        #expect(!R.fit(.shoulderShrugs, sunk(0.2)).matched)
        // …against the shoulders' resting level it does.
        var j = R.judge(.shoulderShrugs, watching: sunk(0))
        #expect(R.fit(&j, sunk(0.2)).matched)
        #expect(R.fit(&j, sunk(0)).released)
    }

    @Test func handsBehindHeadReadsRaisedWideElbows() {
        let pose = R.neutral([.leftWrist: [0.28, -0.8], .rightWrist: [-0.28, -0.8], .leftElbow: [0.85, -0.7], .rightElbow: [-0.85, -0.7]])
        let f = R.fit(.handsBehindHead, R.render(pose))
        #expect(f.matched)
        #expect(f.onTarget.isSuperset(of: [.leftElbow, .rightElbow]))
        // The wrists hidden behind the head, as the camera usually has it: still yes.
        var hidden = pose
        hidden[.leftWrist] = nil; hidden[.rightWrist] = nil
        #expect(R.fit(.handsBehindHead, R.render(hidden)).matched)
        // Elbows tucked in front of the shoulders: no, open them.
        let tucked = R.neutral([.leftWrist: [0.28, -0.8], .rightWrist: [-0.28, -0.8], .leftElbow: [0.3, -0.3], .rightElbow: [-0.3, -0.3]])
        let t = R.fit(.handsBehindHead, R.render(tucked))
        #expect(!t.matched && t.hint == .elbowsWider)
        // Elbows only at shoulder height: no, raise them.
        let low = R.neutral([.leftWrist: [0.28, -0.1], .rightWrist: [-0.28, -0.1], .leftElbow: [0.85, -0.1], .rightElbow: [-0.85, -0.1]])
        let l = R.fit(.handsBehindHead, R.render(low))
        #expect(!l.matched && l.hint == .elbowsUp)
    }

    @Test func crossBodyIsTheNamedArmReachingPastTheOppositeShoulder() {
        let pose = R.neutral([.leftWrist: [-0.8, -0.1], .leftElbow: [0.05, 0.45], .rightWrist: [0.05, 0.4], .rightElbow: [-0.55, 0.8]])
        let r = R.render(pose)
        let f = R.fit(.crossBodyLeft, r)
        #expect(f.matched)
        #expect(f.onTarget.contains(.leftWrist))
        #expect(!R.fit(.crossBodyRight, r).matched)
        // Wrist only halfway across, elbow still out.
        let half = R.neutral([.leftWrist: [0.0, -0.1], .leftElbow: [0.35, 0.6]])
        let h = R.fit(.crossBodyLeft, R.render(half))
        #expect(!h.matched && h.progress > 0.3 && h.progress < 0.9 && h.hint == .armAcross)
    }

    @Test func theOtherHandRestingOnItsOwnSideIsNotTheReach() {
        // Right hand up at chest height on the right, left arm still: not a left cross-body reach.
        #expect(!R.fit(.crossBodyLeft, R.render(R.neutral([.rightWrist: [-0.4, 0.3]]))).matched)
        // Just outside its own shoulder and low, as measured (1.2 half-widths, below the chest): still no.
        #expect(!R.fit(.crossBodyLeft, R.render(R.neutral([.rightWrist: [-0.6, 0.9]]))).matched)
    }

    @Test func crossBodyHoldsWhenTheArmAcrossDimsTheOppositeShoulder() {
        // Measured: the arm across drops that shoulder's confidence to about 0.22.
        let pose = R.neutral([.leftWrist: [-0.8, -0.1], .leftElbow: [0.05, 0.45], .rightWrist: [0.05, 0.4]])
        let r = dimmed(R.render(pose), [.rightShoulder: 0.2])
        #expect(r.geometry.shY == nil)
        #expect(R.fit(.crossBodyLeft, r).matched)
        #expect(!R.fit(.crossBodyRight, r).matched)
    }

    @Test func crossBodyTakesEitherWristLabelWhereArmsCross() {
        // Vision calls the crossing wrist "right": the left arm's reach still counts…
        let swapped = R.neutral([.rightWrist: [-0.8, -0.1], .leftWrist: [0.05, 0.4], .leftElbow: [0.35, 0.6]])
        #expect(R.fit(.crossBodyLeft, R.render(swapped)).matched)
        // …and both labels on the crossing hand do too.
        let both = R.neutral([.rightWrist: [-0.8, -0.1], .leftWrist: [-0.8, -0.1], .leftElbow: [0.35, 0.6]])
        #expect(R.fit(.crossBodyLeft, R.render(both)).matched)
        #expect(!R.fit(.crossBodyRight, R.render(both)).matched)
    }

    @Test func crossBodyCountsTheElbowWhenTheWristIsHidden() {
        var pose = R.neutral([.leftElbow: [0.05, 0.45], .rightWrist: [0.05, 0.4], .rightElbow: [-0.55, 0.8]])
        pose[.leftWrist] = nil
        #expect(R.fit(.crossBodyLeft, R.render(pose)).matched)
        #expect(!R.fit(.crossBodyRight, R.render(pose)).matched)
    }

    @Test func reachOverheadNeedsBothWristsHalfAFaceAboveTheNose() {
        let up = R.neutral([.leftWrist: [0.3, -1.9], .rightWrist: [-0.3, -1.9], .leftElbow: [0.55, -1.1], .rightElbow: [-0.55, -1.1]])
        let f = R.fit(.reachOverhead, R.render(up))
        #expect(f.matched)
        #expect(f.onTarget.isSuperset(of: [.leftWrist, .rightWrist]))
        let one = R.neutral([.leftWrist: [0.3, -1.9], .leftElbow: [0.55, -1.1]])
        #expect(!R.fit(.reachOverhead, R.render(one)).matched)
        // Wrists out of frame but elbows high: still counts.
        var lost = up
        lost[.leftWrist] = nil; lost[.rightWrist] = nil
        #expect(R.fit(.reachOverhead, R.render(lost)).matched)
        // One arm up only: "both arms".
        #expect(R.fit(.reachOverhead, R.render(one)).hint == .bothArms)
        #expect(R.fit(.reachOverhead, R.render(R.neutral)).hint == .armsHigher)
    }

    /// `r` with some joints at other confidences, read again.
    private func dimmed(_ r: R.Rendered, _ conf: [R.J: Double]) -> R.Rendered {
        var r = r
        for (j, c) in conf { r.landmarks[j].confidence = c }
        var reader = GeometryReader()
        r.geometry = reader.read(r.landmarks, face: r.face, aspect: R.aspect, dt: 1)
        return r
    }

    @Test func overheadStillCountsWhenRaisedArmsDimTheShoulders() {
        // Measured on stock clips: arms up drops shoulder confidence to 0.1–0.33 and raised elbows to 0.15–0.3.
        let up = R.neutral([.leftWrist: [0.3, -1.9], .rightWrist: [-0.3, -1.9], .leftElbow: [0.55, -1.1], .rightElbow: [-0.55, -1.1]])
        let r = dimmed(R.render(up), [.leftShoulder: 0.2, .rightShoulder: 0.2, .leftWrist: 0, .rightWrist: 0, .leftElbow: 0.25, .rightElbow: 0.25])
        #expect(r.geometry.shY == nil)
        #expect(R.fit(.reachOverhead, r).matched)
        // Elbows down at that confidence: no.
        let down = dimmed(R.render(R.neutral), [.leftShoulder: 0.2, .rightShoulder: 0.2, .leftElbow: 0.25, .rightElbow: 0.25])
        #expect(!R.fit(.reachOverhead, down).matched)
    }

    @Test func handsBehindHeadStillCountsWithDimShoulders() {
        let pose = R.neutral([.leftElbow: [0.85, -0.7], .rightElbow: [-0.85, -0.7]])
        let r = dimmed(R.render(pose), [.leftShoulder: 0.2, .rightShoulder: 0.2, .leftWrist: 0, .rightWrist: 0])
        #expect(R.fit(.handsBehindHead, r).matched)
        let tucked = dimmed(R.render(R.neutral([.leftElbow: [0.3, -0.7], .rightElbow: [-0.3, -0.7]])), [.leftShoulder: 0.2, .rightShoulder: 0.2])
        #expect(R.fit(.handsBehindHead, tucked).hint == .elbowsWider)
    }

    @Test func armsThatWentUpOutOfThePictureStillCount() {
        let up = R.neutral([.leftWrist: [0.3, -1.9], .rightWrist: [-0.3, -1.9], .leftElbow: [0.55, -1.1], .rightElbow: [-0.55, -1.1]])
        var gone = R.neutral
        for k in [R.J.leftWrist, .rightWrist, .leftElbow, .rightElbow] { gone[k] = nil }
        // Without the memory, arms nowhere in sight don't count.
        #expect(!R.fit(.reachOverhead, R.render(gone)).matched)
        var j = R.judge(.reachOverhead, watching: R.render(R.neutral), for: 1)
        #expect(R.fit(&j, R.render(up)).matched)
        for _ in 0..<50 { #expect(R.fit(&j, R.render(gone)).matched) }
        // Seen back down: no longer up.
        #expect(!R.fit(&j, R.render(R.neutral)).matched)
        #expect(!R.fit(&j, R.render(gone)).matched)
    }

    @Test func armsDownOutOfThePictureDoNotCount() {
        var gone = R.neutral
        for k in [R.J.leftWrist, .rightWrist, .leftElbow, .rightElbow] { gone[k] = nil }
        var j = R.judge(.reachOverhead, watching: R.render(R.neutral), for: 1)
        #expect(!R.fit(&j, R.render(gone)).matched)
    }

    @Test func sideBendFollowsShoulderTiltTowardTheUsersSide() {
        func tilted(_ deg: Double) -> [R.J: SIMD2<Double>] {
            // Positive = the user's left shoulder lower.
            let a = deg * .pi / 180
            return R.neutral([.leftShoulder: [0.5 * cos(a), 0.5 * sin(a)], .rightShoulder: [-0.5 * cos(a), -0.5 * sin(a)]])
        }
        #expect(R.fit(.sideBendLeft, R.render(tilted(14))).matched)
        #expect(!R.fit(.sideBendRight, R.render(tilted(14))).matched)
        #expect(R.fit(.sideBendRight, R.render(tilted(-14))).matched)
        #expect(!R.fit(.sideBendLeft, R.render(tilted(6))).matched)
    }

    @Test func standMovesFollowStoodOrAway() {
        let r = R.render(R.neutral)
        for id in [MoveID.standUp, .standAndReach] {
            #expect(!R.fit(id, r).matched)
            #expect(R.fit(id, r, stood: true).matched)
            #expect(R.fit(id, nil, away: true).matched)
            #expect(R.fit(id, nil).progress == 0)
        }
    }

    @Test func nothingMatchesWithoutAFrame() {
        for id in MoveID.allCases where id != .standUp && id != .standAndReach {
            #expect(R.fit(id, nil) == MoveFit(matched: false, progress: 0, released: false, hint: .comeIntoView))
        }
    }

    @Test func lowConfidenceJointsDoNotCount() {
        let up = R.neutral([.leftWrist: [0.3, -1.9], .rightWrist: [-0.3, -1.9]])
        #expect(!R.fit(.reachOverhead, R.render(up, confidence: 0.1)).matched)
    }
}
