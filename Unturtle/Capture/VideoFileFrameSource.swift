import AVFoundation
import CoreVideo
import Foundation
import QuartzCore
import UnturtleCore

/// Demo mode: the bundled stock clip stands in for the camera. Pulled at 30 Hz on its
/// own queue. The DemoDirector's cues seek and loop it. At the end of the clip it keeps
/// emitting the last frame.
nonisolated final class VideoFileFrameSource: FrameSource, @unchecked Sendable {
    var onFrame: (@Sendable (CVPixelBuffer, CMTime) -> Void)?

    private let queue = DispatchQueue(label: "com.unturtled.capture.video")
    private let player: AVPlayer
    private let output: AVPlayerItemVideoOutput
    private var timer: DispatchSourceTimer?
    private var loop: ClosedRange<Double>?
    private var last: CVPixelBuffer?
    private let timeLock = NSLock()
    private var clipTime: Double = 0

    init(url: URL) {
        let item = AVPlayerItem(url: url)
        output = AVPlayerItemVideoOutput(pixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: String](),
        ])
        item.add(output)
        player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.actionAtItemEnd = .pause
    }

    /// Seconds into the clip, readable from any thread.
    var currentTime: Double { timeLock.withLock { clipTime } }

    func start() {
        queue.async { [self] in
            guard timer == nil else { return }
            let t = DispatchSource.makeTimerSource(queue: queue)
            t.schedule(deadline: .now(), repeating: 1.0 / 30.0, leeway: .milliseconds(2))
            t.setEventHandler { [unowned self] in pull() }
            timer = t
            t.resume()
            player.play()
        }
    }

    func stop() {
        queue.async { [self] in
            player.pause()
            timer?.cancel()
            timer = nil
            last = nil
        }
    }

    /// The stock clip is pulled at a fixed 30 Hz.
    func setFrameRate(_ fps: Double) {}

    func apply(_ cue: DemoCue) {
        queue.async { [self] in
            if let s = cue.seek { seek(s) }
            loop = cue.loop
            if timer != nil { player.play() }
        }
    }

    private func seek(_ seconds: Double) {
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        timeLock.withLock { clipTime = seconds }
    }

    private func pull() {
        let now = player.currentTime().seconds
        if let loop, now >= loop.upperBound {
            seek(loop.lowerBound)
            player.play()
        } else if now.isFinite {
            timeLock.withLock { clipTime = now }
        }
        let itemTime = output.itemTime(forHostTime: CACurrentMediaTime())
        if output.hasNewPixelBuffer(forItemTime: itemTime),
           let buffer = output.copyPixelBuffer(forItemTime: itemTime, itemTimeForDisplay: nil) {
            last = buffer
        }
        if let last { onFrame?(last, itemTime) }
    }
}
