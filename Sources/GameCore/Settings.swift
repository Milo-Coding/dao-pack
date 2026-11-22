import Foundation

/// Player preferences (GDD section 11), saved as `settings.json`. Missing keys take their
/// defaults, so later additions still load older files.
public struct Settings: Codable, Hashable, Sendable {
    public var haptics = true
    public var soundEffects = true
    public var music = true
    /// How many of the first-Run tips have been seen (GDD section 11, Tutorial).
    public var tutorialStep = 0

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        haptics = try c.decodeIfPresent(Bool.self, forKey: .haptics) ?? true
        soundEffects = try c.decodeIfPresent(Bool.self, forKey: .soundEffects) ?? true
        music = try c.decodeIfPresent(Bool.self, forKey: .music) ?? true
        tutorialStep = try c.decodeIfPresent(Int.self, forKey: .tutorialStep) ?? 0
    }
}

/// The first-Run tips, in order: drag, rotate, fight, Refinement (GDD section 11).
public enum TutorialTip: Int, CaseIterable, Sendable {
    case move, rotate, fight, refine

    /// The tip to show for the given progress, or nil once all have been seen.
    public static func current(step: Int) -> TutorialTip? { TutorialTip(rawValue: step) }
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
