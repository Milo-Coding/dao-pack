import Foundation

/// Sound effects and the music loop (GDD section 12), loaded from `Content/sounds.json`.
/// Plain data: GameCore loads and validates it, the app synthesizes it.
public struct SoundBank: Codable, Hashable, Sendable {
    public var effects: [String: [Tone]]
    public var music: MusicLoop

    public init(effects: [String: [Tone]], music: MusicLoop) {
        self.effects = effects
        self.music = music
    }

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
        if music.beatsPerMinute <= 0 { problems.append("Music: beatsPerMinute must be positive") }
        if music.voices.isEmpty { problems.append("Music: needs a voice") }
        let lengths = Set(music.voices.map(\.steps.count))
        if lengths.count > 1 { problems.append("Music: every voice needs the same number of steps") }
        for (i, voice) in music.voices.enumerated() {
            if !(0...1).contains(voice.volume) { problems.append("Music voice \(i): volume must be 0 to 1") }
            for step in voice.steps where step != "-" && step != "." && Self.frequency(of: step) == nil {
                problems.append("Music voice \(i): \(step) is not a note")
            }
        }
        return problems
    }
}
