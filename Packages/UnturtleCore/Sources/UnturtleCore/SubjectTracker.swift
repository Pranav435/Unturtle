import Foundation

// ADR 0005: Unturtle follows its own subject. Vision has no person ID, so the user is
// the person tracked last frame, and after a loss, whoever turns up near the Seat spot.
// No face recognition: the only identity hint is the face-to-shoulder ratio.

/// The tracked user in one frame.
public struct Subject: Sendable, Equatable {
    public var landmarks: Landmarks
    public var face: FaceBox?
    /// True on the first frame of a new track (smoothing restarts).
    public var isNew: Bool
}

public struct SubjectTracker: Sendable {
    /// Where the user sat during Calibration, in frame-height units.
    public struct Seat: Sendable, Equatable {
        public var x: Double
        public var y: Double
        public var size: Double
        /// Face height ÷ shoulder width, if the face was seen.
        public var ratio: Double?

        public init(x: Double, y: Double, size: Double, ratio: Double?) {
            self.x = x; self.y = y; self.size = size; self.ratio = ratio
        }

        public init(_ b: Baseline) {
            self.init(x: b.refs.shX, y: b.refs.shY, size: b.refs.sw, ratio: b.faceRatio)
        }
    }

    /// Real seconds without the user before the track is dropped.
    public static let lostAfter = 2.0
    /// Real seconds away before a returning person's proportions are checked.
    public static let checkAfterAway = 10.0
    public static let checkSeconds = 3.0
    /// Sim seconds someone else must stay to count as near, and be gone to stop counting.
    public static let nearAfter = 15.0
    public static let goneAfter = 5.0

    public var seat: Seat?
    private var track: Candidate?
    private var lastSeen = -Double.infinity
    /// Shoulder centre relative to the face centre, in face heights, learned while both are seen.
    private var faceOffset = 1.6
    private var faceToSize = 1.75

    private var checking: (started: Double, ratios: [Double])?
    public private(set) var someoneElse = false

    private var othersSeen = false
    private var nearFor = 0.0
    private var goneFor = 0.0
    public private(set) var someoneNear = false

    public init(seat: Seat? = nil) {
        self.seat = seat
    }

    private struct Candidate: Sendable {
        var x: Double
        var y: Double
        var size: Double
        var landmarks: Landmarks?
        var face: FaceBox?
    }

    /// The user in `frame`, or nil when they aren't there.
    public mutating func pick(_ frame: PoseFrame) -> Subject? {
        let cands = candidates(frame)
        var chosen: Candidate?
        var isNew = false
        if let t = track, frame.t - lastSeen <= Self.lostAfter {
            chosen = cands
                .filter { hypot($0.x - t.x, $0.y - t.y) / t.size < 0.75 && (0.67...1.5).contains($0.size / t.size) }
                .min { hypot($0.x - t.x, $0.y - t.y) < hypot($1.x - t.x, $1.y - t.y) }
        } else if let s = seat {
            chosen = cands
                .filter { hypot($0.x - s.x, $0.y - s.y) / s.size < 1.0 && (0.6...1.7).contains($0.size / s.size) }
                .min { hypot($0.x - s.x, $0.y - s.y) < hypot($1.x - s.x, $1.y - s.y) }
            isNew = chosen != nil
        } else {
            chosen = cands.max { $0.size < $1.size }
            isNew = chosen != nil
        }

        // Someone near: anyone else at least half the user's size, not a duplicate of the user.
        let ref = chosen ?? track
        let size = ref?.size ?? seat?.size ?? 0
        othersSeen = size > 0 && cands.contains { c in
            guard c.size >= 0.5 * size else { return false }
            guard let r = ref else { return true }
            return hypot(c.x - r.x, c.y - r.y) / r.size >= 0.75
        }

        guard let c = chosen else { return nil }
        // A face with no body: no joints, so only Leaning in can be read.
        let lm = c.landmarks ?? Landmarks([:])
        if isNew, frame.t - lastSeen >= Self.checkAfterAway, seat?.ratio != nil {
            checking = (frame.t, [])
        }
        if let f = c.face, c.landmarks != nil, let sw = shoulderWidth(lm, aspect: frame.aspect) {
            faceOffset = (c.y - f.midY) / f.h
            faceToSize = sw / f.h
            check(ratio: f.h / sw, at: frame.t)
        }
        track = c
        lastSeen = frame.t
        return Subject(landmarks: lm, face: c.face, isNew: isNew)
    }

    /// Advances Someone near by sim seconds.
    public mutating func advance(dtSim: Double) {
        if othersSeen {
            nearFor += dtSim
            goneFor = 0
        } else {
            goneFor += dtSim
            if goneFor > 2 { nearFor = 0 }
        }
        if !someoneNear && nearFor >= Self.nearAfter { someoneNear = true }
        if someoneNear && goneFor >= Self.goneAfter { someoneNear = false }
    }

    /// Forget the track (after Calibration, so the Seat spot decides).
    public mutating func restart() {
        track = nil
        lastSeen = -.infinity
    }

    private mutating func check(ratio: Double, at t: Double) {
        guard var c = checking, let base = seat?.ratio else { return }
        c.ratios.append(ratio)
        checking = c
        guard t - c.started >= Self.checkSeconds else { return }
        let off = abs(median(c.ratios) / base - 1)
        if someoneElse {
            // Keep checking in 3 s windows until the proportions match again.
            if off <= 0.15 { someoneElse = false; checking = nil } else { checking = (t, []) }
        } else if off > 0.25 {
            someoneElse = true
            checking = (t, [])
        } else {
            checking = nil
        }
    }

    private func shoulderWidth(_ lm: Landmarks, aspect: Double) -> Double? {
        let l = lm[.leftShoulder], r = lm[.rightShoulder]
        guard l.confidence >= 0.3, r.confidence >= 0.3 else { return nil }
        return hypot((r.x - l.x) * aspect, r.y - l.y)
    }

    private func candidates(_ frame: PoseFrame) -> [Candidate] {
        var faces = frame.faces
        var out: [Candidate] = []
        for lm in frame.people {
            var face: FaceBox?
            let nose = lm[.nose]
            if nose.confidence >= 0.3 {
                let hits = faces.indices.filter { i in
                    let f = faces[i]
                    return abs(nose.x - f.midX) <= f.w * 0.625 && abs(nose.y - f.midY) <= f.h * 0.625
                }
                if let i = hits.min(by: { abs(faces[$0].midX - nose.x) < abs(faces[$1].midX - nose.x) }) {
                    face = faces.remove(at: i)
                }
            }
            if let sw = shoulderWidth(lm, aspect: frame.aspect) {
                let l = lm[.leftShoulder], r = lm[.rightShoulder]
                out.append(Candidate(x: (l.x + r.x) / 2 * frame.aspect, y: (l.y + r.y) / 2, size: sw, landmarks: lm, face: face))
            } else if let f = face {
                out.append(fromFace(f, aspect: frame.aspect, landmarks: lm))
            }
        }
        // A face with no body (leaning in close, shoulders out of frame).
        for f in faces { out.append(fromFace(f, aspect: frame.aspect, landmarks: nil)) }
        return out
    }

    private func fromFace(_ f: FaceBox, aspect: Double, landmarks: Landmarks?) -> Candidate {
        Candidate(x: f.midX * aspect, y: f.midY + faceOffset * f.h, size: faceToSize * f.h, landmarks: landmarks, face: f)
    }
}
