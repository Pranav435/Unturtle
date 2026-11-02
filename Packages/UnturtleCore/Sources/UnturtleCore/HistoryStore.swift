import Foundation

/// The only module that writes a file: Application Support/Unturtle/events.json.
/// Disabled means nothing is written. deleteAll() removes the file and clears memory.
public struct HistoryStore: Sendable {
    public let fileURL: URL
    public var enabled: Bool
    public private(set) var events: [EventSummary] = []

    /// Loads existing events from `fileURL` if present.
    public init(fileURL: URL, enabled: Bool) {
        self.fileURL = fileURL
        self.enabled = enabled
        if let data = try? Data(contentsOf: fileURL),
           let loaded = try? JSONDecoder().decode([EventSummary].self, from: data) {
            events = loaded
        }
    }

    public static func defaultURL() -> URL {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false))
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Unturtle", isDirectory: true).appendingPathComponent("events.json")
    }

    public mutating func add(_ event: EventSummary) {
        guard enabled else { return }
        events.append(event)
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(events)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // History is best-effort; a failed write must never break monitoring.
        }
    }

    public mutating func deleteAll() {
        try? FileManager.default.removeItem(at: fileURL)
        events = []
    }
}
