import Accelerate
import CoreMedia
import CoreVideo
import Foundation
import QuartzCore
import UnturtleCore
import Vision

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
        let (people, faces) = pose.analyse(buffer)
        let ms = (CACurrentMediaTime() - t0) * 1000
        let aspect = Double(CVPixelBufferGetWidth(buffer)) / Double(max(1, CVPixelBufferGetHeight(buffer)))

        // Background check: this frame is the new reference, or is due to be checked against it.
        let (makeReference, checkAgainst) = lock.withLock { () -> (Bool, Thumbnail?) in
            guard backgroundEnabled else { return (false, nil) }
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
            } else if let checkAgainst, let shift = Self.backgroundShift(reference: checkAgainst, current: current) {
                check = BackgroundCheck(t: now, shift: shift)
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

    private static func mask(_ pixels: inout [UInt8], _ regions: [CGRect]) {
        let w = thumbWidth, h = thumbHeight
        for r in regions {
            let x0 = max(0, Int((r.minX * Double(w)).rounded(.down))), x1 = min(w, Int((r.maxX * Double(w)).rounded(.up)))
            let y0 = max(0, Int((r.minY * Double(h)).rounded(.down))), y1 = min(h, Int((r.maxY * Double(h)).rounded(.up)))
            guard x0 < x1, y0 < y1 else { continue }
            for y in y0..<y1 { for x in x0..<x1 { pixels[y * w + x] = 128 } }
        }
    }

    private static func pixelBuffer(_ pixels: [UInt8]) -> CVPixelBuffer? {
        var out: CVPixelBuffer?
        guard CVPixelBufferCreate(nil, thumbWidth, thumbHeight, kCVPixelFormatType_OneComponent8, nil, &out) == kCVReturnSuccess, let out else { return nil }
        CVPixelBufferLockBaseAddress(out, [])
        defer { CVPixelBufferUnlockBaseAddress(out, []) }
        guard let base = CVPixelBufferGetBaseAddress(out) else { return nil }
        let stride = CVPixelBufferGetBytesPerRow(out)
        pixels.withUnsafeBufferPointer { src in
            for y in 0..<thumbHeight { memcpy(base + y * stride, src.baseAddress! + y * thumbWidth, thumbWidth) }
        }
        return out
    }

    /// Translation of `current` against `reference` as a fraction of the frame width, people
    /// masked out of both. nil on any error.
    private static func backgroundShift(reference: Thumbnail, current: Thumbnail) -> Double? {
        let regions = reference.regions + current.regions
        var a = reference.pixels, b = current.pixels
        mask(&a, regions)
        mask(&b, regions)
        guard let target = pixelBuffer(a), let image = pixelBuffer(b) else { return nil }
        let request = VNTranslationalImageRegistrationRequest(targetedCVPixelBuffer: target)
        let handler = VNImageRequestHandler(cvPixelBuffer: image, orientation: .up, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        guard let t = (request.results?.first as? VNImageTranslationAlignmentObservation)?.alignmentTransform else { return nil }
        return hypot(Double(t.tx), Double(t.ty)) / Double(thumbWidth)
    }
}
