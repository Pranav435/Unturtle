import AVFoundation
import CoreVideo
import Foundation

/// The Mac's camera, 640×480 BGRA where the device allows it. Late frames are dropped.
nonisolated final class CameraFrameSource: NSObject, FrameSource, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    var onFrame: (@Sendable (CVPixelBuffer, CMTime) -> Void)?

    private let queue = DispatchQueue(label: "com.unturtled.capture.camera")
    private let session = AVCaptureSession()
    private var configured = false
    /// Capture queue only: start() was called and stop() wasn't.
    private var wantRunning = false
    /// Capture queue only.
    private var wantedFPS: Double?

    /// Capture queue only. The camera asked for (nil: the system default). A fallback doesn't change it.
    private var deviceID: String?

    /// Capture queue only. Observers for the active device unplugged and for session runtime errors.
    private var observers: [NSObjectProtocol] = []
    /// A camera was plugged in (set once, when configured).
    private var connected: NSObjectProtocol?

    init(deviceID: String? = nil) {
        self.deviceID = deviceID
        super.init()
    }

    deinit {
        for o in observers + [connected].compactMap({ $0 }) { NotificationCenter.default.removeObserver(o) }
    }

    /// Capture queue only. Falls back to the system default when the active camera goes away or errors.
    private func observe(device: AVCaptureDevice) {
        for o in observers { NotificationCenter.default.removeObserver(o) }
        let center = NotificationCenter.default
        let gone = center.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification, object: device, queue: nil) { [weak self] _ in
            guard let self else { return }
            self.queue.async { self.attach(nil) }
        }
        let failed = center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: nil) { [weak self] _ in
            guard let self else { return }
            self.queue.async { self.attach(nil) }
        }
        observers = [gone, failed]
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
            attach(id)
        }
    }

    /// Capture queue only. Moves the session to the camera for `id`, or the default if it's gone.
    private func attach(_ id: String?) {
        guard configured else { return }
        guard let device = Self.device(id: id), let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        // An unplugged camera's input is dead: drop it first, so its replacement can be added.
        for case let o as AVCaptureDeviceInput in session.inputs where !o.device.isConnected { session.removeInput(o) }
        // Add the new input before removing the old ones, so a failed add keeps the old camera.
        let old = session.inputs
        if session.canAddInput(input) {
            session.addInput(input)
            for o in old { session.removeInput(o) }
            observe(device: device)
        }
        session.sessionPreset = session.canSetSessionPreset(.vga640x480) ? .vga640x480 : .medium
        session.commitConfiguration()
        applyFrameRate()
        if wantRunning, !session.isRunning { session.startRunning() }
    }

    /// Capture queue only. A camera plugged in: back to the chosen one when it returns, or to any
    /// camera when the session has none live (the only camera was unplugged and plugged back in).
    private func watchConnections() {
        connected = NotificationCenter.default.addObserver(forName: AVCaptureDevice.wasConnectedNotification, object: nil, queue: nil) { [weak self] note in
            guard let self, let id = (note.object as? AVCaptureDevice)?.uniqueID else { return }
            self.queue.async {
                let live = self.session.inputs.contains { ($0 as? AVCaptureDeviceInput)?.device.isConnected == true }
                if !live || id == self.deviceID { self.attach(self.deviceID) }
            }
        }
    }

    func start() {
        queue.async { [self] in
            wantRunning = true
            if !configured { configure() }
            if configured, !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [self] in
            wantRunning = false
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
        if session.canAddInput(input) { session.addInput(input); observe(device: device) }
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        configured = true
        applyFrameRate()
        watchConnections()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrame?(buffer, CMSampleBufferGetPresentationTimeStamp(sampleBuffer))
    }
}
