import Foundation

/// Everything kept about one day (DECISION 54: today only).
public struct DayRecord: Codable, Sendable, Equatable {
    /// `SimClock.dayKey`, e.g. "2026-11-02".
    public var day: String
    public var events: [EventSummary]
    public var segments: [DaySegment]
    public var stats: TodayStats
    /// Seconds seen in the seat today.
    public var sittingToday: Double
    public var longestSit: Double
    /// Seconds each Posture drifted today (Phase 5, the Routine planner). Optional so older JSON decodes.
    public var driftToday: [Posture: Double]?
    /// The moves reached in each of today's breaks, oldest first.
    public var breakMoves: [[MoveID]]?

    public init(day: String, events: [EventSummary] = [], segments: [DaySegment] = [], stats: TodayStats = TodayStats(),
                sittingToday: Double = 0, longestSit: Double = 0, driftToday: [Posture: Double]? = nil, breakMoves: [[MoveID]]? = nil) {
        self.day = day; self.events = events; self.segments = segments; self.stats = stats
        self.sittingToday = sittingToday; self.longestSit = longestSit
        self.driftToday = driftToday; self.breakMoves = breakMoves
    }
}

/// The only module that writes a file: Application Support/Unturtle/events.json, holding one
/// DayRecord. A record from another day (or an older format) is discarded on load.
/// Disabled means nothing is written. deleteAll() removes the file and clears memory.
public struct HistoryStore: Sendable {
    public let fileURL: URL
    public var enabled: Bool
    /// The day this store is for (`SimClock.dayKey`).
    /// Today's key; a saved record for a later day moves it there.
    public private(set) var today: String
    /// Today's record, or nil when nothing has been kept yet.
    public private(set) var record: DayRecord?

    public var events: [EventSummary] { record?.events ?? [] }

    /// Loads today's record from `fileURL` if present and from `today`. A file from another day
    /// (or an older format) is deleted, even with history off: history is today only.
    public init(fileURL: URL, enabled: Bool, today: String) {
        self.fileURL = fileURL
        self.enabled = enabled
        self.today = today
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let loaded = try? JSONDecoder().decode(DayRecord.self, from: data), loaded.day == today {
            record = loaded
        } else {
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    public static func defaultURL() -> URL {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false))
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Unturtle", isDirectory: true).appendingPathComponent("events.json")
    }

    /// Appends to today's record.
    public mutating func add(_ event: EventSummary) {
        guard enabled else { return }
        var r = record ?? DayRecord(day: today)
        r.events.append(event)
        record = r
        write(r)
    }

    /// Replaces today's record (the Session's `.persistDay`). A record for another day starts that day.
    public mutating func save(_ r: DayRecord) {
        today = r.day
        guard enabled else { return }
        record = r
        write(r)
    }

    public mutating func deleteAll() {
        try? FileManager.default.removeItem(at: fileURL)
        record = nil
    }

    private func write(_ r: DayRecord) {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(r).write(to: fileURL, options: .atomic)
        } catch {
            // History is best-effort; a failed write must never break monitoring.
        }
    }
}
