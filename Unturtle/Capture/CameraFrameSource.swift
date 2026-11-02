import AVFoundation
import CoreVideo
import Foundation

/// The Mac's camera, 640×480 BGRA where the device allows it. Late frames are dropped.
nonisolated final class CameraFrameSource: NSObject, FrameSource, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    var onFrame: (@Sendable (CVPixelBuffer, CMTime) -> Void)?

    private let queue = DispatchQueue(label: "com.unturtled.capture.camera")
    private let session = AVCaptureSession()
    private var configured = false
    /// Capture queue only.
    private var wantedFPS: Double?

    /// Capture queue only. nil: the system default.
    private var deviceID: String?

    init(deviceID: String? = nil) {
        self.deviceID = deviceID
        super.init()
    }

    /// The chosen camera if it is connected, else built-in first (so a nearby iPhone isn't picked by surprise).
    private static func device(id: String?) -> AVCaptureDevice? {
        if let id, let chosen = AVCaptureDevice(uniqueID: id) { return chosen }
        let found = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
            mediaType: .video, position: .unspecified
        ).devices
        return found.first { $0.deviceType == .builtInWideAngleCamera } ?? found.first ?? AVCaptureDevice.default(for: .video)
    }

    /// Switches camera, also while running. nil (or a camera that is gone) means the system default.
    func select(deviceID id: String?) {
        queue.async { [self] in
            deviceID = id
            guard configured else { return }
            guard let device = Self.device(id: id), let input = try? AVCaptureDeviceInput(device: device) else { return }
            session.beginConfiguration()
            for old in session.inputs { session.removeInput(old) }
            if session.canAddInput(input) { session.addInput(input) }
            session.commitConfiguration()
            applyFrameRate()
        }
    }

    func start() {
        queue.async { [self] in
            if !configured { configure() }
            if configured, !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    /// Only if the active format allows it; otherwise the rate is left as it is. A rate asked for
    /// before the first start is applied once the session is configured.
    func setFrameRate(_ fps: Double) {
        queue.async { [self] in
            wantedFPS = fps
            applyFrameRate()
        }
    }

    /// Capture queue only.
    private func applyFrameRate() {
        guard configured, let fps = wantedFPS, fps > 0, let device = (session.inputs.first as? AVCaptureDeviceInput)?.device else { return }
        guard device.activeFormat.videoSupportedFrameRateRanges.contains(where: { $0.minFrameRate <= fps && fps <= $0.maxFrameRate }) else { return }
        guard (try? device.lockForConfiguration()) != nil else { return }
        defer { device.unlockForConfiguration() }
        let duration = CMTime(value: 1, timescale: CMTimeScale(fps.rounded()))
        device.activeVideoMinFrameDuration = duration
        device.activeVideoMaxFrameDuration = duration
    }

    private func configure() {
        guard let device = Self.device(id: deviceID), let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        session.sessionPreset = session.canSetSessionPreset(.vga640x480) ? .vga640x480 : .medium
        if session.canAddInput(input) { session.addInput(input) }
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        configured = true
        applyFrameRate()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrame?(buffer, CMSampleBufferGetPresentationTimeStamp(sampleBuffer))
    }
}
