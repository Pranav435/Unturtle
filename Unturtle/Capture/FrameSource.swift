import Accelerate
import CoreMedia
import CoreVideo
import Foundation
import QuartzCore
import UnturtleCore

/// Emits frames on its own serial capture queue (guardrail 1: frames stay there).
nonisolated protocol FrameSource: AnyObject, Sendable {
    /// Set before `start()`. Called on the capture queue only.
    var onFrame: (@Sendable (CVPixelBuffer, CMTime) -> Void)? { get set }
    func start()
    func stop()
    /// Ask for this many frames per second, where the source can. Sources that can't ignore it.
    func setFrameRate(_ fps: Double)
}

/// Frame source → PoseEstimator, on the capture queue. Only Sendable values (the `Snapshot`,
/// queued `PoseFrame`s and `BackgroundCheck`s) are read from the main actor. The exceptions
/// are the Break room's single mirror slot, filled only while the Break room is open and
/// overwritten by the next frame, and the background check's 160×120 grey thumbnail (ADR 0006),
/// which stays in this object's memory, is never written or shown, and is dropped on stop.
nonisolated final class CapturePipeline: @unchecked Sendable {
    /// Counters for the Autopilot. The frames themselves go through `drain()`.
    struct Snapshot: Sendable {
        /// Host time (CACurrentMediaTime) the last frame was analysed at.
        var at: Double = -.infinity
        var framesRead = 0
        /// Rolling (EMA) inference ms, as the prototype's msAvg.
        var msRolling: Double = 0
        /// Plain mean of inference ms, excluding the first (warm-up) call.
        var msMean: Double = 0
        /// Width / height of the last frame.
        var aspect: Double = 4.0 / 3.0
    }

    /// A 160×120 8-bit grey image plus the regions (normalised, top-left origin) where people were.
    private struct Thumbnail {
        var pixels: [UInt8]
        var regions: [CGRect]
    }

    let source: FrameSource
    private let pose = PoseEstimator()
    private let lock = NSLock()
    private var snapshot = Snapshot()
    /// The Break room's mirror: one pooled BGRA buffer, overwritten by every frame while wanted.
    private let mirror = MirrorRenderer()
    private var mirrorSlot: CVPixelBuffer?
    private var mirrorWanted = false
    /// False once stop() is called, so frames already queued on the capture queue are dropped.
    private var running = false
    /// Host time the next frame is due for pose analysis. Capture queue only.
    private var nextAnalysis: Double = -.infinity
    private var msCount = 0
    /// Pose analysis rate: 20 Hz while the Break room's mirror is wanted, so the Ghost, the
    /// joints and the move checks follow quick moves (15–18 ms a frame on an M4, about 30% of one
    /// core, during breaks only); 10 Hz otherwise.
    private static let breakRate = 20.0
    private static let monitorRate = 10.0
    /// Frame times jitter by a millisecond or two; a frame this early still counts as due.
    private static let dueSlack = 0.003

    /// Analysed frames and checks not yet drained; the oldest is dropped past `pendingCap`.
    private var pendingFrames: [PoseFrame] = []
    private var pendingBackground: [BackgroundCheck] = []
    private let pendingCap = 20

    private static let thumbWidth = 160
    private static let thumbHeight = 120
    private static let backgroundInterval = 5.0
    private var backgroundEnabled = false
    private var referenceRequested = false
    private var reference: Thumbnail?
    private var lastBackground: Double = -.infinity

    init(source: FrameSource) {
        self.source = source
        source.onFrame = { [unowned self] buffer, _ in self.handle(buffer) }
    }

    func start() {
        lock.withLock { running = true }
        source.start()
    }

    func stop() {
        source.stop()
        mirror.releasePool()
        lock.withLock {
            running = false
            mirrorSlot = nil
            snapshot.at = -.infinity
            pendingFrames.removeAll()
            pendingBackground.removeAll()
            reference = nil
            referenceRequested = false
        }
    }

    func latest() -> Snapshot { lock.withLock { snapshot } }

    /// Returns and clears the analysed frames and background checks queued since the last call.
    func drain() -> (frames: [PoseFrame], background: [BackgroundCheck]) {
        lock.withLock {
            defer {
                pendingFrames.removeAll()
                pendingBackground.removeAll()
            }
            return (pendingFrames, pendingBackground)
        }
    }

    /// Turns the periodic background check on or off (off by default).
    func setBackgroundChecks(enabled: Bool) {
        lock.withLock {
            backgroundEnabled = enabled
            if !enabled { referenceRequested = false }
        }
    }

    /// The next analysed frame becomes the reference thumbnail.
    func requestBackgroundReference() {
        lock.withLock { referenceRequested = true }
    }

    /// Drops the reference thumbnail (and any pending request for one).
    func clearBackgroundReference() {
        lock.withLock {
            reference = nil
            referenceRequested = false
        }
    }

    /// The Break room says whether it is on screen. Wanted → every frame (30 fps) goes through
    /// the MirrorRenderer into the single mirror slot, and pose analysis runs at 20 Hz (two frames
    /// in three). Not wanted → the slot is emptied, the source drops back to 15 fps and analysis
    /// to 10 Hz.
    func setMirrorWanted(_ wanted: Bool) {
        let fps: Double = lock.withLock {
            mirrorWanted = wanted
            if !wanted { mirrorSlot = nil }
            return mirrorWanted ? 30 : 15
        }
        if !wanted { mirror.releasePool() }
        source.setFrameRate(fps)
    }

    /// The current mirror frame, for the Break room's layer. nil when not wanted or stopped.
    func mirrorSurface() -> IOSurface? {
        lock.withLock {
            guard let buffer = mirrorSlot, let surface = CVPixelBufferGetIOSurface(buffer) else { return nil }
            return surface.takeUnretainedValue()
        }
    }

    private func handle(_ buffer: CVPixelBuffer) {
        guard lock.withLock({ running }) else { return }
        let now = CACurrentMediaTime()
        let wanted = lock.withLock { mirrorWanted }
        // The mirror runs on every frame, before the analysis rate applies.
        if wanted {
            let rendered = mirror.render(buffer)
            let keep = lock.withLock { () -> Bool in
                let k = mirrorWanted && running
                mirrorSlot = k ? rendered : nil
                return k
            }
            if !keep { mirror.releasePool() }   // a render in flight when the room closed
        }
        // Frames are analysed on a schedule, not after a minimum gap, so a 30 fps camera gives
        // 20 Hz (frames 33 and 67 ms apart) rather than 15. A late frame resets the schedule to
        // now instead of letting frames bunch up to catch up.
        guard now >= nextAnalysis - Self.dueSlack else { return }
        nextAnalysis = max(nextAnalysis + 1 / (wanted ? Self.breakRate : Self.monitorRate), now)
        let t0 = CACurrentMediaTime()
        guard case let (people, faces)? = pose.analyse(buffer) else { return }
        let ms = (CACurrentMediaTime() - t0) * 1000
        let aspect = Double(CVPixelBufferGetWidth(buffer)) / Double(max(1, CVPixelBufferGetHeight(buffer)))

        // Background check: this frame is the new reference, or is due to be checked against it.
        // Only once a body is found: until then nobody can be masked out, and a user Vision lost in
        // a slouch, or someone close to the lens, would read as the background moving.
        let bodyFound = !people.isEmpty
        let (makeReference, checkAgainst) = lock.withLock { () -> (Bool, Thumbnail?) in
            guard backgroundEnabled, bodyFound else { return (false, nil) }
            if referenceRequested { return (true, nil) }
            guard let reference, now - lastBackground >= Self.backgroundInterval else { return (false, nil) }
            return (false, reference)
        }
        var newReference: Thumbnail?
        var check: BackgroundCheck?
        if makeReference || checkAgainst != nil, let grey = Self.greyThumbnail(buffer) {
            let current = Thumbnail(pixels: grey, regions: Self.personRegions(people: people, faces: faces, aspect: aspect))
            if makeReference {
                newReference = current
            } else if let checkAgainst {
                check = Self.backgroundCheck(reference: checkAgainst, current: current, at: now)
            }
        }

        lock.withLock {
            guard running else { return }
            snapshot.at = now
            snapshot.framesRead += 1
            snapshot.aspect = aspect
            snapshot.msRolling = snapshot.framesRead == 1 ? ms : snapshot.msRolling * 0.98 + ms * 0.02
            if snapshot.framesRead > 1 {
                msCount += 1
                snapshot.msMean += (ms - snapshot.msMean) / Double(msCount)
            }
            pendingFrames.append(PoseFrame(t: now, aspect: aspect, people: people, faces: faces))
            if pendingFrames.count > pendingCap { pendingFrames.removeFirst(pendingFrames.count - pendingCap) }
            // The reference may have been cleared or the check disabled while this frame was analysed.
            guard backgroundEnabled else { return }
            if let newReference, referenceRequested {
                reference = newReference
                referenceRequested = false
                lastBackground = now
            } else if checkAgainst != nil {
                lastBackground = now  // after an error too: the next try is 5 s on
                if let check, reference != nil {
                    pendingBackground.append(check)
                    if pendingBackground.count > pendingCap { pendingBackground.removeFirst(pendingBackground.count - pendingCap) }
                }
            }
        }
    }

    // MARK: Background check (ADR 0006)

    /// BGRA frame → 160×120 grey, in memory only.
    private static func greyThumbnail(_ buffer: CVPixelBuffer) -> [UInt8]? {
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_32BGRA else { return nil }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        var src = vImage_Buffer(
            data: UnsafeMutableRawPointer(mutating: base),
            height: vImagePixelCount(CVPixelBufferGetHeight(buffer)),
            width: vImagePixelCount(CVPixelBufferGetWidth(buffer)),
            rowBytes: CVPixelBufferGetBytesPerRow(buffer)
        )
        var small = [UInt8](repeating: 0, count: thumbWidth * thumbHeight * 4)
        var grey = [UInt8](repeating: 0, count: thumbWidth * thumbHeight)
        let ok: Bool = small.withUnsafeMutableBytes { smallBytes in
            grey.withUnsafeMutableBytes { greyBytes in
                var dst = vImage_Buffer(data: smallBytes.baseAddress, height: vImagePixelCount(thumbHeight), width: vImagePixelCount(thumbWidth), rowBytes: thumbWidth * 4)
                guard vImageScale_ARGB8888(&src, &dst, nil, vImage_Flags(kvImageNoFlags)) == kvImageNoError else { return false }
                var out = vImage_Buffer(data: greyBytes.baseAddress, height: vImagePixelCount(thumbHeight), width: vImagePixelCount(thumbWidth), rowBytes: thumbWidth)
                // Memory order is B, G, R, A; Rec. 601 luma weights over 256.
                let matrix: [Int16] = [29, 150, 77, 0]
                return vImageMatrixMultiply_ARGB8888ToPlanar8(&dst, &out, matrix, 256, nil, 0, vImage_Flags(kvImageNoFlags)) == kvImageNoError
            }
        }
        return ok ? grey : nil
    }

    /// Where people are: per body, the box of confident joints padded by half the shoulder
    /// width and extended to the bottom; per face, its box padded by half its width.
    private static func personRegions(people: [Landmarks], faces: [FaceBox], aspect: Double) -> [CGRect] {
        var regions: [CGRect] = []
        for body in people {
            let pts = body.points.filter { $0.confidence >= 0.3 }
            guard let minX = pts.map(\.x).min(), let maxX = pts.map(\.x).max(), let minY = pts.map(\.y).min() else { continue }
            let l = body[.leftShoulder], r = body[.rightShoulder]
            let shoulders = l.confidence >= 0.3 && r.confidence >= 0.3 ? abs(l.x - r.x) : (maxX - minX)
            let padX = shoulders / 2
            let top = minY - padX * aspect  // the same distance in y units
            regions.append(CGRect(x: minX - padX, y: top, width: maxX - minX + 2 * padX, height: 1 - top))
        }
        for f in faces {
            let padX = f.w / 2
            let padY = padX * aspect
            regions.append(CGRect(x: f.x - padX, y: f.y - padY, width: f.w + 2 * padX, height: f.h + 2 * padY))
        }
        return regions
    }

    /// Which thumbnail pixels fall inside any of `regions`.
    private static func mask(_ regions: [CGRect]) -> [Bool] {
        let w = thumbWidth, h = thumbHeight
        var masked = [Bool](repeating: false, count: w * h)
        for r in regions {
            let x0 = max(0, Int((r.minX * Double(w)).rounded(.down))), x1 = min(w, Int((r.maxX * Double(w)).rounded(.up)))
            let y0 = max(0, Int((r.minY * Double(h)).rounded(.down))), y1 = min(h, Int((r.maxY * Double(h)).rounded(.up)))
            guard x0 < x1, y0 < y1 else { continue }
            for y in y0..<y1 { for x in x0..<x1 { masked[y * w + x] = true } }
        }
        return masked
    }

    /// Half size: each pixel the mean of four, masked if any of the four is.
    private static func halve(_ pixels: [UInt8], _ masked: [Bool], _ w: Int, _ h: Int) -> ([UInt8], [Bool]) {
        let w2 = w / 2, h2 = h / 2
        var small = [UInt8](repeating: 0, count: w2 * h2), smallMasked = [Bool](repeating: false, count: w2 * h2)
        for y in 0..<h2 {
            for x in 0..<w2 {
                let i = 2 * y * w + 2 * x
                small[y * w2 + x] = UInt8((Int(pixels[i]) + Int(pixels[i + 1]) + Int(pixels[i + w]) + Int(pixels[i + w + 1])) / 4)
                smallMasked[y * w2 + x] = masked[i] || masked[i + 1] || masked[i + w] || masked[i + w + 1]
            }
        }
        return (small, smallMasked)
    }

    /// A thumbnail laid out for the search: 1 where unmasked, and there the pixel (centred on 128)
    /// and its square, 0 elsewhere, inside a zero border as wide as the largest shift searched. A
    /// shifted pixel then never wraps to the next row, so one shift's sums are six whole-plane dot
    /// products (vDSP, fast in Debug builds too).
    private struct Planes {
        let h: Int, rx: Int, ry: Int, stride: Int
        /// Index of the first image row's left border.
        let rows: Int
        var on: [Float], v: [Float], v2: [Float]

        init(_ pixels: [UInt8], _ masked: [Bool], w: Int, h: Int, rx: Int, ry: Int) {
            self.h = h; self.rx = rx; self.ry = ry
            stride = w + 2 * rx
            rows = (ry + 1) * stride
            on = [Float](repeating: 0, count: (h + 2 * ry + 2) * stride)
            v = on
            v2 = on
            for y in 0..<h {
                for x in 0..<w where !masked[y * w + x] {
                    let i = rows + y * stride + rx + x, p = Float(pixels[y * w + x]) - 128
                    on[i] = 1; v[i] = p; v2[i] = p * p
                }
            }
        }
    }

    /// Zero-mean normalised correlation of `a` at (x, y) with `b` at (x + dx, y + dy), over pixels
    /// unmasked at both places. nil with fewer than `minCount` of them, or a flat background (variance
    /// under one grey level). `a` and `b` share one layout.
    private static func correlation(_ a: Planes, _ b: Planes, dx: Int, dy: Int, minCount: Int) -> Double? {
        guard abs(dx) <= a.rx, abs(dy) <= a.ry else { return nil }
        let offset = dy * a.stride + dx, count = vDSP_Length(a.h * a.stride)
        func dot(_ x: [Float], _ y: [Float]) -> Double {
            var r: Float = 0
            x.withUnsafeBufferPointer { x in
                y.withUnsafeBufferPointer { y in
                    vDSP_dotpr(x.baseAddress! + a.rows, 1, y.baseAddress! + a.rows + offset, 1, &r, count)
                }
            }
            return Double(r)
        }
        let n = dot(a.on, b.on)
        guard n >= Double(minCount) else { return nil }
        let sa = dot(a.v, b.on), sb = dot(a.on, b.v)
        let va = dot(a.v2, b.on) - sa * sa / n, vb = dot(a.on, b.v2) - sb * sb / n
        guard va > n, vb > n else { return nil }
        return (dot(a.v, b.v) - sa * sb / n) / (va * vb).squareRoot()
    }

    /// Where the background lines up best with the reference, people masked out of both, and how
    /// well, beside how well it lines up unshifted. Searched at half size over ±30% of the frame,
    /// then ±2 pixels at full size. nil when under a tenth of the thumbnail is background in both.
    /// (Vision's translational registration, used before, gave shifts of half the frame with the
    /// camera still, worst when leaning in left little background: false Camera moved prompts.)
    private static func backgroundCheck(reference: Thumbnail, current: Thumbnail, at t: Double) -> BackgroundCheck? {
        let w = thumbWidth, h = thumbHeight, minCount = w * h / 10
        let w2 = w / 2, h2 = h / 2, rx = w2 * 3 / 10, ry = h2 * 3 / 10
        let masked = mask(reference.regions + current.regions)
        let fullA = Planes(reference.pixels, masked, w: w, h: h, rx: 2 * rx + 2, ry: 2 * ry + 2)
        let fullB = Planes(current.pixels, masked, w: w, h: h, rx: 2 * rx + 2, ry: 2 * ry + 2)
        guard let still = correlation(fullA, fullB, dx: 0, dy: 0, minCount: minCount) else { return nil }
        let (a2, masked2) = halve(reference.pixels, masked, w, h), (b2, _) = halve(current.pixels, masked, w, h)
        let halfA = Planes(a2, masked2, w: w2, h: h2, rx: rx, ry: ry), halfB = Planes(b2, masked2, w: w2, h: h2, rx: rx, ry: ry)
        var coarse = (dx: 0, dy: 0, match: -Double.infinity)
        for dy in -ry...ry {
            for dx in -rx...rx {
                if let c = correlation(halfA, halfB, dx: dx, dy: dy, minCount: minCount / 4), c > coarse.match { coarse = (dx, dy, c) }
            }
        }
        var best = (dx: 0, dy: 0, match: still)
        for dy in (2 * coarse.dy - 2)...(2 * coarse.dy + 2) {
            for dx in (2 * coarse.dx - 2)...(2 * coarse.dx + 2) {
                if let c = correlation(fullA, fullB, dx: dx, dy: dy, minCount: minCount), c > best.match { best = (dx, dy, c) }
            }
        }
        return BackgroundCheck(t: t, dx: Double(best.dx) / Double(w), dy: Double(best.dy) / Double(w), match: best.match, still: still)
    }
}
