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

    /// The demo's fixed day (Phase 3): the clock starts at 10:40 on it and never rolls over.
    public static let demoDay = "demo"

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }

    /// Seconds since local midnight at a sim time. Demo mode reads 10:40 plus sim.
    public func secondsOfDay(_ sim: Double) -> Double {
        if demo {
            let t = (10.0 * 3600 + 40 * 60 + sim).truncatingRemainder(dividingBy: 86400)
            return t < 0 ? t + 86400 : t
        }
        let date = startWall.addingTimeInterval(sim)
        let c = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        return Double((c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0)) + Double(c.nanosecond ?? 0) / 1e9
    }

    /// The local date at a sim time as "2026-11-02". One fixed day in demo mode.
    public func dayKey(_ sim: Double) -> String {
        if demo { return Self.demoDay }
        let c = calendar.dateComponents([.year, .month, .day], from: startWall.addingTimeInterval(sim))
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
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
