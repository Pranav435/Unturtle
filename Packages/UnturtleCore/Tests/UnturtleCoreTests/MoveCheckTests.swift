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
        let left = R.render(R.neutral, tiltLeft: 22)
        #expect(R.fit(.neckTiltLeft, left).matched)
        #expect(!R.fit(.neckTiltRight, left).matched)
        let right = R.render(R.neutral, tiltLeft: -22)
        #expect(R.fit(.neckTiltRight, right).matched)
        #expect(!R.fit(.neckTiltLeft, right).matched)
    }

    @Test func neckTiltProgressGrowsTowardTheThreshold() {
        let half = R.fit(.neckTiltLeft, R.render(R.neutral, tiltLeft: 7.5))
        #expect(!half.matched)
        #expect(abs(half.progress - 0.5) < 0.05)
        #expect(R.fit(.neckTiltLeft, R.render(R.neutral)).progress < 0.05)
    }

    @Test func neckTiltFallsBackToEarHeightWithoutRoll() {
        var r = R.render(R.neutral([.leftEar: [0.3, -0.62], .rightEar: [-0.3, -0.95]]))
        r.face.roll = nil
        var reader = GeometryReader()
        r.geometry = reader.read(r.landmarks, face: r.face, aspect: R.aspect, dt: 1)
        #expect(R.fit(.neckTiltLeft, r).matched)
        #expect(!R.fit(.neckTiltRight, r).matched)
    }

    @Test func headTurnNeedsThirtyDegreesFromBaselineYaw() {
        #expect(R.fit(.headTurnLeft, R.render(R.neutral, turnLeft: 35)).matched)
        #expect(!R.fit(.headTurnRight, R.render(R.neutral, turnLeft: 35)).matched)
        #expect(!R.fit(.headTurnLeft, R.render(R.neutral, turnLeft: 20)).matched)
        #expect(R.fit(.headTurnRight, R.render(R.neutral, turnLeft: -35)).matched)
    }

    @Test func shrugMatchesWhenShouldersRiseAndReleasesWhenTheyReturn() {
        // Shoulders up 0.25 shoulder widths = 0.44 face heights.
        let up = R.render(R.neutral([.leftShoulder: [0.5, -0.25], .rightShoulder: [-0.5, -0.25]]))
        let f = R.fit(.shoulderShrugs, up)
        #expect(f.matched && !f.released)
        #expect(R.fit(.shoulderRolls, up).matched)
        let rest = R.fit(.shoulderShrugs, R.render(R.neutral))
        #expect(!rest.matched && rest.released)
        // A small lift is neither up nor back.
        let mid = R.fit(.shoulderShrugs, R.render(R.neutral([.leftShoulder: [0.5, -0.13], .rightShoulder: [-0.5, -0.13]])))
        #expect(!mid.matched && !mid.released)
    }

    @Test func handsBehindHeadNeedsWristsAtEarHeightAndElbowsWide() {
        let pose = R.neutral([.leftWrist: [0.28, -0.8], .rightWrist: [-0.28, -0.8], .leftElbow: [0.85, -0.7], .rightElbow: [-0.85, -0.7]])
        let f = R.fit(.handsBehindHead, R.render(pose))
        #expect(f.matched)
        #expect(f.onTarget.isSuperset(of: [.leftWrist, .rightWrist]))
        // Elbows tucked in front of the shoulders: no.
        let tucked = R.neutral([.leftWrist: [0.28, -0.8], .rightWrist: [-0.28, -0.8], .leftElbow: [0.3, -0.3], .rightElbow: [-0.3, -0.3]])
        #expect(!R.fit(.handsBehindHead, R.render(tucked)).matched)
        // Wrists only up at the shoulders: no.
        let low = R.neutral([.leftWrist: [0.28, -0.1], .rightWrist: [-0.28, -0.1], .leftElbow: [0.85, -0.1], .rightElbow: [-0.85, -0.1]])
        #expect(!R.fit(.handsBehindHead, R.render(low)).matched)
    }

    @Test func crossBodyIsTheNamedArmReachingPastTheOppositeShoulder() {
        let pose = R.neutral([.leftWrist: [-0.62, -0.1], .leftElbow: [0.05, 0.45], .rightWrist: [0.05, 0.4], .rightElbow: [-0.55, 0.8]])
        let r = R.render(pose)
        let f = R.fit(.crossBodyLeft, r)
        #expect(f.matched)
        #expect(f.onTarget.contains(.leftWrist))
        #expect(!R.fit(.crossBodyRight, r).matched)
        // Wrist only halfway across.
        let half = R.neutral([.leftWrist: [0.0, -0.1], .leftElbow: [0.05, 0.45]])
        let h = R.fit(.crossBodyLeft, R.render(half))
        #expect(!h.matched && h.progress > 0.3 && h.progress < 0.9)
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
            #expect(R.fit(id, nil) == MoveFit(matched: false, progress: 0, released: false))
        }
    }

    @Test func lowConfidenceJointsDoNotCount() {
        let up = R.neutral([.leftWrist: [0.3, -1.9], .rightWrist: [-0.3, -1.9]])
        #expect(!R.fit(.reachOverhead, R.render(up, confidence: 0.1)).matched)
    }
}
