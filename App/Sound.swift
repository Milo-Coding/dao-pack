import AVFoundation
import GameCore

/// Synthesizes the sound effects and music in `Content/sounds.json` (GDD section 12).
/// Every effect and music track is rendered once into buffers when the app starts. One
/// track plays at a time, crossfading into the next (GDD 14j).
@MainActor
final class Sound {
    static let shared = Sound()

    var effectsOn = true
    var musicOn = true { didSet { updateMusic() } }

    private let engine = AVAudioEngine()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var pool: [AVAudioPlayerNode] = []
    private var nextPlayer = 0
    private var musicPlayers: [SoundBank.Track: AVAudioPlayerNode] = [:]
    private var musicBuffers: [SoundBank.Track: AVAudioPCMBuffer] = [:]
    /// Tracks with a loop scheduled on their player, playing or paused.
    private var scheduled: Set<SoundBank.Track> = []
    private var crossfadeSeconds = 0.6
    private var fade: Task<Void, Never>?
    /// The track the current screen wants; nil for silence.
    private var wanted: SoundBank.Track?
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var lastPlayed: [SoundBank.Effect: Date] = [:]
    private var started = false

    private init() {}

    func configure(_ bank: SoundBank) {
        let rate = format.sampleRate
        buffers = bank.effects.mapValues { makeBuffer(Synth.effect($0, sampleRate: rate)) }
        for track in SoundBank.Track.allCases {
            if let loop = bank.loop(track) { musicBuffers[track] = makeBuffer(Synth.music(loop, sampleRate: rate)) }
        }
        crossfadeSeconds = bank.crossfadeSeconds
        for _ in 0..<6 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            pool.append(node)
        }
        for track in SoundBank.Track.allCases {
            let node = AVAudioPlayerNode()
            node.volume = 0
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            musicPlayers[track] = node
        }
        // Activating the audio session can block, so it runs off the main thread; the engine
        // starts once it is done. Ambient: mixes with the player's own audio and respects
        // the silent switch.
        Task {
            await Task.detached(priority: .userInitiated) {
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.ambient, options: [.mixWithOthers])
                try? session.setActive(true)
            }.value
            do {
                try engine.start()
                started = true
            } catch {
                started = false
            }
            updateMusic()
        }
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

    /// Asks for a track (nil for silence). The current one fades out as the new one fades in.
    func setTrack(_ track: SoundBank.Track?) {
        guard track != wanted else { return }
        wanted = track
        updateMusic()
    }

    private func updateMusic() {
        guard started else { return }
        let target = musicOn ? wanted : nil
        fade?.cancel()
        guard musicOn else {
            // The toggle cuts the music at once.
            for (track, node) in musicPlayers { node.stop(); node.volume = 0; scheduled.remove(track) }
            return
        }
        if let target, let node = musicPlayers[target], let buffer = musicBuffers[target], !node.isPlaying {
            // Shop and Battle start from the top; Menu picks up where it paused.
            if !target.resumes || !scheduled.contains(target) {
                node.stop()
                node.scheduleBuffer(buffer, at: nil, options: .loops)
                scheduled.insert(target)
            }
            node.play()
        }
        let start = musicPlayers.mapValues(\.volume)
        let seconds = crossfadeSeconds
        fade = Task { @MainActor [weak self] in
            let steps = max(1, Int(seconds * 30))
            for step in 1...steps {
                if seconds > 0 { try? await Task.sleep(nanoseconds: UInt64(seconds / Double(steps) * 1_000_000_000)) }
                guard !Task.isCancelled, let self else { return }
                let t = Float(step) / Float(steps)
                for (track, node) in self.musicPlayers {
                    let goal: Float = track == target ? 1 : 0
                    node.volume = (start[track] ?? 0) + (goal - (start[track] ?? 0)) * t
                }
            }
            guard let self else { return }
            for (track, node) in self.musicPlayers where track != target && node.isPlaying {
                if track.resumes {
                    node.pause()
                } else {
                    node.stop()
                    self.scheduled.remove(track)
                }
            }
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
