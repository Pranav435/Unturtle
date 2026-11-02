import Testing
@testable import UnturtleCore

@Suite struct DemoDirectorTests {
    @Test func calibratingSeeksTo0_3OnceWithoutLoop() {
        var d = DemoDirector()
        let c = d.update(mode: .calibrating, detectorState: nil, clipTime: 0, dtReal: 0.03)
        #expect(c == DemoCue(seek: 0.3, loop: nil, label: "stock clip (Pexels 7279471) used as the camera feed"))
        #expect(d.update(mode: .calibrating, detectorState: nil, clipTime: 1, dtReal: 0.03) == nil)
    }

    @Test func theSlouchStepPlaysTheLeaningInSection() {
        var d = DemoDirector()
        _ = d.update(mode: .calibrating, calibrationStep: .comfortable, detectorState: nil, clipTime: 0, dtReal: 0.03)
        let c = d.update(mode: .calibrating, calibrationStep: .getReady, detectorState: nil, clipTime: 5, dtReal: 0.03)
        #expect(c == DemoCue(seek: 11.2, loop: 11.2...18.2, label: "stock clip \u{00B7} leaning-in section stands in for your slouch"))
        #expect(d.update(mode: .calibrating, calibrationStep: .slouch, detectorState: nil, clipTime: 12, dtReal: 0.03) == nil)
        // Monitoring keeps looping the leaning-in section.
        let m = d.update(mode: .monitoring, detectorState: .ok, clipTime: 13, dtReal: 0.03)
        #expect(m?.seek == nil && m?.loop == 11.2...18.2)
    }

    @Test func monitoringBeforeBreakLoopsLeanSectionAndRelabelsPast11_2() {
        var d = DemoDirector()
        _ = d.update(mode: .calibrating, detectorState: nil, clipTime: 0, dtReal: 0.03)
        let c1 = d.update(mode: .monitoring, detectorState: .ok, clipTime: 8, dtReal: 0.03)
        #expect(c1?.seek == nil)
        #expect(c1?.loop == 11.2...18.2)
        #expect(d.update(mode: .monitoring, detectorState: .ok, clipTime: 9, dtReal: 0.03) == nil)
        let c2 = d.update(mode: .monitoring, detectorState: .ok, clipTime: 11.3, dtReal: 0.03)
        #expect(c2 == DemoCue(seek: nil, loop: 11.2...18.2, label: "stock clip \u{00B7} leaning-in section looped to stand in for minutes"))
        #expect(d.update(mode: .monitoring, detectorState: .drift, clipTime: 12, dtReal: 0.03) == nil)
    }

    @Test func seatedMovesLoopTheSeatedSectionAndTheStandingMovePlaysHerLeaving() {
        var d = DemoDirector()
        _ = d.update(mode: .monitoring, detectorState: .drift, clipTime: 12, dtReal: 0.03)
        let seated = d.update(mode: .breaking, detectorState: .ok, clipTime: 12, dtReal: 0.03)
        #expect(seated == DemoCue(seek: 0.3, loop: 0.3...9.0, label: "stock clip \u{00B7} seated section stands in for you following the moves"))
        #expect(d.update(mode: .breaking, detectorState: .ok, clipTime: 3, dtReal: 0.03) == nil)
        let stand = d.update(mode: .breaking, standingMove: true, detectorState: .ok, clipTime: 4, dtReal: 0.03)
        #expect(stand == DemoCue(seek: 18.2, loop: nil, label: "stock clip \u{00B7} she stands up and leaves"))
        #expect(d.update(mode: .breaking, standingMove: true, detectorState: .away, clipTime: 20, dtReal: 0.1) == nil)
        // The break ends after she left: the desk restarts, then the seated loop simply continues.
        let back = d.update(mode: .monitoring, detectorState: .away, clipTime: 22, dtReal: 0.03)
        #expect(back == DemoCue(seek: 0.3, loop: 0.3...9.0, label: "stock clip restarted \u{00B7} back at the desk"))
        #expect(d.update(mode: .monitoring, detectorState: .ok, clipTime: 5, dtReal: 0.03) == nil)
    }

    @Test func aLongSitBreakStartsWithHerStandingAndABreakEndedSeatedKeepsTheLoop() {
        var d = DemoDirector()
        let stand = d.update(mode: .breaking, standingMove: true, detectorState: .ok, clipTime: 12, dtReal: 0.03)
        #expect(stand?.seek == DemoDirector.standAt)
        let seated = d.update(mode: .breaking, detectorState: .away, clipTime: 20, dtReal: 0.03)
        #expect(seated?.loop == DemoDirector.seatedLoop)
        #expect(d.update(mode: .monitoring, detectorState: .ok, clipTime: 5, dtReal: 0.03) == nil)
    }

    @Test func otherModesGiveNoCue() {
        var d = DemoDirector()
        #expect(d.update(mode: .paused, detectorState: nil, clipTime: 0, dtReal: 0.03) == nil)
        #expect(d.update(mode: .consent, detectorState: nil, clipTime: 0, dtReal: 0.03) == nil)
    }

    @Test func recalibratingAfterABreakStartsTheStoryOver() {
        var d = DemoDirector()
        _ = d.update(mode: .calibrating, detectorState: nil, clipTime: 0, dtReal: 0.1)
        _ = d.update(mode: .monitoring, detectorState: .ok, clipTime: 5, dtReal: 0.1)
        _ = d.update(mode: .breaking, detectorState: .ok, clipTime: 15, dtReal: 0.1)
        _ = d.update(mode: .monitoring, detectorState: .ok, clipTime: 19, dtReal: 0.1)
        let cal = d.update(mode: .calibrating, detectorState: nil, clipTime: 3, dtReal: 0.1)
        #expect(cal?.seek == DemoDirector.calibrationStart && cal?.loop == nil)
        let mon = d.update(mode: .monitoring, detectorState: .ok, clipTime: 5, dtReal: 0.1)
        #expect(mon?.loop == DemoDirector.leanLoop)
    }
}
