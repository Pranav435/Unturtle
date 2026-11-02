import Testing
@testable import UnturtleCore

private func upright(scale: Double = 1, earL: Double = 0.9, earR: Double = 0.9, earLY: Double = 0.5, earRY: Double = 0.5) -> Landmarks {
    func pt(_ x: Double, _ y: Double, _ c: Double) -> Landmarks.Point {
        Landmarks.Point(x: 0.5 + (x - 0.5) * scale, y: 0.5 + (y - 0.5) * scale, confidence: c)
    }
    return Landmarks([
        .nose: pt(0.5, 0.45, 0.95),
        .leftEar: pt(0.42, earLY, earL), .rightEar: pt(0.58, earRY, earR),
        .leftShoulder: pt(0.35, 0.7, 0.95), .rightShoulder: pt(0.65, 0.7, 0.95),
    ])
}

@Suite struct FeatureExtractorTests {
    @Test func nilInNilOut() { #expect(FeatureExtractor.features(nil) == nil) }

    @Test func uprightIsPlausible() throws {
        let f = try #require(FeatureExtractor.features(upright()))
        #expect(f.plausible)
        #expect(abs(f.neck - (0.2 / 0.3)) < 1e-9)
        #expect(abs(f.nose - (0.25 / 0.3)) < 1e-9)
        #expect(abs(f.sw - 0.3) < 1e-9)
        #expect(abs(f.shY - 0.7) < 1e-9)
        #expect(abs(f.vis - 0.9) < 1e-9)
        #expect(abs(f.tilt) < 1e-9)
    }

    @Test func headBelowShouldersOrTinyShouldersIsImplausible() throws {
        var low = upright()
        low[.nose].y = 0.8; low[.leftEar].y = 0.8; low[.rightEar].y = 0.8
        #expect(try #require(FeatureExtractor.features(low)).plausible == false)
        var narrow = upright()
        narrow[.leftShoulder].x = 0.49; narrow[.rightShoulder].x = 0.51
        let f = try #require(FeatureExtractor.features(narrow))
        #expect(f.sw < 0.04)
        #expect(f.plausible == false)
    }

    @Test func scalingAboutTheCentreKeepsRatios() throws {
        let a = try #require(FeatureExtractor.features(upright()))
        let b = try #require(FeatureExtractor.features(upright(scale: 0.5)))
        #expect(abs(a.neck - b.neck) < 1e-9)
        #expect(abs(a.nose - b.nose) < 1e-9)
    }

    @Test func singleEarFallbackUsesTheConfidentEar() throws {
        // Left ear confident at y 0.5; right ear weak at y 0.6.
        let lm = upright(earL: 0.9, earR: 0.1, earLY: 0.5, earRY: 0.6)
        let vision = try #require(FeatureExtractor.features(lm, gates: .vision))
        #expect(abs(vision.neck - (0.2 / 0.3)) < 1e-9)
        // MediaPipe gates disable it: mean of both ears (0.55).
        let mp = try #require(FeatureExtractor.features(lm, gates: .mediaPipe))
        #expect(abs(mp.neck - (0.15 / 0.3)) < 1e-9)
        // Both ears confident: mean.
        let both = try #require(FeatureExtractor.features(upright(earL: 0.9, earR: 0.9, earLY: 0.5, earRY: 0.6), gates: .vision))
        #expect(abs(both.neck - (0.15 / 0.3)) < 1e-9)
        // vis uses the better ear.
        #expect(abs(vision.vis - 0.9) < 1e-9)
    }
}
