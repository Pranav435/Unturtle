import Foundation
import AVFoundation
import Vision
import CoreImage
import CoreMedia
import simd

let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let track = asset.tracks(withMediaType: .video)[0]
let reader = try! AVAssetReader(asset: asset)
let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
reader.add(out); reader.startReading()
let ci = CIContext()
func small(_ pb: CVPixelBuffer) -> CVPixelBuffer {
  var o: CVPixelBuffer?
  CVPixelBufferCreate(nil, 160, 120, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary, &o)
  let img = CIImage(cvPixelBuffer: pb)
  let s = CGAffineTransform(scaleX: 160 / img.extent.width, y: 120 / img.extent.height)
  ci.render(img.transformed(by: s), to: o!)
  return o!
}
func pct(_ a: [Double], _ p: Double) -> Double {
  if a.isEmpty { return .nan }
  let s = a.sorted(); let i = p * Double(s.count - 1); let lo = Int(i.rounded(.down)), hi = Int(i.rounded(.up))
  return s[lo] + (s[hi] - s[lo]) * (i - Double(lo))
}
struct R { var t: Double; var v: [String: Double] }
var rows: [R] = []
var tms: [String: [Double]] = [:]
var errs: [String: String] = [:]
var meta: [String] = []
func tick(_ k: String, _ t0: UInt64) { tms[k, default: []].append(Double(DispatchTime.now().uptimeNanoseconds - t0) / 1e6) }
var idx = 0
var firstSmall: CVPixelBuffer? = nil
var prevSmall: CVPixelBuffer? = nil
var seen3D = false
while let sb = out.copyNextSampleBuffer() {
  defer { idx += 1 }
  if idx % 2 != 0 { continue }
  guard let pb = CMSampleBufferGetImageBuffer(sb) else { continue }
  let t = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
  let W = Double(CVPixelBufferGetWidth(pb)), H = Double(CVPixelBufferGetHeight(pb))
  var v: [String: Double] = [:]
  let h = VNImageRequestHandler(cvPixelBuffer: pb, orientation: .up, options: [:])
  // 2D body
  let r2 = VNDetectHumanBodyPoseRequest()
  var t0 = DispatchTime.now().uptimeNanoseconds
  try? h.perform([r2]); tick("2D", t0)
  var best: VNHumanBodyPoseObservation? = nil; var bw = -1.0
  for o in r2.results ?? [] {
    guard let a = try? o.recognizedPoint(.leftShoulder), let b = try? o.recognizedPoint(.rightShoulder) else { continue }
    let w = hypot(Double(a.x - b.x) * W, Double(a.y - b.y) * H)
    if w > bw { bw = w; best = o }
  }
  var swPx = Double.nan
  if let o = best, let a = try? o.recognizedPoint(.leftShoulder), let b = try? o.recognizedPoint(.rightShoulder), a.confidence > 0, b.confidence > 0 {
    swPx = bw
    v["swPx"] = swPx
    if let le = try? o.recognizedPoint(.leftEye), let re = try? o.recognizedPoint(.rightEye) {
      v["lEyeC"] = Double(le.confidence); v["rEyeC"] = Double(re.confidence)
      if le.confidence > 0 && re.confidence > 0 { v["eyeRatio"] = hypot(Double(le.x - re.x) * W, Double(le.y - re.y) * H) / swPx }
    }
  }
  v["has2D"] = swPx.isNaN ? 0 : 1
  // 3D
  let r3 = VNDetectHumanBodyPose3DRequest()
  t0 = DispatchTime.now().uptimeNanoseconds
  do { try h.perform([r3]) } catch { errs["3D"] = "\(error)" }
  tick("3D", t0)
  let o3 = r3.results ?? []
  v["n3D"] = Double(o3.count)
  if let o = o3.first {
    if !seen3D { seen3D = true
      meta.append("3D joints: \(o.availableJointNames.map{$0.rawValue.rawValue}.joined(separator: ","))")
      meta.append("3D bodyHeight=\(o.bodyHeight) heightEstimation=\(o.heightEstimation.rawValue) (0=reference?,1=measured?)") }
    v["bodyHeight"] = Double(o.bodyHeight); v["hEst"] = Double(o.heightEstimation.rawValue)
    func cam(_ j: VNHumanBodyPose3DObservation.JointName) -> simd_float4? { (try? o.cameraRelativePosition(j)).map { $0.columns.3 } }
    if let hd = cam(.centerHead), let tp = cam(.topHead), let sh = cam(.centerShoulder) {
      v["dz_center"] = Double(hd.z - sh.z); v["dz_top"] = Double(tp.z - sh.z)
      v["dy_center"] = Double(hd.y - sh.y); v["dx_center"] = Double(hd.x - sh.x)
      v["shZ"] = Double(sh.z); v["hdZ"] = Double(hd.z)
      v["dist3"] = Double(simd_length(SIMD3(hd.x-sh.x, hd.y-sh.y, hd.z-sh.z)))
    }
    // body-local (root-relative) model positions
    if let a = try? o.recognizedPoint(.centerHead), let b = try? o.recognizedPoint(.centerShoulder) {
      v["loc_dz"] = Double(a.position.columns.3.z - b.position.columns.3.z)
      v["loc_dy"] = Double(a.position.columns.3.y - b.position.columns.3.y)
    }
  }
  // Face
  let rf = VNDetectFaceRectanglesRequest()
  t0 = DispatchTime.now().uptimeNanoseconds
  do { try h.perform([rf]) } catch { errs["face"] = "\(error)" }
  tick("face", t0)
  if !seen3D && false {}
  if let f = (rf.results ?? []).max(by: { $0.boundingBox.height < $1.boundingBox.height }) {
    if v["nf"] == nil { meta.append("") }
    v["nFace"] = Double(rf.results!.count); v["faceRev"] = Double(rf.revision)
    v["roll"] = f.roll.map { Double(truncating: $0) * 180 / .pi } ?? .nan
    v["yaw"] = f.yaw.map { Double(truncating: $0) * 180 / .pi } ?? .nan
    v["pitch"] = f.pitch.map { Double(truncating: $0) * 180 / .pi } ?? .nan
    v["faceH"] = Double(f.boundingBox.height)
    v["faceHpx"] = Double(f.boundingBox.height) * H
    if !swPx.isNaN { v["faceH_sw"] = Double(f.boundingBox.height) * H / swPx }
  } else { v["nFace"] = 0 }
  // registration
  let sm = small(pb)
  if let p = prevSmall, let f0 = firstSmall {
    for (k, ref) in [("regPrev", p), ("regFirst", f0)] {
      let rr = VNTranslationalImageRegistrationRequest(targetedCVPixelBuffer: ref)
      let hs = VNImageRequestHandler(cvPixelBuffer: sm, options: [:])
      t0 = DispatchTime.now().uptimeNanoseconds
      do { try hs.perform([rr]) } catch { errs["reg"] = "\(error)" }
      tick(k, t0)
      if let ob = rr.results?.first as? VNImageTranslationAlignmentObservation { v[k+"_tx"] = Double(ob.alignmentTransform.tx); v[k+"_ty"] = Double(ob.alignmentTransform.ty) }
    }
  }
  if firstSmall == nil { firstSmall = sm }
  prevSmall = sm
  rows.append(R(t: t, v: v))
}
let segs: [(String, Double, Double)] = [("calib", 0.3, 9.0), ("lean", 11.2, 18.2), ("away", 18.2, 1e9)]
func f(_ x: Double) -> String { x.isNaN ? "nan" : String(format: "%.3f", x) }
print("frames=\(rows.count)"); meta.filter{!$0.isEmpty}.forEach { print($0) }; print("errors: \(errs)")
func vals(_ s: (String, Double, Double), _ k: String) -> [Double] { rows.filter { $0.t >= s.1 && $0.t < s.2 }.compactMap { $0.v[k] }.filter { !$0.isNaN } }
func stat(_ name: String, _ k: String, abs: Bool = false, noise: Bool = false) {
  var line = name.padding(toLength: 12, withPad: " ", startingAt: 0)
  for s in segs {
    var a = vals(s, k); if abs { a = a.map { Swift.abs($0) } }
    var n = ""
    if noise { // consecutive-sample deltas (only where both present)
      let rs = rows.filter { $0.t >= s.1 && $0.t < s.2 }
      var d: [Double] = []
      for i in 1..<max(rs.count,1) { if let x = rs[i].v[k], let y = rs[i-1].v[k], !x.isNaN, !y.isNaN { d.append(Swift.abs(x - y)) } }
      n = " dMed=\(f(pct(d, 0.5)))"
    }
    line += " | \(s.0) n=\(a.count) med=\(f(pct(a,0.5))) IQR=[\(f(pct(a,0.25))),\(f(pct(a,0.75)))]\(n)"
  }
  print(line)
}
print("\n-- detection rates")
for s in segs { let rs = rows.filter { $0.t >= s.1 && $0.t < s.2 }; let c = Double(rs.count)
  print(s.0, "n=\(rs.count) 3D=\(f(Double(rs.filter{($0.v["n3D"] ?? 0) > 0}.count)/c)) face=\(f(Double(rs.filter{($0.v["nFace"] ?? 0) > 0}.count)/c)) 2Dshoulders=\(f(Double(rs.filter{$0.v["has2D"] == 1}.count)/c)) eyesBoth>0=\(f(Double(rs.filter{$0.v["eyeRatio"] != nil}.count)/c)) 3Dmulti=\(rs.filter{($0.v["n3D"] ?? 0) > 1}.count)") }
