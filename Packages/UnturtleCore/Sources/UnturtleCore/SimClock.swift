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
    public func label(_ sim: Double) -> String {
        demo ? Self.demoLabel(sim) : wallLabel(sim, floorTo: 1)
    }

    /// 5-minute floor of the wall clock (sim clock in demo mode), as a label.
    public func bucket(_ sim: Double) -> String {
        demo ? Self.demoLabel((sim / 300).rounded(.down) * 300) : wallLabel(sim, floorTo: 5)
    }

    /// policy.js fmt(): "10:40" + sim, hour not zero-padded.
    public static func demoLabel(_ sim: Double) -> String {
        let start = 10.0 * 3600 + 40 * 60
        let t = max(0, (start + sim).rounded(.down))
        let h = Int((t / 3600).rounded(.down)) % 24
        let m = Int((t.truncatingRemainder(dividingBy: 3600) / 60).rounded(.down))
        return "\(h):" + (m < 10 ? "0\(m)" : "\(m)")
    }

    private func wallLabel(_ sim: Double, floorTo step: Int) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.hour, .minute], from: startWall.addingTimeInterval(sim))
        let h = c.hour ?? 0
        let m = ((c.minute ?? 0) / step) * step
        return (h < 10 ? "0\(h)" : "\(h)") + ":" + (m < 10 ? "0\(m)" : "\(m)")
    }
}
