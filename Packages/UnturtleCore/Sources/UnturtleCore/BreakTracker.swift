import Foundation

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
    public var title: String { back ? "Welcome back. Take one?" : "Break" }

    /// "m:ss".
    public var countdown: String {
        let m = Int((left / 60).rounded(.down)), s = Int(left.truncatingRemainder(dividingBy: 60).rounded(.down))
        return "\(m):" + (s < 10 ? "0\(s)" : "\(s)")
    }

    /// Advances the countdown and returns the signals that became true on this tick, in order.
    public mutating func tick(detector: PostureDetector, dtSim: Double) -> [Signal] {
        left = max(0, left - dtSim)
        var out: [Signal] = []
        if !stood && detector.stood { stood = true; out.append(.stood) }
        if !away && detector.state == .away { away = true; out.append(.away) }
        if away && !back && (detector.state == .ok || detector.state == .drift) { back = true; out.append(.back) }
        return out
    }
}
