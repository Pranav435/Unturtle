import AVFoundation
import CoreImage
import Foundation
import UnturtleCore
import UnturtleReplay

// unturtle-replay                 the synthetic suite
// unturtle-replay --clip <mp4>    the suite, then the stock clip through Vision and a real Session
// unturtle-replay --moves <dir>   the suite, then the Break room's move checks on stretching clips (MoveClips.swift)
//
// Prints, per scene: slouches caught, median seconds to the first prompt, prompts while sitting
// fine (and per hour), and what the scene was there to check.

func pad(_ s: String, _ n: Int) -> String { s.count >= n ? s : s + String(repeating: " ", count: n - s.count) }

func printSuite() -> Bool {
    print(pad("scene", 44) + pad("caught", 9) + pad("detect", 9) + pad("false", 7) + pad("/hour", 8) + "notes")
    var ok = true
    for scene in Scenes.all {
        let r = Replay.run(scene)
        var notes: [String] = []
        if r.sawSomeoneNear { notes.append("someone near") }
        if r.sawSomeoneElse { notes.append("someone else") }
        if let p = r.scenePrompt { notes.append("scene: \(p.rawValue)") }
        if r.backToBaseline > 0 { notes.append("back ×\(r.backToBaseline)") }
        let named = Set(r.prompts.compactMap(\.posture)).map(\.name).sorted()
        if !named.isEmpty { notes.append("named: " + named.joined(separator: ", ")) }
        let detect = r.medianDetect.map { String(format: "%.1f s", $0) } ?? "—"
        print(pad(scene.name, 44) + pad("\(r.caught)/\(r.episodes)", 9) + pad(detect, 9) + pad("\(r.falsePrompts)", 7)
              + pad(String(format: "%.1f", r.falsePerHour), 8) + notes.joined(separator: "; "))
        if r.missed > 0 || r.falsePrompts > 0 { ok = false }
    }
    return ok
}

/// p50 of `xs`.
func p50(_ xs: [Double]) -> Double { xs.sorted()[xs.count / 2] }

/// Every 10 Hz frame of the clip, analysed once, keyed by clip time. Also times Vision at the
/// clip's size and at the camera's 640×480 (body pose + face rectangles in one request).
func analyse(_ url: URL) throws -> [(t: Double, frame: PoseFrame)] {
    let asset = AVURLAsset(url: url)
    let semaphore = DispatchSemaphore(value: 0)
    nonisolated(unsafe) var tracks: [AVAssetTrack] = []
    Task { tracks = (try? await asset.loadTracks(withMediaType: .video)) ?? []; semaphore.signal() }
    semaphore.wait()
    guard let track = tracks.first else { throw NSError(domain: "replay", code: 1, userInfo: [NSLocalizedDescriptionKey: "no video track"]) }
    let reader = try AVAssetReader(asset: asset)
    let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    reader.add(out)
    reader.startReading()
    let pose = PoseEstimator(), small = PoseEstimator()
    let ci = CIContext()
    var frames: [(Double, PoseFrame)] = []
    var msNative: [Double] = [], msVGA: [Double] = []
    var size = (0, 0)
    var next = 0.0
    while let sample = out.copyNextSampleBuffer() {
        let t = CMSampleBufferGetPresentationTimeStamp(sample).seconds
        guard t >= next, let buffer = CMSampleBufferGetImageBuffer(sample) else { continue }
        next = t + 0.1
        var t0 = CFAbsoluteTimeGetCurrent()
        guard case let (people, faces)? = pose.analyse(buffer) else { continue }
        msNative.append((CFAbsoluteTimeGetCurrent() - t0) * 1000)
        var vga: CVPixelBuffer?
        CVPixelBufferCreate(nil, 640, 480, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary, &vga)
        if let vga {
            let img = CIImage(cvPixelBuffer: buffer)
            ci.render(img.transformed(by: CGAffineTransform(scaleX: 640 / img.extent.width, y: 480 / img.extent.height)), to: vga)
            t0 = CFAbsoluteTimeGetCurrent()
            _ = small.analyse(vga)
            msVGA.append((CFAbsoluteTimeGetCurrent() - t0) * 1000)
        }
        size = (CVPixelBufferGetWidth(buffer), CVPixelBufferGetHeight(buffer))
        let aspect = Double(size.0) / Double(size.1)
        frames.append((t, PoseFrame(t: t, aspect: aspect, people: people, faces: faces)))
    }
    if msNative.count > 2 && msVGA.count > 2 {
        print(String(format: "\nVision per frame (p50, warm-up dropped): %.1f ms at %d×%d, %.1f ms at 640×480",
                     p50(Array(msNative.dropFirst())), size.0, size.1, p50(Array(msVGA.dropFirst()))))
    }
    return frames
}

