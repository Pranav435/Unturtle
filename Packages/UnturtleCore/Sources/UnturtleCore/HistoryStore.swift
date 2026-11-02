import Foundation

/// The only module that writes a file: Application Support/Unturtle/events.json.
/// Disabled means nothing is written. deleteAll() removes the file and clears memory.
public struct HistoryStore: Sendable {
    public let fileURL: URL
    public var enabled: Bool
    public private(set) var events: [EventSummary] = []

    /// Loads existing events from `fileURL` if present.
    public init(fileURL: URL, enabled: Bool) { fatalError("Track A") }

    public static func defaultURL() -> URL { fatalError("Track A") }

    public mutating func add(_ event: EventSummary) { fatalError("Track A") }

    public mutating func deleteAll() { fatalError("Track A") }
}
