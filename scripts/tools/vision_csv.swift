// usage: swift vision_csv.swift <clip> <out.csv> [--crop x,y,w,h] [--fps 15] [--native] [--landmarks]
//   --landmarks: ALSO run VNDetectFaceLandmarksRequest (NOT used by the app) as a reference for where the nose,
//   eyes and face-contour ends are when body pose finds nobody. Adds lm_* columns.
//   --crop: normalised crop of the source frame, TOP-LEFT origin (choose a 4:3 pixel region).
//   Default: the (cropped) frame is rendered to 640x480 BGRA, like the app's camera frame.
//   --native: analyse the source frame as decoded (no crop, no resize).
// Runs VNDetectHumanBodyPoseRequest + VNDetectFaceRectanglesRequest (rev 3) in ONE handler,
// orientation .up, exactly like Unturtle's PoseEstimator, and writes one CSV row per analysed frame.
import AVFoundation
import CoreImage
import Foundation
import Vision

let args = CommandLine.arguments
guard args.count >= 3 else { fputs("usage: swift vision_csv.swift <clip> <out.csv> [--crop x,y,w,h] [--fps 15] [--native]\n", stderr); exit(2) }
var crop: CGRect? = nil
var fps = 15.0
var native = false
var landmarks = false
var i = 3
while i < args.count {
    switch args[i] {
    case "--crop":
        let v = args[i + 1].split(separator: ",").map { Double($0)! }
        crop = CGRect(x: v[0], y: v[1], width: v[2], height: v[3]); i += 2
    case "--fps": fps = Double(args[i + 1])!; i += 2
    case "--native": native = true; i += 1
    case "--landmarks": landmarks = true; i += 1
    default: fputs("unknown arg \(args[i])\n", stderr); exit(2)
    }
}

let asset = AVURLAsset(url: URL(fileURLWithPath: args[1]))
let track = asset.tracks(withMediaType: .video)[0]
let reader = try! AVAssetReader(asset: asset)
let out = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
reader.add(out)
reader.startReading()
let ci = CIContext()

let OW = 640, OH = 480
var outBuf: CVPixelBuffer?
CVPixelBufferCreate(nil, OW, OH, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary, &outBuf)

func prepare(_ pb: CVPixelBuffer) -> CVPixelBuffer {
    if native { return pb }
    var img = CIImage(cvPixelBuffer: pb)
    let W = img.extent.width, H = img.extent.height
    let c = crop ?? CGRect(x: 0, y: 0, width: 1, height: 1)
    // CoreImage is bottom-left origin: convert top-left crop to CI coordinates.
    let r = CGRect(x: c.minX * W, y: (1 - c.maxY) * H, width: c.width * W, height: c.height * H)
    img = img.cropped(to: r).transformed(by: CGAffineTransform(translationX: -r.minX, y: -r.minY))
    img = img.transformed(by: CGAffineTransform(scaleX: CGFloat(OW) / r.width, y: CGFloat(OH) / r.height))
    ci.render(img, to: outBuf!)
    return outBuf!
}

let bodyRequest = VNDetectHumanBodyPoseRequest()
let faceRequest: VNDetectFaceRectanglesRequest = {
    let r = VNDetectFaceRectanglesRequest()
    r.revision = VNDetectFaceRectanglesRequestRevision3
    return r
}()
let joints: [(String, VNHumanBodyPoseObservation.JointName)] = [
    ("nose", .nose), ("leftEar", .leftEar), ("rightEar", .rightEar),
    ("leftShoulder", .leftShoulder), ("rightShoulder", .rightShoulder),
    ("leftElbow", .leftElbow), ("rightElbow", .rightElbow),
    ("leftWrist", .leftWrist), ("rightWrist", .rightWrist),
]
var header = ["t", "aspect", "nBodies"]
for (n, _) in joints { header += [n + "_x", n + "_y", n + "_c"] }
header += ["nFaces", "face_x", "face_y", "face_w", "face_h", "roll", "yaw", "pitch", "face_conf"]
if landmarks { header += ["lm_nose_x", "lm_nose_y", "lm_leye_x", "lm_leye_y", "lm_reye_x", "lm_reye_y", "lm_c0_x", "lm_c0_y", "lm_c1_x", "lm_c1_y"] }
let lmRequest = VNDetectFaceLandmarksRequest()
var csv = header.joined(separator: ",") + "\n"