/// Calibrates on the seated section (comfortable) and the leaning-in section (slouch), then plays
/// seated → leaning in (looped ~40 s) → seated, at real speed. Prints the timeline and the verdict.
func runClip(_ url: URL) throws -> Bool {
    let frames = try analyse(url)
    func at(_ clip: Double) -> PoseFrame? { frames.min { abs($0.t - clip) < abs($1.t - clip) }?.frame }
    var c = SessionConfig()
    c.clock = SimClock(demo: true)
    c.sceneChecks = false
    c.calSpeed = 2.5
    var s = Session(config: c)
    _ = s.perform(.consent)
    var host = 1000.0, sinceFrame = 1.0
    var clip = 0.3
    func tick(_ loop: ClosedRange<Double>, label: String) -> [SessionEffect] {
        var fx: [SessionEffect] = []
        let dt = 1.0 / 30
        sinceFrame += dt
        var batch: [PoseFrame] = []
        if sinceFrame >= 0.1, var f = at(clip) { f.t = host; batch.append(f); sinceFrame = 0 }
        fx = s.tick(frames: batch, dtReal: dt)
        host += dt
        clip += dt * (s.mode == .calibrating ? c.calSpeed : 1)
        if clip > loop.upperBound { clip = loop.lowerBound }
        return fx
    }
    while s.mode == .calibrating {
        if s.calibrator.step == .slouchUnclear { _ = s.perform(.useStandardLines); continue }
        if s.calibrator.step == .failed { break }
        let slouching = [.getReady, .slouch].contains(s.calibrator.step)
        if slouching && clip < 11.2 { clip = 11.2 }
        _ = tick(slouching ? 11.2...18.2 : 0.3...9.0, label: "calibrating")
    }
    guard let base = s.detector?.base else { print("clip: calibration failed"); return false }
    print("\nclip calibrated from \(base.n) samples. Lines: " + Posture.allCases.map { "\($0.name) \($0.format(base.line($0)))" }.joined(separator: ", "))

    var verdict = true
    var values: [String: [Posture: [Double]]] = [:]
    func play(_ seconds: Double, from start: Double, loop: ClosedRange<Double>, label: String) -> [(Double, Int, Posture?)] {
        clip = start
        var shown: [(Double, Int, Posture?)] = []
        let t0 = host
        while host < t0 + seconds {
            for e in tick(loop, label: label) {
                if case .showPrompt(let l, let p) = e { shown.append((host - t0, l, p)) }
                if case .showInvite(let why) = e {
                    if case .posture(let p) = why { shown.append((host - t0, 3, p)) } else { shown.append((host - t0, 3, nil)) }
                }
                if case .backToBaseline = e { print(String(format: "  %@ +%.1f s  back to your baseline", label, host - t0)) }
            }
            if let r = s.detector?.reading { for (p, v) in r.values { values[label, default: [:]][p, default: []].append(v) } }
        }
        for (t, l, p) in shown { print(String(format: "  %@ +%.1f s  level %d %@", label, t, l, p?.name ?? "")) }
        return shown
    }
    let fine1 = play(30, from: 0.3, loop: 0.3...9.0, label: "seated")
    let lean = play(40, from: 11.2, loop: 11.2...18.2, label: "leaning in")
    let fine2 = play(30, from: 0.3, loop: 0.3...9.0, label: "seated again")
    for label in ["seated", "leaning in"] {
        let line = Posture.allCases.map { p -> String in
            let v = values[label]?[p] ?? []
            return "\(p.name) \(v.isEmpty ? "—" : p.format(v.sorted()[v.count / 2]))"
        }.joined(separator: ", ")
        print("  median \(label): \(line)")
    }
    let falseCount = (fine1 + fine2).filter { $0.1 == 1 || $0.1 == 3 }.count
    if let first = lean.first(where: { $0.1 == 1 || $0.1 == 3 }) {
        print(String(format: "clip: leaning in caught after %.1f s (%@); false prompts while seated: %d", first.0, first.2?.name ?? "—", falseCount))
    } else {
        print("clip: leaning in MISSED; false prompts while seated: \(falseCount)")
        verdict = false
    }
    return verdict && falseCount == 0
}

var ok = printSuite()
let args = CommandLine.arguments
if let i = args.firstIndex(of: "--clip"), i + 1 < args.count {
    do { ok = try runClip(URL(fileURLWithPath: args[i + 1])) && ok } catch { print("clip: \(error.localizedDescription)"); ok = false }
}
if let i = args.firstIndex(of: "--moves"), i + 1 < args.count {
    ok = MoveClips.run(URL(fileURLWithPath: args[i + 1])) && ok
}
print(ok ? "REPLAY pass" : "REPLAY FAIL")
exit(ok ? 0 : 1)
