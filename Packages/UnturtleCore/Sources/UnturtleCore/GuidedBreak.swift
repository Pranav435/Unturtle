import Foundation

// Phase 3 (DECISIONS 37, 44, 46) and Phase 4 (60–63): the Break room's state machine. Watch → move →
// (after the first move) Keep going? → up next → watch → … → summary. A hold counts while
// matched and through dropouts under a second; 30 s with no match moves on. While a move isn't
// matching, a fix hint names the one thing to change. Replaces BreakTracker.

public enum BreakEvent: Sendable, Equatable {
    case watch(Int), go(Int), matched(Int), lost(Int)
    /// A rep counted.
    case rep(Int, done: Int, of: Int)
    /// Seconds left in a hold: 3, 2, 1.
    case countdown(Int, left: Int)
    /// A hold or the last rep completed.
    case held(Int)
    /// 30 s with no match.
    case movedOn(Int)
    case skipped(Int)
    /// The fix hint changed (nil: none shown).
    case hint(Int, MoveHint?)
    /// Between moves: the next one is named before its Watch.
    case upNext(Int)
    case keepGoingAsked
    case summary
}

public struct GuidedBreak: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        /// 6 s: the Ghost shows the move; nothing counts yet.
        case watch(Int)
        /// Counting holds or reps.
        case move(Int)
        /// 2 s naming the next move, after every move but the first.
        case upNext(Int)
        /// After the first move only.
        case keepGoing
        case summary
    }

    public enum Outcome: String, Sendable, Equatable, Codable {
        case matched, timedOut, skipped, notReached
    }

    public static let watchSeconds = 6.0
    public static let upNextSeconds = 2.0
    public static let noMatchTimeout = 30.0
    public static let keepGoingTimeout = 60.0
    /// A loss needs this long unmatched before `.lost` is emitted; a hold keeps counting through it.
    public static let lossDebounce = 1.0
    /// A fix hint shows once the same one has applied this long.
    public static let hintAfter = 1.5

    public let routine: Routine
    public private(set) var phase: Phase = .watch(0)
    /// Counted seconds in the current hold.
    public private(set) var held: Double = 0
    public private(set) var reps = 0
    /// Resets on any match.
    public private(set) var unmatchedFor: Double = 0
    public private(set) var fit: MoveFit?
    /// The fix hint on screen, if any.
    public private(set) var hint: MoveHint?
    /// One per move; `.notReached` until reached.
    public private(set) var outcomes: [Outcome]
    /// Seconds `stood` or `away`.
    public private(set) var onFeet: Double = 0
    public private(set) var elapsed: Double = 0
    /// Seconds into the current phase (Watch and Up next run for fixed times).
    public private(set) var phaseTime: Double = 0

    private static let eps = 1e-9

    private var announced = false
    private var isMatched = false
    private var lossFor: Double = 0
    /// A rep is up and waiting to come back down.
    private var repUp = false
    private var judge: MoveJudge?
    private var hintCandidate: MoveHint?
    private var hintFor: Double = 0

    public init(routine: Routine) {
        self.routine = routine
        self.outcomes = Array(repeating: .notReached, count: routine.moves.count)
    }

    /// The move being watched or done.
    public var current: Move? {
        switch phase {
        case .watch(let i), .move(let i): routine.moves.indices.contains(i) ? routine.moves[i] : nil
        case .upNext, .keepGoing, .summary: nil
        }
    }

    /// The move "Up next" names.
    public var upcoming: Move? {
        if case .upNext(let i) = phase, routine.moves.indices.contains(i) { return routine.moves[i] }
        return nil
    }

    public var matchedCount: Int { outcomes.filter { $0 == .matched }.count }

    /// A hold is counting: matched, or within a dropout's grace. False for reps and outside a move.
    public var counting: Bool {
        guard case .move(let i) = phase, case .hold = routine.moves[i].kind else { return false }
        return isMatched
    }

    public mutating func tick(g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool, dtSim: Double) -> [BreakEvent] {
        var events: [BreakEvent] = []
        if phase == .summary { return events }
        if !announced { announced = true; events.append(.watch(0)) }
        elapsed += dtSim
        if stood || away { onFeet += dtSim }
        phaseTime += dtSim
        switch phase {
        case .watch(let i):
            fit = judged(i, g: g, lm: lm, base: base, stood: stood, away: away, dtSim: dtSim)
            if phaseTime >= Self.watchSeconds - Self.eps {
                phase = .move(i)
                resetCounts()
                events.append(.go(i))
            }
        case .move(let i):
            let move = routine.moves[i]
            let f = judged(i, g: g, lm: lm, base: base, stood: stood, away: away, dtSim: dtSim)
            fit = f
            // Matched and lost mark a hold starting and stopping; a rep move reports its reps instead.
            let isHold = if case .hold = move.kind { true } else { false }
            if f.matched {
                unmatchedFor = 0; lossFor = 0
                if !isMatched { isMatched = true; if isHold { events.append(.matched(i)) } }
            } else {
                unmatchedFor += dtSim
                if isMatched {
                    lossFor += dtSim
                    if lossFor >= Self.lossDebounce - Self.eps {
                        isMatched = false; lossFor = 0
                        if isHold { events.append(.lost(i)) }
                    }
                }
            }
            events += updateHint(i, f.hint, dtSim)
            var done = false
            switch move.kind {
            case .hold(let seconds):
                // `isMatched` holds through a dropout shorter than the loss debounce.
                if isMatched {
                    let before = held
                    held += dtSim
                    for n in [3, 2, 1] where seconds - before > Double(n) + Self.eps && seconds - held <= Double(n) + Self.eps {
                        events.append(.countdown(i, left: n))
                    }
                }
                done = held >= seconds - Self.eps
            case .reps(let n):
                if f.matched { repUp = true }
                if repUp && !f.matched && f.released {
                    repUp = false
                    reps += 1
                    events.append(.rep(i, done: reps, of: n))
                }
                done = reps >= n
            }
            if done {
                events.append(.held(i))
                events += finish(i, .matched)
            } else if unmatchedFor >= Self.noMatchTimeout - Self.eps {
                events.append(.movedOn(i))
                events += finish(i, .timedOut)
            }
        case .upNext(let i):
            if phaseTime >= Self.upNextSeconds - Self.eps { events += watch(i) }
        case .keepGoing:
            if phaseTime >= Self.keepGoingTimeout - Self.eps { phase = .summary; events.append(.summary) }
        case .summary:
            break
        }
        return events
    }

    /// Skips the move being watched, done or named up next.
    public mutating func skipMove() -> [BreakEvent] {
        switch phase {
        case .watch(let i), .move(let i), .upNext(let i):
            return [.skipped(i)] + finish(i, .skipped)
        case .keepGoing, .summary:
            return []
        }
    }

    /// `.keepGoing` → `.watch(1)`.
    public mutating func keepGoing() -> [BreakEvent] {
        guard phase == .keepGoing, routine.moves.count > 1 else { return [] }
        return watch(1)
    }

    /// → `.summary`. Moves not yet finished stay `.notReached`.
    public mutating func enough() -> [BreakEvent] { end() }

    /// Esc or End break → `.summary`.
    public mutating func leave() -> [BreakEvent] { end() }

    private mutating func end() -> [BreakEvent] {
        guard phase != .summary else { return [] }
        phase = .summary
        return [.summary]
    }

    private mutating func watch(_ i: Int) -> [BreakEvent] {
        phase = .watch(i)
        resetCounts()
        judge = MoveJudge(routine.moves[i].id)
        return [.watch(i)]
    }

    /// Move `i`'s check this tick. Its judge is made on first use (move 0's Watch begins without `watch`).
    private mutating func judged(_ i: Int, g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool, dtSim: Double) -> MoveFit {
        if judge?.id != routine.moves[i].id { judge = MoveJudge(routine.moves[i].id) }
        return judge!.fit(g: g, lm: lm, base: base, stood: stood, away: away, dtSim: dtSim)
    }

    /// Records move `i`'s outcome and moves on: after move 0 the room asks, later moves name the next one.
    private mutating func finish(_ i: Int, _ outcome: Outcome) -> [BreakEvent] {
        outcomes[i] = outcome
        resetCounts()
        if i == 0 && routine.moves.count > 1 {
            phase = .keepGoing
            return [.keepGoingAsked]
        }
        if i + 1 < routine.moves.count {
            phase = .upNext(i + 1)
            return [.upNext(i + 1)]
        }
        phase = .summary
        return [.summary]
    }

    private mutating func updateHint(_ i: Int, _ h: MoveHint?, _ dtSim: Double) -> [BreakEvent] {
        if h == hintCandidate { hintFor += dtSim } else { hintCandidate = h; hintFor = dtSim }
        let show = h != nil && hintFor >= Self.hintAfter - Self.eps ? h : nil
        guard show != hint else { return [] }
        hint = show
        return [.hint(i, show)]
    }

    private mutating func resetCounts() {
        phaseTime = 0; held = 0; reps = 0; unmatchedFor = 0
        isMatched = false; lossFor = 0; repUp = false
        fit = nil; hint = nil; hintCandidate = nil; hintFor = 0
    }
}
