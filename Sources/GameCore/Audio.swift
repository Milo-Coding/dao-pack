#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// Sound effects and the music tracks (GDD sections 12 and 14j), loaded from
/// `Content/sounds.json`. Plain data: GameCore loads and validates it, the app synthesizes it.
public struct SoundBank: Codable, Hashable, Sendable {
    /// The file format version. Version 2 turned the one music loop into named tracks.
    public static let currentVersion = 2

    public var version: Int
    public var effects: [String: [Tone]]
    /// One loop per track, keyed by `Track` raw value.
    public var music: [String: MusicLoop]
    /// How long one track takes to fade into the next (tune).
    public var crossfadeSeconds: Double

    public init(version: Int = SoundBank.currentVersion, effects: [String: [Tone]], music: [String: MusicLoop],
                crossfadeSeconds: Double = 0.6) {
        self.version = version
        self.effects = effects
        self.music = music
        self.crossfadeSeconds = crossfadeSeconds
    }

    public func loop(_ track: Track) -> MusicLoop? { music[track.rawValue] }

    public enum Wave: String, Codable, Sendable { case square, triangle, sine, saw, noise }

    /// One tone in an effect: a pitch slide from `from` to `to` Hz over `seconds`,
    /// starting `delay` seconds into the effect.
    public struct Tone: Codable, Hashable, Sendable {
        public var wave: Wave
        public var from: Double
        public var to: Double?
        public var seconds: Double
        public var delay: Double?
        public var volume: Double

        public init(wave: Wave, from: Double, to: Double? = nil, seconds: Double, delay: Double? = nil, volume: Double) {
            self.wave = wave
            self.from = from
            self.to = to
            self.seconds = seconds
            self.delay = delay
            self.volume = volume
        }
    }

    /// A looping tune. Each voice is a list of steps, one per eighth note: a note name such
    /// as "D4", "-" to hold the previous note, or "." for silence. Voices loop together.
    public struct MusicLoop: Codable, Hashable, Sendable {
        public var beatsPerMinute: Double
        public var voices: [Voice]

        public init(beatsPerMinute: Double, voices: [Voice]) {
            self.beatsPerMinute = beatsPerMinute
            self.voices = voices
        }

        public var stepSeconds: Double { 30 / beatsPerMinute }
    }

    public struct Voice: Codable, Hashable, Sendable {
        public var wave: Wave
        public var volume: Double
        public var steps: [String]

        public init(wave: Wave, volume: Double, steps: [String]) {
            self.wave = wave
            self.volume = volume
            self.steps = steps
        }
    }

    /// The effects the app plays. Every one must be in the bank.
    public enum Effect: String, CaseIterable, Sendable {
        case buy, sell, reroll, place, rotate, refine, craft, refused
        case fight, hit, hurt, victory, defeat, boon, cashOut
        /// Sealing or unsealing a shop offer (GDD 14j).
        case seal
    }

