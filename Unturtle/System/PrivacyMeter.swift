import Foundation
import Security

/// What the privacy line shows. Frames saved is the constant 0: nothing in the app writes a frame.
enum PrivacyMeter {
    static let framesSaved = 0

    /// Read from this process's own code signature at runtime.
    static let networkEntitled: Bool = {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let value = SecTaskCopyValueForEntitlement(task, "com.apple.security.network.client" as CFString, nil)
        return (value as? Bool) == true
    }()

    static var networkLabel: String { networkEntitled ? "network: entitled" : "network: none (sandbox)" }
    static let landmarksKept = "landmarks kept: last frame only"
}
