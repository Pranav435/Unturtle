// THROWAWAY SPIKE: Apple Vision body pose on the stock clip. Not production.
import Foundation
import AVFoundation
import Vision
import CoreMedia

guard CommandLine.arguments.count > 1 else { print("usage: vision_spike.swift <clip>"); exit(1) }
let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let track = asset.tracks(withMediaType: .video)[0]
let reader = try! AVAssetReader(asset: asset)
let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
reader.add(out); reader.startReading()

let names: [(String, VNHumanBodyPoseObservation.JointName)] = [
  ("nose", .nose), ("lEar", .leftEar), ("rEar", .rightEar), ("lSh", .leftShoulder), ("rSh", .rightShoulder),
  ("lEl", .leftElbow), ("rEl", .rightElbow), ("lWr", .leftWrist), ("rWr", .rightWrist)]

struct F { var t: Double; var nObs: Int; var c: [String: Double]; var sw, shY, neck, neck1, nose, tilt, vis: Double; var plausible: Bool }

func pct(_ a: [Double], _ p: Double) -> Double {
  if a.isEmpty { return .nan }
  let s = a.sorted(); let i = p * Double(s.count - 1); let lo = Int(i.rounded(.down)), hi = Int(i.rounded(.up))
  return s[lo] + (s[hi] - s[lo]) * (i - Double(lo))
}
func f2(_ x: Double) -> String { x.isNaN ? "  nan" : String(format: "%.3f", x) }
func med(_ a: [Double]) -> Double { pct(a, 0.5) }

var frames: [F] = []
var times: [Double] = []
var idx = 0
while let sb = out.copyNextSampleBuffer() {
  defer { idx += 1 }
  if idx % 2 != 0 { continue }
  guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
  let t = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
  let req = VNDetectHumanBodyPoseRequest()
  let h = VNImageRequestHandler(cvPixelBuffer: pb, orientation: .up, options: [:])
  let t0 = DispatchTime.now().uptimeNanoseconds
  try? h.perform([req])
  times.append(Double(DispatchTime.now().uptimeNanoseconds - t0) / 1e6)
  let obs = req.results ?? []
  var best: VNHumanBodyPoseObservation? = nil; var bw = -1.0
  for o in obs {
    guard let a = try? o.recognizedPoint(.leftShoulder), let b = try? o.recognizedPoint(.rightShoulder) else { continue }
    let w = hypot(Double(a.x - b.x), Double(a.y - b.y))
    if w > bw { bw = w; best = o }
  }
  if best == nil, let o = obs.first { best = o }
  var c: [String: Double] = [:]; var P: [String: (x: Double, y: Double)] = [:]
  for (n, j) in names {
    if let o = best, let p = try? o.recognizedPoint(j) { c[n] = Double(p.confidence); P[n] = (Double(p.x), 1 - Double(p.y)) }
    else { c[n] = 0; P[n] = (0, 1) }
  }
  let vis = min(c["nose"]!, c["lSh"]!, c["rSh"]!, max(c["lEar"]!, c["rEar"]!))
  let l = P["lSh"]!, r = P["rSh"]!
  let sw = hypot(l.x - r.x, l.y - r.y)
  let shY = (l.y + r.y) / 2
  let earY = (P["lEar"]!.y + P["rEar"]!.y) / 2
  var earY1 = earY
  let lo = c["lEar"]! >= 0.3, ro = c["rEar"]! >= 0.3
  if lo != ro { earY1 = lo ? P["lEar"]!.y : P["rEar"]!.y }
  let d = max(sw, 1e-3)
  let neck = (shY - earY) / d, neck1 = (shY - earY1) / d, nose = (shY - P["nose"]!.y) / d
  var tilt = atan2(r.y - l.y, r.x - l.x) * 180 / .pi
  if tilt > 90 { tilt -= 180 }; if tilt < -90 { tilt += 180 }
  let plaus = sw > 0.04 && neck > 0.15 && neck < 2.5 && nose > 0.05 && shY < 0.97
  frames.append(F(t: t, nObs: obs.count, c: c, sw: sw, shY: shY, neck: neck, neck1: neck1, nose: nose, tilt: tilt, vis: vis, plausible: plaus))
}
print("analysed \(frames.count) frames (every 2nd), last t=\(f2(frames.last?.t ?? 0))")

