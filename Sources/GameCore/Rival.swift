/// A Rival (GDD 14z, M43): a different Cultivator of the player's own Sect, fought at fixed
/// Rounds in place of a fight, with a real Backpack under the same rules as the player's.
/// The battle treats a Rival as an enemy whose actions come from that Backpack (ADR 0012).
public struct RivalLoadout: Codable, Hashable, Sendable {
    public var cultivatorID: String
    public var backpack: Backpack

    public init(cultivatorID: String, backpack: Backpack) {
        self.cultivatorID = cultivatorID
        self.backpack = backpack
    }
}

extension ContentLibrary {
    /// What a Rival fights with: their own numbers (Qi, Defense, maximum health), their Sect's
    /// rules and their Innate, with no Boons and no Round scaling.
    func rivalSide(_ rival: RivalLoadout) -> (definition: EnemyDefinition, analysis: BuildAnalysis, modifiers: RunModifiers)? {
        guard let cultivator = cultivator(rival.cultivatorID) else { return nil }
        let own = forCultivator(cultivator)
        let modifiers = RunModifiers(path: own.path(cultivator.path), boons: [], innate: cultivator.innate, balance: own.balance)
        let analysis = BuildAnalysis(backpack: rival.backpack, content: own, pathID: cultivator.path, modifiers: modifiers)
        let definition = EnemyDefinition(id: cultivator.id, name: cultivator.name, family: "Rival", flavor: cultivator.flavor,
                                         health: Double(analysis.maxHealth), armor: nil, boss: nil, mechanic: nil,
                                         abilities: [], enragePercentPerSecond: nil, reflect: nil, tip: nil,
                                         spriteID: cultivator.sprite)
        return (definition, analysis, modifiers)
    }
}
