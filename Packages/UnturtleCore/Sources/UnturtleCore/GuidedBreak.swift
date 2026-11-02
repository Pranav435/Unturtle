import Foundation

// Phase 3 (DECISIONS 37, 44, 46): the Break room's state machine. Watch → move → (after the
// first move) Keep going? → … → summary. Holds count only while matched; 20 s with no match
// moves on. Replaces BreakTracker. STUB: track A1 implements the rules in docs/phase3-design.md.

public enum BreakEvent: Sendable, Equatable {
    case watch(Int), go(Int), matched(Int), lost(Int)
    /// A rep counted.
    case rep(Int, done: Int, of: Int)
    /// A hold or the last rep completed.
    case held(Int)
    /// 20 s with no match.
    case movedOn(Int)
    case skipped(Int)
    case keepGoingAsked
    case summary
}

public struct GuidedBreak: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        /// 3 s: the Ghost shows the move; nothing counts yet.
        case watch(Int)
        /// Counting holds or reps.
        case move(Int)
        /// After the first move only.
        case keepGoing
        case summary
    }

    public enum Outcome: String, Sendable, Equatable, Codable {
        case matched, timedOut, skipped, notReached
    }

    public static let watchSeconds = 3.0
    public static let noMatchTimeout = 20.0
    public static let keepGoingTimeout = 60.0

    public let routine: Routine
    public private(set) var phase: Phase = .watch(0)
    /// Matched seconds in the current hold.
    public private(set) var held: Double = 0
    public private(set) var reps = 0
    /// Resets on any match.
    public private(set) var unmatchedFor: Double = 0
    public private(set) var fit: MoveFit?
    /// One per move; `.notReached` until reached.
    public private(set) var outcomes: [Outcome]
    /// Seconds `stood` or `away`.
    public private(set) var onFeet: Double = 0
    public private(set) var elapsed: Double = 0

    public init(routine: Routine) {
        self.routine = routine
        self.outcomes = Array(repeating: .notReached, count: routine.moves.count)
    }

    /// The move being watched or done.
    public var current: Move? {
        switch phase {
        case .watch(let i), .move(let i): routine.moves.indices.contains(i) ? routine.moves[i] : nil
        case .keepGoing, .summary: nil
        }
    }

    public var matchedCount: Int { outcomes.filter { $0 == .matched }.count }

    public mutating func tick(g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool, dtSim: Double) -> [BreakEvent] { [] }
    public mutating func skipMove() -> [BreakEvent] { [] }
    /// `.keepGoing` → `.watch(1)`.
    public mutating func keepGoing() -> [BreakEvent] { [] }
    /// → `.summary`.
    public mutating func enough() -> [BreakEvent] { phase = .summary; return [.summary] }
    /// Esc or End break → `.summary`.
    public mutating func leave() -> [BreakEvent] { phase = .summary; return [.summary] }
}
