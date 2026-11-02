import Foundation

/// Unturtle's clock. Demo mode labels read 10:40 plus sim seconds (policy.js fmt()).
/// Real mode labels read the wall clock as HH:mm, where wall = startWall + sim.
public struct SimClock: Sendable {
    public let demo: Bool
    public let startWall: Date
    public let timeZone: TimeZone

    public init(demo: Bool, startWall: Date = Date(), timeZone: TimeZone = .current) {
        self.demo = demo
        self.startWall = startWall
        self.timeZone = timeZone
    }

    /// Log and Reason label for a sim time.
    public func label(_ sim: Double) -> String { fatalError("Track A") }

    /// 5-minute floor of the wall clock (sim clock in demo mode), as a label.
    public func bucket(_ sim: Double) -> String { fatalError("Track A") }

    /// policy.js fmt(): "10:40" + sim, hour not zero-padded.
    public static func demoLabel(_ sim: Double) -> String { fatalError("Track A") }
}
