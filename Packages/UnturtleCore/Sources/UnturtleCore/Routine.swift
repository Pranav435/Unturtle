import Foundation

// Phase 3 (DECISIONS 39, 52): why a Break invite came, and the moves that answer it.
// Phase 5 (DECISIONS 68, 69, 73–77, 80): the Routine planner scores each stretch from why the
// invite came, today's slouch mix, the current sit and what earlier breaks today used, then fills
// the user's break length. Seated moves first and the standing move last (a laptop camera loses
// your head once you stand), except after a long sit, Endurance or a manual break, where the tiny
// ask is to stand. Rules, not a model: the same context always gives the same Routine, and the
// Policy log says why (ADR 0002).

public enum InviteReason: Sendable, Equatable {
    case posture(Posture)
    case endurance
    case longSit(minutes: Int)
    case manual
}

public struct Routine: Sendable, Equatable {
    public let reason: InviteReason
    public let moves: [Move]

    public init(reason: InviteReason, moves: [Move]) {
        self.reason = reason; self.moves = moves
    }
}

/// One stretch as the planner and Settings see it: a left/right pair is one group.
public enum MoveGroup: String, Sendable, CaseIterable, Codable {
    case neckTilts, headTurns, shoulderShrugs, shoulderRolls, handsBehindHead
    case crossBodyReach, reachOverhead, sideBends, standUp, standAndReach

    /// Left before right.
    public var moves: [MoveID] {
        switch self {
        case .neckTilts: [.neckTiltLeft, .neckTiltRight]
        case .headTurns: [.headTurnLeft, .headTurnRight]
        case .shoulderShrugs: [.shoulderShrugs]
        case .shoulderRolls: [.shoulderRolls]
        case .handsBehindHead: [.handsBehindHead]
        case .crossBodyReach: [.crossBodyLeft, .crossBodyRight]
        case .reachOverhead: [.reachOverhead]
        case .sideBends: [.sideBendLeft, .sideBendRight]
        case .standUp: [.standUp]
        case .standAndReach: [.standAndReach]
        }
    }

    public var standing: Bool { self == .standUp || self == .standAndReach }

    public static func of(_ id: MoveID) -> MoveGroup {
        allCases.first { $0.moves.contains(id) }!
    }
}

/// Settings → Breaks.
public struct BreakPrefs: Sendable, Equatable, Codable {
    public enum Length: String, Sendable, CaseIterable, Codable {
        case quick, standard, long
        public var moves: Int {
            switch self {
            case .quick: 3
            case .standard: 5
            case .long: 7
            }
        }
    }

    public enum HoldLength: String, Sendable, CaseIterable, Codable {
        case shorter, standard, longer
        public var scale: Double {
            switch self {
            case .shorter: 0.7
            case .standard: 1
            case .longer: 1.5
            }
        }
    }

    /// The fewest groups that must stay available.
    public static let minGroups = 3

    public var length: Length
    public var hold: HoldLength
    public var seatedOnly: Bool
    /// Groups the user turned off.
    public var off: Set<MoveGroup>

    public init(length: Length = .standard, hold: HoldLength = .standard, seatedOnly: Bool = false, off: Set<MoveGroup> = []) {
        self.length = length; self.hold = hold; self.seatedOnly = seatedOnly; self.off = off
    }

    /// The groups the planner may pick.
    public var available: [MoveGroup] {
        MoveGroup.allCases.filter { !off.contains($0) && !(seatedOnly && $0.standing) }
    }

    /// `g` is in use and turning it off would leave fewer than `minGroups`.
    public func isLocked(_ g: MoveGroup) -> Bool {
        let a = available
        return a.contains(g) && a.count <= Self.minGroups
    }

    /// Seated only would still leave `minGroups`.
    public var canGoSeatedOnly: Bool {
        MoveGroup.allCases.filter { !$0.standing && !off.contains($0) }.count >= Self.minGroups
    }
}