print("\n== rows every 0.5s ==")
print("t      obs  nose  lSh   rSh   lEar  rEar  sw    shY   neck   neck1  noseF  vis   plaus")
var tt = 0.0
while tt <= (frames.last?.t ?? 0) + 0.01 {
  if let f = frames.min(by: { abs($0.t - tt) < abs($1.t - tt) }) {
    print(String(format: "%5.2f  %d    ", f.t, f.nObs) + ["nose","lSh","rSh","lEar","rEar"].map { f2(f.c[$0]!) }.joined(separator: " ") +
      " \(f2(f.sw)) \(f2(f.shY)) \(f2(f.neck)) \(f2(f.neck1)) \(f2(f.nose)) \(f2(f.vis)) \(f.plausible)")
  }
  tt += 0.5
}

let segs: [(String, Double, Double)] = [("calib 0.3-9.0", 0.3, 9.0), ("lean 11.2-18.2", 11.2, 18.2), ("away 18.2-end", 18.2, 1e9)]
func inSeg(_ s: (String, Double, Double)) -> [F] { frames.filter { $0.t >= s.1 && $0.t < s.2 } }

print("\n== distributions (min/p10/p25/p50/p75/max) ==")
for s in segs {
  let fs = inSeg(s)
  print("-- \(s.0): n=\(fs.count), plausible=\(f2(Double(fs.filter{$0.plausible}.count)/Double(max(fs.count,1))))")
  func line(_ n: String, _ a: [Double]) {
    print("  \(n.padding(toLength: 5, withPad: " ", startingAt: 0)) " + [0, 0.1, 0.25, 0.5, 0.75, 1].map { f2(pct(a, $0)) }.joined(separator: " "))
  }
  line("vis", fs.map { $0.vis })
  for (n, _) in names { line(n, fs.map { $0.c[n]! }) }
}

print("\n== per-gate drift ==")
for G in [0.2, 0.3, 0.4, 0.5, 0.6] {
  let base = inSeg(segs[0]).filter { $0.plausible && $0.vis > G }
  print("\nGate \(G): baseline samples=\(base.count)")
  guard !base.isEmpty else { print("  no baseline"); continue }
  let b = (neck: med(base.map{$0.neck}), nose: med(base.map{$0.nose}), shY: med(base.map{$0.shY}), tilt: med(base.map{$0.tilt}))
  print("  baseline neck=\(f2(b.neck)) nose=\(f2(b.nose)) shY=\(f2(b.shY)) tilt=\(f2(b.tilt))")
  func drift(_ f: F) -> Double { 1 - (f.neck / b.neck + f.nose / b.nose) / 2 }
  let lean = inSeg(segs[1]); let leanP = lean.filter { $0.plausible && $0.vis > G }
  let d = leanP.map(drift)
  print("  lean: passed \(leanP.count)/\(lean.count)  drift mean=\(f2(d.reduce(0,+)/Double(max(d.count,1)))) p25=\(f2(pct(d,0.25))) p50=\(f2(pct(d,0.5))) p75=\(f2(pct(d,0.75))) frac>0.12=\(f2(Double(d.filter{$0>0.12}.count)/Double(max(d.count,1))))")
  let away = inSeg(segs[2]); let awayP = away.filter { $0.plausible && $0.vis > G }
  let da = awayP.map(drift)
  print("  away: pass gate+plausible \(awayP.count)/\(away.count) (\(f2(Double(awayP.count)/Double(max(away.count,1))))) mean drift of passing=\(f2(da.isEmpty ? .nan : da.reduce(0,+)/Double(da.count)))")
  for s in segs {
    let fs = inSeg(s)
    let st = fs.filter { $0.vis > G && $0.shY < b.shY - 0.08 }.count
    print("  stood signal \(s.0): \(f2(Double(st)/Double(max(fs.count,1)))) (\(st)/\(fs.count))")
  }
}

print("\n== Vision perform() timing over \(times.count) frames (ms) ==")
print("avg=\(f2(times.reduce(0,+)/Double(times.count))) p50=\(f2(pct(times,0.5))) p95=\(f2(pct(times,0.95))) max=\(f2(times.max() ?? 0))")
