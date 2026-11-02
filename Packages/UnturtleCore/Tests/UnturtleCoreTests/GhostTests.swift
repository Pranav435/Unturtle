import Foundation
import Testing
@testable import UnturtleCore

@Suite struct GhostTests {
    typealias R = MoveRig

    private func close(_ a: GhostPose, _ b: GhostPose, tol: Double = 1e-9) -> Bool {
        guard a.joints.keys == b.joints.keys, abs(a.headRoll - b.headRoll) < tol, abs(a.headYaw - b.headYaw) < tol else { return false }
        return a.joints.allSatisfy { j, p in abs(p.x - b.joints[j]!.x) < tol && abs(p.y - b.joints[j]!.y) < tol }
    }

    @Test func neutralPoseIsTheCameraFrameWithTheUsersLeftAtPositiveX() {
        let n = GhostClip.neutral
        #expect(Set(n.joints.keys) == Set(Landmarks.Joint.allCases))
        #expect(n.joints[.leftShoulder] == SIMD2(0.5, 0))
        #expect(n.joints[.rightShoulder] == SIMD2(-0.5, 0))
        let nose = n.joints[.nose]!, ear = n.joints[.leftEar]!
        #expect(nose.y < -0.4 && nose.y > -1)
        #expect(ear.y < nose.y && ear.x > 0 && n.joints[.rightEar]!.x < 0)
        #expect(n.joints[.leftWrist]!.y > n.joints[.leftElbow]!.y)
        #expect(n.headRoll == 0 && n.headYaw == 0)
    }

    @Test func holdClipsRiseHoldAndReturnOnALoop() {
        let clip = Move.library(.reachOverhead).ghost
        #expect(close(clip.pose(at: 0), GhostClip.neutral))
        #expect(close(clip.pose(at: 0.8), clip.target))
        #expect(close(clip.pose(at: 2.0), clip.target))
        #expect(!close(clip.pose(at: 0.4), clip.target))
        #expect(!close(clip.pose(at: 0.4), GhostClip.neutral))
        #expect(close(clip.pose(at: clip.duration - 0.001), GhostClip.neutral, tol: 0.01))
        #expect(close(clip.pose(at: 1.3 + clip.duration), clip.pose(at: 1.3)))
        #expect(close(clip.pose(at: 1.3 - clip.duration), clip.pose(at: 1.3)))
    }

    @Test func easingIsSmoothstepSoTheMidpointIsHalfwayAndTheEndsAreFlat() {
        let clip = Move.library(.reachOverhead).ghost
        let y0 = clip.pose(at: 0).joints[.leftWrist]!.y, y1 = clip.target.joints[.leftWrist]!.y
        let mid = clip.pose(at: 0.4).joints[.leftWrist]!.y
        #expect(abs(mid - (y0 + y1) / 2) < 1e-9)
        let early = clip.pose(at: 0.04).joints[.leftWrist]!.y
        #expect(abs(early - y0) < 0.01 * abs(y1 - y0))
    }

    @Test func repClipsDoOneUpAndDownPerSecond() {
        for id in [MoveID.shoulderShrugs, .shoulderRolls] {
            let clip = Move.library(id).ghost
            #expect(clip.duration == 1)
            #expect(close(clip.pose(at: 0), GhostClip.neutral))
            #expect(close(clip.pose(at: 0.5), clip.target))
            #expect(close(clip.pose(at: 1.0), GhostClip.neutral))
        }
    }

    @Test func everyMoveHasAClipThatLeavesNeutralForADistinctTarget() {
        for id in MoveID.allCases {
            let clip = Move.library(id).ghost
            #expect(!clip.keys.isEmpty, "\(id)")
            #expect(clip.keys.map(\.t) == clip.keys.map(\.t).sorted(), "\(id)")
            #expect(Set(clip.target.joints.keys) == Set(Landmarks.Joint.allCases), "\(id)")
            #expect(!close(clip.target, GhostClip.neutral), "\(id)")
        }
    }

    /// The Ghost must show a pose the camera check accepts: render each held target the way the
    /// App's pipeline sees a person (Landmarks + FaceBox + GeometryReader) against a neutral Baseline.
    @Test func everyGhostTargetPassesItsOwnCheckAndNeutralPassesNone() {
        let neutral = GhostClip.neutral
        let rest = R.render(neutral.joints, tiltLeft: neutral.headRoll, turnLeft: neutral.headYaw)
        for id in MoveID.allCases {
            #expect(!R.fit(id, rest).matched, "neutral should not match \(id)")
        }
        for id in MoveID.allCases {
            let target = Move.library(id).ghost.target
            let seen = R.render(target.joints, tiltLeft: target.headRoll, turnLeft: target.headYaw)
            if Move.library(id).standing {
                #expect(!R.fit(id, seen).matched, "\(id) without stood")
                #expect(R.fit(id, seen, stood: true).matched, "\(id) with stood")
            } else {
                let fit = R.fit(id, seen)
                #expect(fit.matched, "\(id) target should match; progress \(fit.progress)")
                #expect(!fit.onTarget.isEmpty, "\(id)")
            }
        }
    }

    @Test func libraryNeutralAgreesWithTheBaselineTheTestsCalibrateOn() {
        // The Baseline is built from the hand-written rig neutral; the Ghost's neutral must sit where it does.
        let ghost = R.render(GhostClip.neutral.joints).geometry
        let rig = R.render(R.neutral).geometry
        #expect(abs(ghost.shY! - rig.shY!) < 1e-9)
        #expect(abs(ghost.noseY! - rig.noseY!) < 0.02)
        #expect(abs(ghost.faceH! - rig.faceH!) < 0.01)
    }

    @Test func leftAndRightTargetsAreNotTakenForEachOther() {
        let pairs: [(MoveID, MoveID)] = [(.neckTiltLeft, .neckTiltRight), (.headTurnLeft, .headTurnRight),
                                         (.crossBodyLeft, .crossBodyRight), (.sideBendLeft, .sideBendRight)]
        for (l, r) in pairs {
            for (a, b) in [(l, r), (r, l)] {
                let t = Move.library(a).ghost.target
                let seen = R.render(t.joints, tiltLeft: t.headRoll, turnLeft: t.headYaw)
                #expect(!R.fit(b, seen).matched, "\(a) shown, \(b) should not match")
            }
        }
    }
}
