import AVFoundation

/// Calibration's lines through the system voice, one at a time, so a cue never cuts off an
/// instruction (DECISIONS 55). The rules, by what arrives while something is being said:
/// - a step's instruction cuts off an issue, and waits for an instruction, cue or "Got it";
/// - an issue replaces an unfinished issue, cue or "Got it", and waits for an instruction;
/// - "Got it" replaces the issue it answers, or is said into silence; otherwise it's dropped;
/// - a cue (halfway, 3-2-1) is said only into silence.
/// At most one instruction and one issue wait, the newest kept, so a fast Calibration never
/// falls behind. VoiceOver users get announcements instead (AppModel).
/// Main-actor isolated by hand: the Sendable delegate protocol would otherwise make it nonisolated.
@MainActor
final class CalibrationVoice: NSObject, AVSpeechSynthesizerDelegate {
    enum Kind { case step, issue, gotIt, cue }

    private let synth = AVSpeechSynthesizer()
    /// The line being said now.
    private var current: (utterance: AVSpeechUtterance, kind: Kind)?
    private var nextStep: String?
    private var nextIssue: String?

    override init() {
        super.init()
        synth.delegate = self
    }

    func say(_ text: String, _ kind: Kind) {
        let now = current?.kind
        switch kind {
        case .step:
            nextIssue = nil
            if now == nil || now == .issue { start(text, .step) } else { nextStep = text }
        case .issue:
            if now == .step || nextStep != nil { nextIssue = text } else { start(text, .issue) }
        case .gotIt:
            nextIssue = nil
            if now == nil || now == .issue { start(text, .gotIt) }
        case .cue:
            if now == nil && nextStep == nil && nextIssue == nil { start(text, .cue) }
        }
    }

    /// The issue cleared before it was said: forget it.
    func dropIssue() { nextIssue = nil }

    /// Silence now (the user acted, or Calibration ended early).
    func stop() {
        nextStep = nil
        nextIssue = nil
        guard current != nil else { return }
        current = nil
        synth.stopSpeaking(at: .immediate)
    }

    private func start(_ text: String, _ kind: Kind) {
        if current != nil { synth.stopSpeaking(at: .immediate) }
        let u = AVSpeechUtterance(string: text)
        current = (u, kind)
        synth.speak(u)
    }

    /// The line `id` finished or was cut off: say what's waiting, instruction first.
    private func ended(_ id: ObjectIdentifier) {
        guard let c = current, ObjectIdentifier(c.utterance) == id else { return }
        current = nil
        if let s = nextStep {
            nextStep = nil
            start(s, .step)
        } else if let i = nextIssue {
            nextIssue = nil
            start(i, .issue)
        }
    }

    // The synthesizer may call back off the main thread; only the utterance's identity crosses.
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.ended(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.ended(id) }
    }
}