/// Everything the planner looks at.
public struct RoutineContext: Sendable, Equatable {
    public var reason: InviteReason
    public var prefs: BreakPrefs
    /// Sim seconds each Posture drifted today.
    public var driftToday: [Posture: Double]
    /// The current sit and the Sitting clock's limit, in seconds.
    public var sit: Double
    public var sitLimit: Double
    /// Off the seat for 2 minutes in a row within the last 10.
    public var recentlyUp: Bool
    /// The moves of today's earlier breaks, oldest first.
    public var earlier: [[MoveID]]

    public init(reason: InviteReason, prefs: BreakPrefs = BreakPrefs(), driftToday: [Posture: Double] = [:], sit: Double = 0,
                sitLimit: Double = 50 * 60, recentlyUp: Bool = false, earlier: [[MoveID]] = []) {
        self.reason = reason; self.prefs = prefs; self.driftToday = driftToday; self.sit = sit
        self.sitLimit = sitLimit; self.recentlyUp = recentlyUp; self.earlier = earlier
    }
}

public struct RoutinePlan: Sendable, Equatable {
    public let routine: Routine
    /// One Policy log line: what was picked, and from what.
    public let why: String
}

public enum RoutinePlanner {
    /// How much each seated group answers each Posture (0–1). The first entries are the Phase 3 routines.
    static let affinity: [Posture: [MoveGroup: Double]] = [
        .headDrop: [.neckTilts: 1, .headTurns: 0.9, .handsBehindHead: 0.6, .shoulderRolls: 0.5, .shoulderShrugs: 0.4, .reachOverhead: 0.3],
        .leanIn: [.handsBehindHead: 1, .crossBodyReach: 0.9, .shoulderRolls: 0.8, .reachOverhead: 0.5, .shoulderShrugs: 0.4, .neckTilts: 0.2],
        .sink: [.reachOverhead: 1, .shoulderShrugs: 0.9, .sideBends: 0.8, .handsBehindHead: 0.5, .shoulderRolls: 0.4],
        .sideLean: [.sideBends: 1, .neckTilts: 0.9, .crossBodyReach: 0.5, .reachOverhead: 0.4, .headTurns: 0.3],
    ]
    /// For a long sit, Endurance or a manual break; also the tie-break order.
    static let general: [MoveGroup: Double] = [
        .reachOverhead: 1, .sideBends: 0.9, .shoulderRolls: 0.8, .shoulderShrugs: 0.5,
        .handsBehindHead: 0.4, .crossBodyReach: 0.3, .neckTilts: 0.2, .headTurns: 0.2,
    ]
    static let reasonWeight = 3.0
    static let mixWeight = 2.0
    /// Today's drift counts once there's this much of it.
    static let mixFloor = 60.0
    /// In the last break, or the one before.
    static let lastPenalty = 1.0
    static let beforePenalty = 0.5
    /// The reason's own standing move wins a tie.
    static let standingPreference = 0.5
    /// A sit this many times the limit brings a second standing move and a second extra move.
    static let veryLong = 1.5
    static let fewest = 2

    public static func plan(_ c: RoutineContext) -> RoutinePlan {
        let available = c.prefs.available
        let sit = max(c.sit, { if case .longSit(let m) = c.reason { Double(m) * 60 } else { 0 } }())
        let long = sit >= c.sitLimit
        let veryLong = sit >= Self.veryLong * c.sitLimit

        // Length: the setting, +1 at the sit limit, +2 at 1.5×, −1 just after being up.
        var target = c.prefs.length.moves + (long ? 1 : 0) + (veryLong ? 1 : 0) - (c.recentlyUp ? 1 : 0)
        target = min(max(Self.fewest, target), available.reduce(0) { $0 + $1.moves.count })

        let last = Set(c.earlier.last ?? []), before = Set(c.earlier.dropLast().last ?? [])
        func penalty(_ g: MoveGroup) -> Double {
            if g.moves.contains(where: last.contains) { return Self.lastPenalty }
            if g.moves.contains(where: before.contains) { return Self.beforePenalty }
            return 0
        }

        // Standing: none just after being up, two after a very long sit, otherwise one.
        let wantStanding = c.recentlyUp ? 0 : (veryLong && target >= 4 ? 2 : 1)
        let preferred: MoveGroup = c.reason == .posture(.sink) || !isPosture(c.reason) ? .standUp : .standAndReach
        let standing = available.filter(\.standing)
            .map { ($0, ($0 == preferred ? Self.standingPreference : 0) - penalty($0)) }
            .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 == preferred }
            .prefix(wantStanding).map(\.0)

