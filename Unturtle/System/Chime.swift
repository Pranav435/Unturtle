import AVFoundation

/// The soft chime (port of main.js:203-215): two sine tones, 660 Hz at t=0 and 880 Hz at t=0.18 s.
/// Each ramps linearly 0 -> 0.08 over 30 ms, decays exponentially to 0.0001 by 0.9 s after its
/// start, and stops 1.0 s after its start. Rendered once into a buffer; the engine starts lazily.
final class Chime {
    private static let sampleRate = 48_000.0
    private let format: AVAudioFormat
    private let buffer: AVAudioPCMBuffer?
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?

    init() {
        let fmt = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1)!
        format = fmt
        buffer = Self.render(format: fmt)
    }

    func play() {
        guard let buffer else { return }
        if engine == nil {
            let e = AVAudioEngine()
            let p = AVAudioPlayerNode()
            e.attach(p)
            e.connect(p, to: e.mainMixerNode, format: format)
            engine = e
            player = p
        }
        guard let engine, let player else { return }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        player.play()
    }

    private static func render(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(sampleRate * 1.2)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let out = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frames
        let peak = 0.08, floor = 0.0001, attack = 0.03, decayEnd = 0.9, stop = 1.0
        let tones: [(freq: Double, start: Double)] = [(660, 0), (880, 0.18)]
        for i in 0..<Int(frames) {
            let t = Double(i) / sampleRate
            var sample = 0.0
            for tone in tones {
                let local = t - tone.start
                if local < 0 || local >= stop { continue }
                let gain: Double
                if local < attack {
                    gain = peak * local / attack
                } else if local < decayEnd {
                    gain = peak * pow(floor / peak, (local - attack) / (decayEnd - attack))
                } else {
                    gain = floor
                }
                sample += gain * sin(2 * .pi * tone.freq * local)
            }
            out[i] = Float(sample)
        }
        return buf
    }
}
