import AVFoundation
import Foundation

/// Generated Break room music: 120 BPM, D major, I-vi-IV-V, one chord per bar. Everything is
/// synthesised in real time by one `AVAudioSourceNode`; there are no audio files.
///
/// Layers, by intensity: pad always; kick and sub-bass fade in from 0.35 to 0.7; shaker and
/// pluck arpeggio fade in from 0.7 to 1. Intensity moves over one beat (0.5 s). Cue tones (a
/// tick per rep, a rising E5 to A5 chime for a finished hold) play on top. Master is about
/// -18 dBFS, kept under the Chime. Nothing is written anywhere.
final class BreakMusic {
    private let synth = Synth()
    private var engine: AVAudioEngine?
    private var source: AVAudioSourceNode?
    private var stopTask: DispatchWorkItem?

    /// 0...1. Ramped over one beat inside the synth.
    var intensity: Double = 0.7 { didSet { synth.setIntensity(intensity) } }

    /// True while the music and cue tones must be silent (setting off or mute toggle on).
    var silenced = false { didSet { synth.setSilenced(silenced) } }

    /// Starts the engine and the music from the top of the progression.
    func start() {
        stopTask?.cancel()
        synth.reset()
        synth.setIntensity(intensity)
        synth.setSilenced(silenced)
        synth.setFade(out: false)
        if engine == nil {
            let e = AVAudioEngine()
            let format = AVAudioFormat(standardFormatWithSampleRate: Synth.sampleRate, channels: 2)!
            let node = AVAudioSourceNode(format: format, renderBlock: synth.makeRenderBlock())
            e.attach(node)
            e.connect(node, to: e.mainMixerNode, format: format)
            engine = e
            source = node
        }
        guard let engine, !engine.isRunning else { return }
        do { try engine.start() } catch { self.engine = nil; source = nil }
    }

    /// Fades the music out over 1.5 s (the summary), then stops the engine.
    func fadeOut() {
        synth.setFade(out: true)
        stopTask?.cancel()
        let task = DispatchWorkItem { [weak self] in self?.stop() }
        stopTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7, execute: task)
    }

    /// Stops at once.
    func stop() {
        stopTask?.cancel()
        engine?.stop()
        if let engine, let source {
            engine.detach(source)
        }
        engine = nil
        source = nil
    }

    func tick() { synth.triggerTick() }
    func chime() { synth.triggerChime() }
}