        // Seated: the reason, today's mix, minus recent use; best first, pairs kept whole.
        let total = c.driftToday.values.reduce(0, +)
        let mix = total >= Self.mixFloor ? c.driftToday.mapValues { $0 / total } : [:]
        func score(_ g: MoveGroup) -> Double {
            let reason: Double = if case .posture(let p) = c.reason { affinity[p]?[g] ?? 0 } else { general[g] ?? 0 }
            let today = mix.reduce(0.0) { $0 + $1.value * (affinity[$1.key]?[g] ?? 0) }
            return Self.reasonWeight * reason + Self.mixWeight * today - penalty(g)
        }
        let order = MoveGroup.allCases.sorted { (general[$0] ?? 0) > (general[$1] ?? 0) }
        let ranked = available.filter { !$0.standing }
            .map { ($0, score($0)) }
            .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : order.firstIndex(of: $0.0)! < order.firstIndex(of: $1.0)! }
        var slots = target - standing.count
        var seated: [MoveGroup] = []
        for (g, _) in ranked where g.moves.count <= slots {
            seated.append(g)
            slots -= g.moves.count
        }

        let standFirst = !isPosture(c.reason) || long
        let groups: [MoveGroup] = standFirst && !standing.isEmpty
            ? [standing[0]] + seated + standing.dropFirst()
            : seated + standing
        var moves = groups.flatMap(\.moves).map(Move.library)
        // Hold length scales every hold but the tiny first ask.
        for i in moves.indices.dropFirst() { moves[i] = moves[i].scaled(c.prefs.hold.scale) }

        let routine = Routine(reason: c.reason, moves: moves)
        return RoutinePlan(routine: routine, why: why(c, moves: moves, mix: mix, sit: sit, long: long, veryLong: veryLong))
    }

    private static func isPosture(_ r: InviteReason) -> Bool {
        if case .posture = r { return true }
        return false
    }

    private static func why(_ c: RoutineContext, moves: [Move], mix: [Posture: Double], sit: Double, long: Bool, veryLong: Bool) -> String {
        var from: [String]
        switch c.reason {
        case .posture(let p): from = ["your \(p.name.lowercased())"]
        case .endurance: from = ["your usual hold time"]
        case .longSit: from = ["a long sit"]
        case .manual: from = ["a break you asked for"]
        }
        let own: Posture? = if case .posture(let p) = c.reason { p } else { nil }
        if let (p, share) = mix.filter({ $0.key != own }).max(by: { $0.value < $1.value }), share >= 0.25 {
            from.append("today's \(p.name.lowercased()) (\(Int((c.driftToday[p] ?? 0) / 60)) min)")
        }
        let minutes = Int(sit / 60)
        if veryLong { from.append("a \(minutes)-min sit (+2 moves)") }
        else if long { from.append("a \(minutes)-min sit (+1 move)") }
        if c.recentlyUp { from.append("being up recently (one fewer, seated)") }
        if !c.earlier.isEmpty { from.append("varied from the earlier break") }
        let names = moves.map { $0.name.lowercased() }.joined(separator: "; ")
        return "Routine for \(from.joined(separator: ", ")), \(c.prefs.length.rawValue) length: \(names)."
    }
}

public enum Routines {
    /// The Routine with nothing else known (Phase 3's table).
    public static func make(for reason: InviteReason) -> Routine {
        RoutinePlanner.plan(RoutineContext(reason: reason)).routine
    }
}
