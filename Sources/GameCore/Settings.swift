#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// Player preferences (GDD section 11), saved as `settings.json`. Missing keys take their
/// defaults, so later additions still load older files.
public struct Settings: Codable, Hashable, Sendable {
    public var haptics = true
    public var soundEffects = true
    public var music = true
    /// How many of the guided first Run's steps are done (GDD 14ab).
    public var tutorialStep = 0
    /// True once the guided first Run is finished, skipped or over.
    public var guidedRunDone = false
    /// The first-time tips already seen, by `TipTopic.key(pathID:)`.
    public var seenTips: Set<String> = []

    public init() {}

    /// Plays the tutorial again from the start: the next Run of its Sect is guided, and every
    /// first-time tip shows again.
    public mutating func replayTutorial() {
        tutorialStep = 0
        guidedRunDone = false
        seenTips = []
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        haptics = try c.decodeIfPresent(Bool.self, forKey: .haptics) ?? true
        soundEffects = try c.decodeIfPresent(Bool.self, forKey: .soundEffects) ?? true
        music = try c.decodeIfPresent(Bool.self, forKey: .music) ?? true
        tutorialStep = try c.decodeIfPresent(Int.self, forKey: .tutorialStep) ?? 0
        // Before M47 the tutorial was four tips; a player who had seen all four needs no guided Run.
        guidedRunDone = try c.decodeIfPresent(Bool.self, forKey: .guidedRunDone) ?? (tutorialStep >= 4)
        seenTips = try c.decodeIfPresent(Set<String>.self, forKey: .seenTips) ?? []
    }
}

/// `settings.json`: versioned like the other saves (CLAUDE.md).
public struct SettingsSave: Codable {
    public var schemaVersion: Int
    public var settings: Settings

    public static func encode(_ settings: Settings) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(SettingsSave(schemaVersion: GameCore.saveSchemaVersion, settings: settings))
    }

    public static func decode(_ data: Data) throws -> Settings {
        let save = try JSONDecoder().decode(SettingsSave.self, from: data)
        guard save.schemaVersion == GameCore.saveSchemaVersion else {
            throw RunSave.SaveError.unsupportedVersion(save.schemaVersion)
        }
        return save.settings
    }
}