    /// Frequency in Hz of a note name such as "A4" (440), "C#5" or "Bb3". Nil if it is not one.
    public static func frequency(of note: String) -> Double? {
        let letters: [Character: Int] = ["C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2]
        var chars = Array(note)
        guard let first = chars.first, var semitones = letters[first] else { return nil }
        chars.removeFirst()
        if chars.first == "#" { semitones += 1; chars.removeFirst() } else if chars.first == "b" { semitones -= 1; chars.removeFirst() }
        guard let octave = Int(String(chars)), (0...8).contains(octave) else { return nil }
        semitones += (octave - 4) * 12
        return 440 * pow(2, Double(semitones) / 12)
    }

    public static func load(from directory: URL) throws -> SoundBank {
        let url = directory.appendingPathComponent("sounds.json")
        guard let data = try? Data(contentsOf: url) else { throw ContentError.missingFile("sounds.json") }
        return try JSONDecoder().decode(SoundBank.self, from: data)
    }

    /// Every problem found. Empty means the bank is valid.
    public func validate() -> [String] {
        var problems: [String] = []
        for effect in Effect.allCases where effects[effect.rawValue] == nil {
            problems.append("No sound for \(effect.rawValue)")
        }
        for (name, tones) in effects.sorted(by: { $0.key < $1.key }) {
            if tones.isEmpty { problems.append("\(name): needs a tone") }
            for tone in tones {
                if tone.seconds <= 0 || tone.seconds > 2 { problems.append("\(name): tone length must be 0 to 2 seconds") }
                if tone.from <= 0 || (tone.to ?? 1) <= 0 { problems.append("\(name): frequencies must be positive") }
                if !(0...1).contains(tone.volume) { problems.append("\(name): volume must be 0 to 1") }
                if (tone.delay ?? 0) < 0 { problems.append("\(name): delay cannot be negative") }
            }
        }
        if version != Self.currentVersion { problems.append("sounds.json version \(version) is not \(Self.currentVersion)") }
        if !(0...3).contains(crossfadeSeconds) { problems.append("Music: crossfadeSeconds must be 0 to 3") }
        for track in Track.required where music[track.rawValue] == nil {
            problems.append("No music for \(track.rawValue)")
        }
        for name in music.keys.sorted() where !Track.required.contains(Track(rawValue: name)) && Track(rawValue: name).regionID == nil {
            problems.append("Music: unknown track \(name)")
        }
        for (name, loop) in music.sorted(by: { $0.key < $1.key }) {
            if loop.beatsPerMinute <= 0 { problems.append("Music \(name): beatsPerMinute must be positive") }
            if loop.voices.isEmpty { problems.append("Music \(name): needs a voice") }
            let lengths = Set(loop.voices.map(\.steps.count))
            if lengths.count > 1 { problems.append("Music \(name): every voice needs the same number of steps") }
            for (i, voice) in loop.voices.enumerated() {
                if !(0...1).contains(voice.volume) { problems.append("Music \(name) voice \(i): volume must be 0 to 1") }
                for step in voice.steps where step != "-" && step != "." && Self.frequency(of: step) == nil {
                    problems.append("Music \(name) voice \(i): \(step) is not a note")
                }
            }
        }
        return problems
    }
}

extension SoundBank {
    /// Which music plays where (GDD 14j and 14z). Menu plays outside a Run; the app picks it
    /// for Home, Sect Select, the Collection Log, Themes and Settings. A Run plays its Region's
    /// shop track (falling back to the shared shop track), the battle track, and the Boss track
    /// in every Boss battle.
    public struct Track: Hashable, Sendable, RawRepresentable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        public static let menu = Track(rawValue: "menu")
        public static let shop = Track(rawValue: "shop")
        public static let battle = Track(rawValue: "battle")
        /// Every Boss battle, Endless Bosses included (GDD 14z, M42).
        public static let boss = Track(rawValue: "boss")
        /// One Region's shop track, `shop_<region id>` (GDD 14z, M42).
        public static func shop(region: String) -> Track { Track(rawValue: "shop_\(region)") }

        /// The tracks every bank must have.
        public static let required: [Track] = [.menu, .shop, .battle, .boss]

        /// A Region shop track's Region id, if this is one.
        public var regionID: String? {
            rawValue.hasPrefix("shop_") ? String(rawValue.dropFirst("shop_".count)) : nil
        }

        /// The track during a Run. Shop for the Round screen and Breakthrough, Battle (or Boss)
        /// while a fight plays, and silence once it ends (the debrief) and on the Run's last
        /// screens, so the victory or defeat sound plays alone.
        public static func during(_ phase: RunPhase, battle: BattleMusic, region: String? = nil,
                                  bossBattle: Bool = false) -> Track? {
            switch battle {
            case .playing: return bossBattle ? .boss : .battle
            case .finished: return nil
            case .none: break
            }
            switch phase {
            case .shop, .breakthrough, .encounter, .pavilion: return region.map { .shop(region: $0) } ?? .shop
            case .victory, .defeat, .cashedOut: return nil
            }
        }

        /// Where a battle's playback stands.
        public enum BattleMusic: Sendable { case none, playing, finished }

        /// True if the track picks up where it left off; false if it starts from the top each
        /// time it comes in, so every fight and every Round opens the same way.
        public var resumes: Bool { self == .menu }
    }

    /// The loop that plays for `track`: a Region shop track with no loop of its own falls back
    /// to the shared shop track.
    public func playable(_ track: Track) -> (track: Track, loop: MusicLoop)? {
        if let loop = loop(track) { return (track, loop) }
        if track.regionID != nil, let loop = loop(.shop) { return (.shop, loop) }
        return nil
    }
}

/// Plain sample generation for the sounds in `sounds.json`, no audio APIs. The app plays it;
/// the Simulator writes it to `.wav` files for sign-off (GDD 14z, M42).
public enum Synth {

    public static func effect(_ tones: [SoundBank.Tone], sampleRate: Double) -> [Float] {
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

    public static func music(_ loop: SoundBank.MusicLoop, sampleRate: Double) -> [Float] {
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
