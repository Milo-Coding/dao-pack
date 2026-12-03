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
    /// The loaded bank, so a Region with no shop track of its own plays the shared one.
    private var bank: SoundBank?
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var lastPlayed: [SoundBank.Effect: Date] = [:]
    private var started = false

    private init() {}

    func configure(_ bank: SoundBank) {
        let rate = format.sampleRate
        buffers = bank.effects.mapValues { makeBuffer(Synth.effect($0, sampleRate: rate)) }
        // Every track in the bank: the required ones and each Region's shop track (GDD 14z).
        let tracks = bank.music.keys.sorted().map(SoundBank.Track.init(rawValue:))
        for track in tracks {
            if let loop = bank.loop(track) { musicBuffers[track] = makeBuffer(Synth.music(loop, sampleRate: rate)) }
        }
        self.bank = bank
        crossfadeSeconds = bank.crossfadeSeconds
        for _ in 0..<6 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            pool.append(node)
        }
        for track in tracks {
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
        let track = track.flatMap { bank?.playable($0)?.track ?? $0 }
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

