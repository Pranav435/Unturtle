import Foundation
import UnturtleCore

// unturtle-replay --moves <dir>: the Break room's move checks on real Vision output.
// <dir> holds per-frame CSVs of free Pexels stretching clips, cropped to laptop-webcam framing
// (docs/research/stock-clips-vision.md has the sources, the crops and how to regenerate them).
// Each labelled span runs through the app's smoothing, GeometryReader and a MoveJudge, against a
// Baseline from the clip's own neutral span. A span the move should match passes at 30% of its
// frames matched (holds) or one rep (reps); a span it shouldn't, at 10% or less and no reps.

struct MoveSpan {
    var id: MoveID
    var from: Double, to: Double
    /// nil: reported, not judged.
    var expect: Bool?
}

struct MoveClip {
    var file: String
    var note: String
    var neutral: ClosedRange<Double>
    var spans: [MoveSpan]
}

enum MoveClips {
    static func yes(_ id: MoveID, _ a: Double, _ b: Double) -> MoveSpan { MoveSpan(id: id, from: a, to: b, expect: true) }
    static func no(_ id: MoveID, _ a: Double, _ b: Double) -> MoveSpan { MoveSpan(id: id, from: a, to: b, expect: false) }
    static func info(_ id: MoveID, _ a: Double, _ b: Double) -> MoveSpan { MoveSpan(id: id, from: a, to: b, expect: nil) }

    static let seated: [MoveID] = [.neckTiltLeft, .neckTiltRight, .headTurnLeft, .headTurnRight, .shoulderShrugs,
                                   .shoulderRolls, .handsBehindHead, .crossBodyLeft, .crossBodyRight, .reachOverhead,
                                   .sideBendLeft, .sideBendRight]

    static let armsAndReps: [MoveID] = [.shoulderShrugs, .shoulderRolls, .handsBehindHead, .crossBodyLeft, .crossBodyRight, .reachOverhead]

    /// Sides are the person's own (a head top toward image-left is a tilt to their right).
    static let all: [MoveClip] = [
        MoveClip(file: "neck_6967424.csv", note: "neck tilts and turns, face only", neutral: 0...0.5, spans: [
            yes(.neckTiltRight, 0.6, 3.9), no(.neckTiltLeft, 0.6, 3.9), yes(.neckTiltRight, 8.3, 11.9), no(.neckTiltLeft, 8.3, 11.9),
            yes(.neckTiltLeft, 4.3, 7.7), no(.neckTiltRight, 4.3, 7.7), yes(.neckTiltLeft, 12.5, 15.2), no(.neckTiltRight, 12.5, 15.2),
            yes(.headTurnRight, 15.3, 18.4), no(.headTurnLeft, 15.3, 18.4), yes(.headTurnRight, 22.3, 25.5), no(.headTurnLeft, 22.3, 25.5),
            yes(.headTurnLeft, 18.5, 22.1), no(.headTurnRight, 18.5, 22.1),
        ]),
        MoveClip(file: "reach_9080634_cam.csv", note: "hands behind head, overhead (tight crop)", neutral: 20...30, spans: [
            yes(.handsBehindHead, 0, 1.8), yes(.reachOverhead, 3.0, 7.8), yes(.reachOverhead, 8.0, 13.0),
        // Reading at a desk: no arm move or rep should count. (Head moves aren't judged here: a
        // reader tilts and turns their head, and in the Break room only the move on is checked.)
        ] + armsAndReps.map { no($0, 20, 45) }),
        MoveClip(file: "reach_8926991_cam.csv", note: "overhead, hands behind head (tight crop)", neutral: 0...3.3, spans: [
            yes(.reachOverhead, 4.45, 5.3), yes(.handsBehindHead, 8.25, 9.4), yes(.reachOverhead, 9.75, 11.2),
        ]),
        MoveClip(file: "cross_7900244.csv", note: "cross-body, labels swap", neutral: 52...56, spans: [
            yes(.crossBodyRight, 1, 25), no(.crossBodyLeft, 1, 25),
            yes(.crossBodyLeft, 31, 51), no(.crossBodyRight, 31, 51),
        ]),
        MoveClip(file: "shrug_10149021.csv", note: "palms-up gesture shrugs, not exercise shrugs", neutral: 0...1.6, spans: [
            info(.shoulderShrugs, 1.8, 5.2), info(.shoulderShrugs, 8.2, 13.0), info(.shoulderShrugs, 17.5, 22.4),
            no(.shoulderShrugs, 13.6, 17.2), no(.shoulderRolls, 13.6, 17.2),
        ]),
        MoveClip(file: "demo_camera.csv", note: "seated at a laptop, no stretching", neutral: 0.3...7.0, spans:
            seated.map { no($0, 0.3, 7.5) }),
    ]

    /// One analysed frame, smoothed and read.
    struct Frame { var t: Double; var g: Geometry?; var lm: Landmarks? }

