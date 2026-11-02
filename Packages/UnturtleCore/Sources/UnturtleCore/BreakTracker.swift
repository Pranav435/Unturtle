// main.js:155-185. The camera supports the user's answer; it never confirms on its own.

public struct BreakTracker: Sendable, Equatable {
    public enum Signal: String, Sendable, Equatable, CaseIterable {
        case stood = "Stood up"
        case away = "Away from the desk"
        case back = "Back in your seat"
    }

    /// Sim seconds left of the 120 s countdown (floors at 0).
    public private(set) var left: Double
    public private(set) var stood = false
    public private(set) var away = false
    /// Only after `away`.
    public private(set) var back = false

    public init(seconds: Double = 120) {
        self.left = seconds
    }

    /// "Break", or "Welcome back. Take one?" once back.
    public var title: String { fatalError("Track A") }

    /// "m:ss".
    public var countdown: String { fatalError("Track A") }

    /// Advances the countdown and returns the signals that became true on this tick, in order.
    public mutating func tick(detector: DriftDetector, dtSim: Double) -> [Signal] { fatalError("Track A") }
}
