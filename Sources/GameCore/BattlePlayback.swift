#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// `battle.json`: where the playback of a fight stood when the app left the foreground, so a
/// fight in progress can resume paused after the app is closed (GDD 14o). The battle itself is
/// already decided and saved in `run.json`; this only holds what the player has not watched yet.
public struct BattlePlayback: Codable, Hashable, Sendable {
    public var schemaVersion: Int
    /// The Run's seed and Round, so a playback is only resumed with the Run it came from.
    public var seed: UInt64
    public var round: Int
    /// Ticks already played.
    public var tick: Double
    public var report: BattleReport
    /// The Backpack as it was when the fight started.
    public var backpack: Backpack
    /// Insight already paid if the fight ended the Run, for the Run Summary.
    public var rewards: RunRewards?

    public init(seed: UInt64, round: Int, tick: Double, report: BattleReport, backpack: Backpack, rewards: RunRewards? = nil) {
        schemaVersion = GameCore.saveSchemaVersion
        self.seed = seed
        self.round = round
        self.tick = tick
        self.report = report
        self.backpack = backpack
        self.rewards = rewards
    }

    /// True if this playback belongs to `state` and has something left to watch.
    public func resumes(_ state: RunState) -> Bool {
        seed == state.seed && round == state.round && tick < Double(report.ticks)
    }

    /// The Round this fight was fought in. `state` is saved after the fight, so a win has
    /// already moved it on to the next Round; a loss leaves it where it was.
    public func foughtRound(in state: RunState) -> Int {
        state.phase == .defeat ? state.round : max(1, state.roundsCleared)
    }

    public func encode() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> BattlePlayback {
        let playback = try JSONDecoder().decode(BattlePlayback.self, from: data)
        guard playback.schemaVersion == GameCore.saveSchemaVersion else {
            throw RunSave.SaveError.unsupportedVersion(playback.schemaVersion)
        }
        return playback
    }
}