func s(_ d: Double) -> String { String(format: "%.5f", d) }
var next = 0.0
var nRows = 0
while let sb = out.copyNextSampleBuffer() {
    guard let src = CMSampleBufferGetImageBuffer(sb) else { continue }
    let t = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sb))
    if t + 1e-6 < next { continue }
    next += 1.0 / fps
    if next < t { next = t + 1.0 / fps }
    let pb = prepare(src)
    let W = Double(CVPixelBufferGetWidth(pb)), H = Double(CVPixelBufferGetHeight(pb))
    let handler = VNImageRequestHandler(cvPixelBuffer: pb, orientation: .up, options: [:])
    do { try handler.perform([bodyRequest, faceRequest]) } catch { fputs("perform failed at \(t): \(error)\n", stderr); continue }
    let bodies = bodyRequest.results ?? []
    // Single-person clips: if several bodies, keep the one with the highest summed confidence over our joints.
    var best: [VNHumanBodyPoseObservation.JointName: VNRecognizedPoint]? = nil
    var bestScore = -1.0
    for o in bodies {
        guard let pts = try? o.recognizedPoints(.all) else { continue }
        let score = joints.reduce(0.0) { $0 + Double(pts[$1.1]?.confidence ?? 0) }
        if score > bestScore { bestScore = score; best = pts }
    }
    var row = [String(format: "%.4f", t), s(W / H), String(bodies.count)]
    for (_, name) in joints {
        if let p = best?[name] {
            row += [s(Double(p.location.x)), s(1 - Double(p.location.y)), s(Double(p.confidence))]
        } else { row += ["", "", ""] }
    }
    let faces = faceRequest.results ?? []
    if let f = faces.max(by: { $0.boundingBox.height < $1.boundingBox.height }) {
        let b = f.boundingBox
        func deg(_ n: NSNumber?) -> String { n.map { s($0.doubleValue * 180 / .pi) } ?? "" }
        row += [String(faces.count), s(Double(b.minX)), s(1 - Double(b.minY + b.height)), s(Double(b.width)), s(Double(b.height)),
                deg(f.roll), deg(f.yaw), deg(f.pitch), s(Double(f.confidence))]
    } else {
        row += [String(faces.count), "", "", "", "", "", "", "", ""]
    }
    if landmarks {
        try? VNImageRequestHandler(cvPixelBuffer: pb, orientation: .up, options: [:]).perform([lmRequest])
        if let o = (lmRequest.results ?? []).max(by: { $0.boundingBox.height < $1.boundingBox.height }), let lm = o.landmarks {
            let size = CGSize(width: W, height: H)
            func cen(_ r: VNFaceLandmarkRegion2D?) -> [String] {
                guard let r, r.pointCount > 0 else { return ["", ""] }
                let p = r.pointsInImage(imageSize: size)
                let x = p.map { Double($0.x) }.reduce(0, +) / Double(p.count) / W
                let y = p.map { Double($0.y) }.reduce(0, +) / Double(p.count) / H
                return [s(x), s(1 - y)]
            }
            var ends = ["", "", "", ""]
            if let c = lm.faceContour, c.pointCount > 1 {
                let p = c.pointsInImage(imageSize: size)
                ends = [s(Double(p.first!.x) / W), s(1 - Double(p.first!.y) / H), s(Double(p.last!.x) / W), s(1 - Double(p.last!.y) / H)]
            }
            row += cen(lm.nose) + cen(lm.leftEye) + cen(lm.rightEye) + ends
        } else { row += Array(repeating: "", count: 10) }
    }
    csv += row.joined(separator: ",") + "\n"
    nRows += 1
}
try! csv.write(toFile: args[2], atomically: true, encoding: .utf8)
print("wrote \(nRows) rows to \(args[2])")