    static func load(_ url: URL) throws -> [Frame] {
        let text = try String(contentsOf: url, encoding: .utf8)
        var lines = text.split(separator: "\n").map(String.init)
        guard !lines.isEmpty else { return [] }
        let head = lines.removeFirst().split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        var col: [String: Int] = [:]
        for (i, h) in head.enumerated() where col[h] == nil { col[h] = i }
        let names: [(Landmarks.Joint, String)] = [(.nose, "nose"), (.leftEar, "leftEar"), (.rightEar, "rightEar"),
            (.leftShoulder, "leftShoulder"), (.rightShoulder, "rightShoulder"), (.leftElbow, "leftElbow"),
            (.rightElbow, "rightElbow"), (.leftWrist, "leftWrist"), (.rightWrist, "rightWrist")]
        var smoother = PoseSmoother(), reader = GeometryReader()
        var out: [Frame] = [], last: Double?
        for line in lines {
            let f = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            func v(_ k: String) -> Double? { col[k].flatMap { $0 < f.count ? Double(f[$0]) : nil } }
            guard let t = v("t") else { continue }
            let aspect = v("aspect") ?? 4.0 / 3.0
            var pts: [Landmarks.Joint: Landmarks.Point] = [:]
            if (v("nBodies") ?? 0) > 0 {
                for (j, n) in names {
                    if let x = v(n + "_x"), let y = v(n + "_y"), let c = v(n + "_c") { pts[j] = Landmarks.Point(x: x, y: y, confidence: c) }
                }
            }
            var face: FaceBox?
            if (v("nFaces") ?? 0) > 0, let x = v("face_x"), let y = v("face_y"), let w = v("face_w"), let h = v("face_h") {
                face = FaceBox(x: x, y: y, w: w, h: h, roll: v("roll"), yaw: v("yaw"), pitch: v("pitch"), confidence: v("face_conf") ?? 0.9)
            }
            let dt = last.map { t - $0 } ?? 0
            last = t
            if pts.isEmpty && face == nil { out.append(Frame(t: t, g: nil, lm: nil)); continue }
            let (lm, fb) = smoother(Landmarks(pts), face: face, at: t)
            out.append(Frame(t: t, g: reader.read(lm, face: fb, aspect: aspect, dt: dt), lm: pts.isEmpty ? nil : lm))
        }
        return out
    }

    /// Median references from the neutral span (the clip has no Calibration of its own).
    static func baseline(_ frames: [Frame]) -> Baseline {
        let gs = frames.compactMap(\.g)
        func med(_ k: (Geometry) -> Double?) -> Double? {
            let v = gs.compactMap(k).sorted()
            return v.isEmpty ? nil : v[v.count / 2]
        }
        let faceH = med { $0.faceH }, sw = med { $0.sw }
        let refs = PostureRefs(shX: med { $0.shX } ?? 0.5, shY: med { $0.shY } ?? 0.8, sw: sw ?? 0.3, tilt: med { $0.tilt } ?? 0,
                               headNose: med { g in g.noseY.flatMap { n in g.shY.flatMap { s in g.faceH.map { (s - n) / $0 } } } },
                               faceH: faceH, roll: med { $0.roll }, yaw: med { $0.yaw }, pitch: med { $0.pitch })
        return Baseline(refs: refs, faceRatio: faceH.flatMap { f in sw.map { f / $0 } } ?? 0.57, n: gs.count)
    }

    /// Runs every clip found in `dir`. Returns false if any judged span fails.
    static func run(_ dir: URL) -> Bool {
        print("\n" + pad("clip / span", 30) + pad("move", 18) + pad("want", 6) + pad("matched", 9) + pad("peak", 7) + pad("reps", 6) + "verdict")
        var ok = true, judged = 0
        for clip in all {
            let url = dir.appendingPathComponent(clip.file)
            guard let frames = try? load(url) else { print("\(clip.file): not found, skipped"); continue }
            let base = baseline(frames.filter { clip.neutral.contains($0.t) })
            print("\(clip.file): \(clip.note)")
            for span in clip.spans {
                var judge = MoveJudge(span.id)
                let isReps = if case .reps = Move.library(span.id).kind { true } else { false }
                var inSpan = 0, matched = 0, reps = 0, up = false, peak = 0.0
                var prev: Double?
                // Three seconds before the span give the judge its resting level, as the Watch does.
                for f in frames where f.t >= span.from - 3 && f.t <= span.to {
                    let dt = prev.map { f.t - $0 } ?? 0
                    prev = f.t
                    let fit = judge.fit(g: f.g, lm: f.lm, base: base, stood: false, away: false, dtSim: dt)
                    guard f.t >= span.from else { continue }
                    inSpan += 1
                    peak = max(peak, fit.progress)
                    if fit.matched { matched += 1; up = true }
                    if isReps && up && !fit.matched && fit.released { up = false; reps += 1 }
                }
                let share = inSpan > 0 ? Double(matched) / Double(inSpan) : 0
                var verdict = "—"
                if let want = span.expect {
                    let pass = want ? (isReps ? reps >= 1 : share >= 0.3) : (share <= 0.1 && reps == 0)
                    verdict = pass ? "ok" : "FAIL"
                    ok = ok && pass
                    judged += 1
                }
                let label = String(format: "  %.1f–%.1f s", span.from, span.to)
                print(pad(label, 30) + pad(span.id.rawValue, 18) + pad(span.expect.map { $0 ? "yes" : "no" } ?? "?", 6)
                      + pad(String(format: "%3.0f%%", share * 100), 9) + pad(String(format: "%.2f", peak), 7) + pad(isReps ? "\(reps)" : "", 6) + verdict)
            }
        }
        print("moves: \(judged) spans judged, " + (ok ? "all pass" : "some FAIL"))
        return ok
    }
}