print("\n-- stats per segment")
for (n, k) in [("dz_center(m)","dz_center"),("dz_top(m)","dz_top"),("dy_center(m)","dy_center"),("dx_center(m)","dx_center"),("loc_dz(m)","loc_dz"),("loc_dy(m)","loc_dy"),("dist3(m)","dist3"),("shZ(m)","shZ"),("bodyHeight","bodyHeight"),("hEst","hEst")] { stat(n, k, noise: true) }
for (n, k) in [("pitch(deg)","pitch"),("yaw(deg)","yaw"),("roll(deg)","roll"),("faceH/sw","faceH_sw"),("faceHpx","faceHpx"),("swPx","swPx"),("lEyeC","lEyeC"),("rEyeC","rEyeC"),("eye/sw","eyeRatio")] { stat(n, k, noise: n.hasPrefix("pitch") || n.hasPrefix("face")) }
for k in ["regPrev_tx","regPrev_ty","regFirst_tx","regFirst_ty"] { stat("|"+k+"|", k, abs: true) }
print("\n-- cost ms p50/p95/max")
for (k, a) in tms.sorted(by: { $0.key < $1.key }) { print(k.padding(toLength: 10, withPad: " ", startingAt: 0), f(pct(a,0.5)), f(pct(a,0.95)), f(a.max() ?? 0), "n=\(a.count)") }
// csv
var csv = "t," + ["n3D","dz_center","dz_top","dy_center","loc_dz","bodyHeight","hEst","nFace","pitch","yaw","roll","faceH_sw","swPx","lEyeC","rEyeC","eyeRatio","regPrev_tx","regPrev_ty","regFirst_tx","regFirst_ty"].joined(separator: ",") + "\n"
for r in rows { csv += String(r.t) + "," + ["n3D","dz_center","dz_top","dy_center","loc_dz","bodyHeight","hEst","nFace","pitch","yaw","roll","faceH_sw","swPx","lEyeC","rEyeC","eyeRatio","regPrev_tx","regPrev_ty","regFirst_tx","regFirst_ty"].map { r.v[$0].map { String($0) } ?? "" }.joined(separator: ",") + "\n" }
try! csv.write(toFile: CommandLine.arguments[2], atomically: true, encoding: .utf8)