/// The real-time voice. State touched by the audio thread is private to it; the few values the
/// main thread sets (target intensity, fade, mute, cue counters) are single aligned words in
/// shared memory, which is race-benign on the Macs this targets.
nonisolated final class Synth: @unchecked Sendable {
    static let sampleRate = 48_000.0

    // Shared with the main thread.
    private let shared = UnsafeMutablePointer<Float>.allocate(capacity: 4)   // intensity, fadeOut, silenced
    private let counters = UnsafeMutablePointer<Int32>.allocate(capacity: 4) // tick, chime, reset

    // Audio thread only.
    private var n = 0
    private var intensity: Double = 0.7
    private var gain: Double = 0
    private var lastBar = -1
    private var seenTick: Int32 = 0
    private var seenChime: Int32 = 0
    private var seenReset: Int32 = 0
    private var tickAt = -1_000_000
    private var chimeAt = -1_000_000
    private var seed: UInt32 = 12345
    private var lastNoise = 0.0
    private var lp1 = 0.0
    private var lp2 = 0.0
    private var padPhase = [Double](repeating: 0, count: 18)
    private var padFreq = [Double](repeating: 0, count: 18)

    private let beat = 24_000          // samples at 120 BPM
    private let master = 0.125         // about -18 dBFS

    // MIDI notes. Chords: D, Bm, G/B, A.
    private let roots = [38, 35, 43, 45]
    private let chords = [[62, 66, 69], [59, 62, 66], [59, 62, 67], [61, 64, 69]]
    private let detune = [0.9959, 1.0, 1.0041]

    init() {
        shared.initialize(repeating: 0, count: 4)
        counters.initialize(repeating: 0, count: 4)
        shared[0] = 0.7
    }

    deinit {
        shared.deallocate()
        counters.deallocate()
    }

    func setIntensity(_ v: Double) { shared[0] = Float(min(1, max(0, v))) }
    func setFade(out: Bool) { shared[1] = out ? 1 : 0 }
    func setSilenced(_ s: Bool) { shared[2] = s ? 1 : 0 }
    func triggerTick() { counters[0] &+= 1 }
    func triggerChime() { counters[1] &+= 1 }
    func reset() { counters[2] &+= 1 }

    func makeRenderBlock() -> AVAudioSourceNodeRenderBlock {
        { [self] _, _, frames, abl in
            render(Int(frames), UnsafeMutableAudioBufferListPointer(abl))
            return noErr
        }
    }

    // MARK: Rendering

    private func midi(_ m: Int) -> Double { 440 * pow(2, Double(m - 69) / 12) }
    private func smooth(_ x: Double) -> Double { let c = min(1, max(0, x)); return c * c * (3 - 2 * c) }

    private func noise() -> Double {
        seed = seed &* 1_664_525 &+ 1_013_904_223
        return Double(Int32(bitPattern: seed)) / 2_147_483_648.0
    }

    private func render(_ frames: Int, _ buffers: UnsafeMutableAudioBufferListPointer) {
        let sr = Self.sampleRate
        if counters[2] != seenReset {
            seenReset = counters[2]
            n = 0; lastBar = -1; gain = 0
            for k in 0..<padFreq.count { padFreq[k] = 0 }   // in place: no allocation on the audio thread
            tickAt = -1_000_000; chimeAt = -1_000_000
            lp1 = 0; lp2 = 0
        }
        if counters[0] != seenTick { seenTick = counters[0]; tickAt = n }
        if counters[1] != seenChime { seenChime = counters[1]; chimeAt = n }

        let targetIntensity = Double(shared[0])
        let fading = shared[1] > 0.5
        let silenced = shared[2] > 0.5
        let gainTarget = (fading || silenced) ? 0.0 : 1.0
        // Fade-out 1.5 s, mute 0.1 s, fade-in 0.5 s.
        let gainStep = gainTarget < gain ? (fading ? 1 / (1.5 * sr) : 1 / (0.1 * sr)) : 1 / (0.5 * sr)
        let intensityStep = 1 / (0.5 * sr)   // full range in one beat
        let lpCoeff = 1 - exp(-2 * .pi * 1100 / sr)

        for i in 0..<frames {
            if intensity < targetIntensity { intensity = min(targetIntensity, intensity + intensityStep) }
            else if intensity > targetIntensity { intensity = max(targetIntensity, intensity - intensityStep) }
            if gain < gainTarget { gain = min(gainTarget, gain + gainStep) }
            else if gain > gainTarget { gain = max(gainTarget, gain - gainStep) }

            let bar = n / (4 * beat)
            let chordIdx = bar % 4
            if bar != lastBar {
                lastBar = bar
                let layer = bar & 1
                for v in 0..<3 {
                    for d in 0..<3 { padFreq[layer * 9 + v * 3 + d] = midi(chords[chordIdx][v]) * detune[d] }
                }
            }

            let rhythm = smooth((intensity - 0.35) / 0.35)   // kick and bass
            let sparkle = smooth((intensity - 0.7) / 0.3)    // shaker and pluck

            // Pad: two layers cross-fade at each bar line.
            let posInBar = Double(n % (4 * beat)) / sr
            let fadeIn = smooth(posInBar / 0.5)
            var pad = 0.0
            for layer in 0..<2 {
                let current = (bar & 1) == layer
                let amp = current ? fadeIn : 1 - fadeIn
                if amp <= 0.0001 { continue }
                var sum = 0.0
                for k in 0..<9 {
                    let idx = layer * 9 + k
                    let f = padFreq[idx]
                    if f == 0 { continue }
                    var p = padPhase[idx] + f / sr
                    if p >= 1 { p -= 1 }
                    padPhase[idx] = p
                    sum += 2 * p - 1
                }
                pad += sum * amp * 0.05
            }
            lp1 += lpCoeff * (pad - lp1)
            lp2 += lpCoeff * (lp1 - lp2)
            var mix = lp2

            // Kick on beats 1 and 3.
            let beatIdx = n / beat
            if rhythm > 0, beatIdx % 2 == 0 {
                let t = Double(n % beat) / sr
                let tau = 0.04
                let phase = 2 * .pi * (45 * t + 65 * tau * (1 - exp(-t / tau)))
                mix += rhythm * 0.55 * sin(phase) * exp(-t / 0.09) * min(1, t / 0.002)
            }

            // Sub-bass: the chord root, one note per half bar.
            if rhythm > 0 {
                let t = Double(n % (2 * beat)) / sr
                let f = midi(roots[chordIdx])
                let env = exp(-t / 0.5) * min(1, t / 0.01) * min(1, (1 - t) / 0.03)
                mix += rhythm * 0.3 * env * (sin(2 * .pi * f * t) + 0.25 * sin(4 * .pi * f * t))
            }

            if sparkle > 0 {
                // Shaker on eighths: differenced noise, offbeats a little louder.
                let eighth = beat / 2
                let t = Double(n % eighth) / sr
                let white = noise()
                let hp = white - lastNoise
                lastNoise = white
                let accent = (n / eighth) % 2 == 1 ? 1.0 : 0.6
                mix += sparkle * 0.1 * accent * hp * exp(-t / 0.03)

                // Pluck arpeggio on sixteenths, three overlapping notes so none is cut off.
                let sixteenth = beat / 4
                let step = n / sixteenth
                for back in 0..<3 {
                    let s = step - back
                    if s < 0 { continue }
                    let t = Double(n - s * sixteenth) / sr
                    let ch = chords[(s / 16) % 4]
                    let m = s & 3
                    let note = ch[m == 3 ? 1 : m] + 12   // arpeggio order 0, 1, 2, 1
                    let f = midi(note)
                    let env = exp(-t / 0.07) * min(1, t / 0.002)
                    mix += sparkle * 0.16 * env * sin(2 * .pi * f * t)
                }
            }

            mix *= gain

            // Cue tones.
            var cue = 0.0
            let tt = Double(n - tickAt) / sr
            if tt >= 0, tt < 0.03 {
                cue += 0.5 * sin(2 * .pi * 1200 * tt) * exp(-tt / 0.008) * min(1, tt / 0.001)
            }
            let ct = Double(n - chimeAt) / sr
            if ct >= 0, ct < 1.2 {
                cue += chimeNote(659.25, ct)
                if ct >= 0.16 { cue += chimeNote(880, ct - 0.16) }
            }
            let silenceCue = silenced ? 0.0 : 1.0
            cue *= (fading ? 0 : 1) * silenceCue

            let out = Float(tanh(mix + cue * 0.8) * master)
            for b in 0..<buffers.count {
                let ptr = buffers[b].mData!.assumingMemoryBound(to: Float.self)
                ptr[i] = out
            }
            n += 1
        }
    }

    private func chimeNote(_ f: Double, _ t: Double) -> Double {
        let env = exp(-t / 0.18) * min(1, t / 0.008)
        return 0.6 * env * (sin(2 * .pi * f * t) + 0.15 * sin(4 * .pi * f * t))
    }
}
