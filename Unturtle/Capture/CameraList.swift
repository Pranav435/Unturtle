import AVFoundation
import Foundation

/// The cameras Settings → Camera offers.
enum CameraList {
    static func available() -> [AppModel.CameraOption] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
            mediaType: .video, position: .unspecified
        ).devices.map { AppModel.CameraOption(id: $0.uniqueID, name: $0.localizedName) }
    }
}

/// Calls `onChange` on the main actor when a camera connects or disconnects.
@MainActor
final class CameraWatcher {
    private var tokens: [NSObjectProtocol] = []

    init(onChange: @escaping @MainActor () -> Void) {
        for name in [AVCaptureDevice.wasConnectedNotification, AVCaptureDevice.wasDisconnectedNotification] {
            tokens.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { onChange() }
            })
        }
    }

    func stop() {
        tokens.forEach(NotificationCenter.default.removeObserver)
        tokens.removeAll()
    }
}
