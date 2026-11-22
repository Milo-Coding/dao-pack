import AVFoundation
import GameCore

/// Synthesizes the sound effects and music in `Content/sounds.json` (GDD section 12).
/// Every effect and the music loop are rendered once into buffers when the app starts.
@MainActor
final class Sound {
    static let shared = Sound()

    var effectsOn = true
    var musicOn = true { didSet { updateMusic() } }

    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var pool: [AVAudioPlayerNode] = []
    private var nextPlayer = 0
    private let musicPlayer = AVAudioPlayerNode()
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var musicBuffer: AVAudioPCMBuffer?
    private var lastPlayed: [SoundBank.Effect: Date] = [:]
    private var started = false

    private init() {}

    func configure(_ bank: SoundBank) {
        let rate = format.sampleRate
        buffers = bank.effects.mapValues { makeBuffer(Synth.effect($0, sampleRate: rate)) }
        musicBuffer = makeBuffer(Synth.music(bank.music, sampleRate: rate))
        // Ambient: mixes with the player's own audio and respects the silent switch.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for _ in 0..<6 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            pool.append(node)
        }
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            started = true
        } catch {
            started = false
        }
        updateMusic()
    }

    /// Plays an effect. `minimumGap` drops repeats that come too fast (battle hits).
    func play(_ effect: SoundBank.Effect, minimumGap: TimeInterval = 0) {
        guard effectsOn, started, let buffer = buffers[effect.rawValue] else { return }
        let now = Date()
        if minimumGap > 0, let last = lastPlayed[effect], now.timeIntervalSince(last) < minimumGap { return }
        lastPlayed[effect] = now
        let node = pool[nextPlayer]
        nextPlayer = (nextPlayer + 1) % pool.count
        node.stop()
        node.scheduleBuffer(buffer, at: nil)
        node.play()
    }

    private func updateMusic() {
        guard started, let musicBuffer else { return }
        if musicOn {
            guard !musicPlayer.isPlaying else { return }
            musicPlayer.scheduleBuffer(musicBuffer, at: nil, options: .loops)
            musicPlayer.play()
        } else {
            musicPlayer.stop()
        }
    }

    private func makeBuffer(_ samples: [Float]) -> AVAudioPCMBuffer {
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(1, samples.count)))!
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            buffer.floatChannelData![0].update(from: src.baseAddress!, count: samples.count)
        }
        return buffer
    }
}

/// Plain sample generation, no audio APIs.
enum Synth {
    static func effect(_ tones: [SoundBank.Tone], sampleRate: Double) -> [Float] {
        let length = tones.map { ($0.delay ?? 0) + $0.seconds }.max() ?? 0
        var out = [Float](repeating: 0, count: Int(length * sampleRate) + 1)
        for tone in tones {
            let start = Int((tone.delay ?? 0) * sampleRate)
            let count = Int(tone.seconds * sampleRate)
            var osc = Oscillator(wave: tone.wave)
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let progress = t / tone.seconds
                let frequency = tone.from + ((tone.to ?? tone.from) - tone.from) * progress
                // Quick attack, then a smooth fade to silence.
                let envelope = min(1, t / 0.004) * pow(1 - progress, 1.6)
                out[start + i] += Float(osc.next(frequency: frequency, sampleRate: sampleRate) * envelope * tone.volume)
            }
        }
        return out
    }

    static func music(_ loop: SoundBank.MusicLoop, sampleRate: Double) -> [Float] {
        let steps = loop.voices.map(\.steps.count).max() ?? 0
        let stepSamples = Int(loop.stepSeconds * sampleRate)
        var out = [Float](repeating: 0, count: steps * stepSamples)
        for voice in loop.voices {
            // Group each note with its "-" holds.
            var notes: [(start: Int, length: Int, frequency: Double)] = []
            for (i, step) in voice.steps.enumerated() {
                if step == "-", !notes.isEmpty, notes[notes.count - 1].start + notes[notes.count - 1].length == i {
                    notes[notes.count - 1].length += 1
                } else if let f = SoundBank.frequency(of: step) {
                    notes.append((i, 1, f))
                }
            }
            for note in notes {
                var osc = Oscillator(wave: voice.wave)
                let count = note.length * stepSamples
                let release = min(Double(count), 0.05 * sampleRate)
                for i in 0..<count {
                    let t = Double(i) / sampleRate
                    let attack = min(1, t / 0.01)
                    let decay = 0.65 + 0.35 * exp(-t * 6)
                    let tail = min(1, Double(count - i) / release)
                    let index = note.start * stepSamples + i
                    out[index] += Float(osc.next(frequency: note.frequency, sampleRate: sampleRate) * attack * decay * tail * voice.volume)
                }
            }
        }
        return out
    }

    struct Oscillator {
        let wave: SoundBank.Wave
        var phase = 0.0
        var noise = 0.0
        var seed: UInt32 = 0x1234_5678

        init(wave: SoundBank.Wave) { self.wave = wave }

        mutating func next(frequency: Double, sampleRate: Double) -> Double {
            let value: Double
            switch wave {
            case .square: value = phase < 0.5 ? 0.6 : -0.6
            case .triangle: value = 4 * abs(phase - 0.5) - 1
            case .sine: value = sin(phase * 2 * .pi)
            case .saw: value = (2 * phase - 1) * 0.6
            case .noise: value = noise
            }
            phase += frequency / sampleRate
            if phase >= 1 {
                phase -= 1
                // Fixed-seed noise, new value each cycle, so `from` sets its pitch.
                seed = seed &* 1_664_525 &+ 1_013_904_223
                noise = Double(seed >> 8) / Double(1 << 24) * 2 - 1
            }
            return value
        }
    }
}
