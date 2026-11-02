import Foundation

// Phase 3 (DECISION 49): a one-time hint on the Calibration Done step. STUB: track A2 implements.

public enum SetupHint: String, Sendable, Equatable, Codable {
    case screenLow, sittingClose

    public static func from(_ b: Baseline) -> SetupHint? { nil }
}
