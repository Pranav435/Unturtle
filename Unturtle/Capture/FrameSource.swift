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
}

/// Frame source → PoseEstimator, on the capture queue. Only the Sendable `Snapshot`
/// (Landmarks and counters) is read from the main actor. The one exception is the
/// single-slot preview, filled only while the main window is visible and overwritten
/// by the next frame.
nonisolated final class CapturePipeline: @unchecked Sendable {
    struct Snapshot: Sendable {
        var landmarks: Landmarks?
        /// Host time (CACurrentMediaTime) the landmarks were produced at.
        var at: Double = -.infinity
        var framesRead = 0
        /// Rolling (EMA) inference ms, as the prototype's msAvg.
        var msRolling: Double = 0
        /// Plain mean of inference ms, excluding the first (warm-up) call.
        var msMean: Double = 0
        /// Width / height of the last frame.
        var aspect: Double = 4.0 / 3.0
    }

    let source: FrameSource
    private let pose = PoseEstimator()
    private let lock = NSLock()
    private var snapshot = Snapshot()
    private var previewSlot: CVPixelBuffer?
    private var previewWanted = false
    /// False once stop() is called, so frames already queued on the capture queue are dropped.
    private var running = false
    private var lastAnalysed: Double = -.infinity
    private var msCount = 0
    /// At most 15 analysed frames per second.
    private let minInterval = 1.0 / 15.0 - 0.003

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
        lock.withLock {
            running = false
            previewSlot = nil
            snapshot.landmarks = nil
            snapshot.at = -.infinity
        }
    }

    func latest() -> Snapshot { lock.withLock { snapshot } }

    /// The main window says whether it is visible. Hidden → the slot is emptied.
    func setPreviewWanted(_ wanted: Bool) {
        lock.withLock {
            previewWanted = wanted
            if !wanted { previewSlot = nil }
        }
    }

    /// The current preview frame, for the Inside panel's layer. nil when hidden or stopped.
    func previewSurface() -> IOSurface? {
        lock.withLock {
            guard let buffer = previewSlot, let surface = CVPixelBufferGetIOSurface(buffer) else { return nil }
            return surface.takeUnretainedValue()
        }
    }

    private func handle(_ buffer: CVPixelBuffer) {
        guard lock.withLock({ running }) else { return }
        let now = CACurrentMediaTime()
        guard now - lastAnalysed >= minInterval else { return }
        lastAnalysed = now
        let t0 = CACurrentMediaTime()
        let landmarks = pose.estimate(buffer)
        let ms = (CACurrentMediaTime() - t0) * 1000
        let aspect = Double(CVPixelBufferGetWidth(buffer)) / Double(max(1, CVPixelBufferGetHeight(buffer)))
        lock.withLock {
            guard running else { return }
            snapshot.landmarks = landmarks
            snapshot.at = now
            snapshot.framesRead += 1
            snapshot.aspect = aspect
            snapshot.msRolling = snapshot.framesRead == 1 ? ms : snapshot.msRolling * 0.98 + ms * 0.02
            if snapshot.framesRead > 1 {
                msCount += 1
                snapshot.msMean += (ms - snapshot.msMean) / Double(msCount)
            }
            previewSlot = previewWanted ? buffer : nil
        }
    }
}
