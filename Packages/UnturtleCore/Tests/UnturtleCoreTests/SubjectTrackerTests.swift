import Testing
@testable import UnturtleCore
import UnturtleReplay

@Suite struct SubjectTrackerTests {
    private var rng = SeededRandom(seed: 2)
    private let colleague = SyntheticPerson().with { $0.x = 0.85; $0.faceH = 0.26; $0.shY = 0.7 }
    private let passer = SyntheticPerson().with { $0.x = 0.15; $0.faceH = 0.10; $0.shY = 0.5 }

    private mutating func frame(_ t: Double, _ people: [SyntheticPerson]) -> PoseFrame {
        PoseFrame(t: t, people: people.map { $0.landmarks(using: &rng) }, faces: people.compactMap { $0.face(using: &rng) })
    }

    private func isMe(_ s: Subject?) -> Bool {
        guard let s else { return false }
        return abs((s.landmarks[.leftShoulder].x + s.landmarks[.rightShoulder].x) / 2 - me.x) < 0.01
    }

    @Test mutating func calibrationPicksTheBiggestThenFollowsThem() {
        var tr = SubjectTracker()
        #expect(isMe(tr.pick(frame(0, [passer, me]))))
        // A bigger colleague leans in beside the user: still the user.
        #expect(isMe(tr.pick(frame(0.1, [colleague, me]))))
    }

    @Test mutating func afterALossOnlyTheSeatSpotCounts() {
        var tr = SubjectTracker(seat: .init(testBase))
        #expect(isMe(tr.pick(frame(0, [me]))))
        #expect(tr.pick(frame(1, [])) == nil)
        // Gone 3 s; the colleague by the window is not picked up as the user.
        #expect(tr.pick(frame(4, [colleague])) == nil)
        let back = tr.pick(frame(5, [colleague, me]))
        #expect(isMe(back))
        #expect(back?.isNew == true)
    }

    @Test mutating func someoneNearAfterFifteenSecondsAndGoneAfterFive() {
        var tr = SubjectTracker(seat: .init(testBase))
        for i in 0..<140 { _ = tr.pick(frame(Double(i) * 0.1, [me, colleague])); tr.advance(dtSim: 0.1) }
        #expect(!tr.someoneNear)
        for i in 140..<160 { _ = tr.pick(frame(Double(i) * 0.1, [me, colleague])); tr.advance(dtSim: 0.1) }
        #expect(tr.someoneNear)
        for i in 160..<211 { _ = tr.pick(frame(Double(i) * 0.1, [me])); tr.advance(dtSim: 0.1) }
        #expect(!tr.someoneNear)
    }

    @Test mutating func aSmallPasserByInTheBackgroundIsNotNear() {
        var tr = SubjectTracker(seat: .init(testBase))
        for i in 0..<300 { _ = tr.pick(frame(Double(i) * 0.1, [me, passer])); tr.advance(dtSim: 0.1) }
        #expect(!tr.someoneNear)
    }

    @Test mutating func someoneElseInTheSeatAfterTheUserLeft() {
        var tr = SubjectTracker(seat: .init(testBase))
        _ = tr.pick(frame(0, [me]))
        let other = SyntheticPerson().with { $0.build = 2.5; $0.faceH = 0.19 }
        for i in 0..<40 { _ = tr.pick(frame(12 + Double(i) * 0.1, [other])) }
        #expect(tr.someoneElse)
        // The user comes back after another long absence: the check clears.
        for i in 0..<40 { _ = tr.pick(frame(30 + Double(i) * 0.1, [me])) }
        #expect(!tr.someoneElse)
    }

    @Test mutating func theUserReturningIsNotSomeoneElse() {
        var tr = SubjectTracker(seat: .init(testBase))
        _ = tr.pick(frame(0, [me]))
        for i in 0..<40 { _ = tr.pick(frame(15 + Double(i) * 0.1, [me])) }
        #expect(!tr.someoneElse)
    }

    @Test mutating func aFaceAloneKeepsTheTrackWhenShouldersLeaveTheFrame() {
        var tr = SubjectTracker(seat: .init(testBase))
        _ = tr.pick(frame(0, [me]))
        var rng2 = SeededRandom(seed: 9)
        let close = me.with { $0.leanIn = 0.4 }
        let f = PoseFrame(t: 0.1, people: [], faces: [close.face(using: &rng2)!])
        let s = tr.pick(f)
        #expect(s?.face != nil)
        #expect(s?.landmarks[.leftShoulder].confidence == 0)
    }
}
