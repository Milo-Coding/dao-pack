import Foundation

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
        for track in Track.allCases where music[track.rawValue] == nil {
            problems.append("No music for \(track.rawValue)")
        }
        for name in music.keys.sorted() where Track(rawValue: name) == nil {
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
    /// Which music plays where (GDD 14j). Menu plays outside a Run; the app picks it for Home,
    /// Sect Select, the Collection Log, Themes and Settings.
    public enum Track: String, CaseIterable, Sendable {
        case menu, shop, battle

        /// The track during a Run. Shop for the Round screen and Breakthrough, Battle while a
        /// fight plays, and silence once it ends (the debrief) and on the Run's last screens, so
        /// the victory or defeat sound plays alone.
        public static func during(_ phase: RunPhase, battle: BattleMusic) -> Track? {
            switch battle {
            case .playing: return .battle
            case .finished: return nil
            case .none: break
            }
            switch phase {
            case .shop, .breakthrough, .encounter, .pavilion: return .shop
            case .victory, .defeat, .cashedOut: return nil
            }
        }

        /// Where a battle's playback stands.
        public enum BattleMusic: Sendable { case none, playing, finished }

        /// True if the track picks up where it left off; false if it starts from the top each
        /// time it comes in, so every fight and every Round opens the same way.
        public var resumes: Bool { self == .menu }
    }
}
