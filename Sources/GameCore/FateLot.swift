/// Fate Lots (GDD 14ad, M49c): one random draw from a Sect's own pool of its Cultivators, its Skins
/// and small amounts of Immortal Jade, paid with Insight.

/// The Fate Lot numbers in `balance.json`, all **(tune)**.
public struct FateLotConfig: Codable, Hashable, Sendable {
    /// Insight for one draw.
    public var price: Int
    /// Percent chance of a Cultivator, then of a Skin; the rest is Jade.
    public var cultivatorPercent: Int
    public var skinPercent: Int
    /// A Jade prize is a random amount from `jadeMin` to `jadeMax`.
    public var jadeMin: Int
    public var jadeMax: Int
    /// The draw that gives a Cultivator for sure, counting draws on one Sect since its last one.
    public var pity: Int
    /// Jade given in place of a Skin or Cultivator already owned.
    public var duplicateSkinJade: Int
    public var duplicateCultivatorJade: Int
}

/// What a Fate Lot gave.
public enum FateLotPrize: Hashable, Sendable {
    /// A Cultivator, by id. `duplicateJade` is the Jade given instead when they were already owned.
    case cultivator(String, duplicateJade: Int?)
    /// A Skin, by id. `duplicateJade` is the Jade given instead when it was already owned.
    case skin(String, duplicateJade: Int?)
    case jade(Int)

    /// The Immortal Jade this prize added.
    public var jade: Int {
        switch self {
        case .cultivator(_, let jade), .skin(_, let jade): return jade ?? 0
        case .jade(let amount): return amount
        }
    }
}

public struct FateLotResult: Hashable, Sendable {
    public var pathID: String
    public var prize: FateLotPrize
    /// True if the pity rule gave the Cultivator.
    public var byPity: Bool
}

extension MetaProgress {
    /// The Cultivators a Sect's Fate Lot can give: every one but its Disciple.
    public func fateLotCultivators(path: String, content: ContentLibrary) -> [CultivatorDefinition] {
        content.cultivators(path: path).filter { !$0.isDisciple }
    }

    /// The Skins a Sect's Fate Lot can give: those of every one of its Cultivators.
    public func fateLotSkins(path: String, content: ContentLibrary) -> [SkinDefinition] {
        content.cultivators(path: path).flatMap { content.skins(cultivator: $0.id) }
    }

    /// Draws on a Sect since it last gave a Cultivator.
    public func fateLotsWithoutCultivator(path: String) -> Int { fateLotPity?[path] ?? 0 }

    /// Draws left until a Sect's Fate Lot gives a Cultivator for sure, counting the one that does.
    public func fateLotsUntilPity(path: String, content: ContentLibrary) -> Int? {
        guard let config = content.balance.fateLot else { return nil }
        return max(1, config.pity - fateLotsWithoutCultivator(path: path))
    }

    /// True if a Sect's Fate Lot can be drawn at all: the Sect is unlocked and has something to give.
    public func canDrawFateLot(path id: String, content: ContentLibrary) -> Bool {
        guard content.balance.fateLot != nil, let path = content.path(id), isUnlocked(path) else { return false }
        return !fateLotCultivators(path: id, content: content).isEmpty
    }

    /// Draws one Fate Lot on a Sect. It uses a free Fate Lot from the Daily Check-In if one is
    /// waiting, else pays the Insight price. Draws come from the
    /// seeded generator kept in `fateLotState`, never the system one, so the same state always
    /// gives the same prize; the app seeds it once.
    @discardableResult
    public mutating func drawFateLot(path id: String, content: ContentLibrary) throws -> FateLotResult {
        guard let config = content.balance.fateLot else { throw MetaError.pathLocked }
        guard let path = content.path(id), isUnlocked(path) else { throw MetaError.pathLocked }
        let cultivators = fateLotCultivators(path: id, content: content)
        guard !cultivators.isEmpty else { throw MetaError.pathLocked }
        if let free = freeFateLots, free > 0 {
            freeFateLots = free > 1 ? free - 1 : nil
        } else {
            guard insight >= config.price else { throw MetaError.notEnoughInsight }
            insight -= config.price
        }
        var generator = SeededGenerator(seed: fateLotState ?? 0x4641_5445_4C4F_5453)
        defer { fateLotState = generator.state }
        func pick(_ count: Int) -> Int { Int(generator.next() % UInt64(count)) }

        let skins = fateLotSkins(path: id, content: content)
        let without = fateLotsWithoutCultivator(path: id)
        let roll = pick(100)
        let byPity = without + 1 >= config.pity
        let prize: FateLotPrize
        if byPity || roll < config.cultivatorPercent {
            let cultivator = cultivators[pick(cultivators.count)]
            if owns(cultivator) {
                prize = .cultivator(cultivator.id, duplicateJade: config.duplicateCultivatorJade)
            } else {
                ownedCultivators = (ownedCultivators ?? []).union([cultivator.id])
                if let waiting = content.skins(cultivator: cultivator.id).first(where: owns) {
                    try? equip(skin: waiting.id, content: content)
                }
                prize = .cultivator(cultivator.id, duplicateJade: nil)
            }
        } else if roll < config.cultivatorPercent + config.skinPercent, !skins.isEmpty {
            let skin = skins[pick(skins.count)]
            if owns(skin) {
                prize = .skin(skin.id, duplicateJade: config.duplicateSkinJade)
            } else {
                skinsOwned = (skinsOwned ?? []).union([skin.id])
                try? equip(skin: skin.id, content: content)
                prize = .skin(skin.id, duplicateJade: nil)
            }
        } else {
            prize = .jade(config.jadeMin + pick(config.jadeMax - config.jadeMin + 1))
        }
        earnJade(prize.jade)
        var pity = fateLotPity ?? [:]
        if case .cultivator = prize { pity[id] = nil } else { pity[id] = without + 1 }
        fateLotPity = pity.isEmpty ? nil : pity
        return FateLotResult(pathID: id, prize: prize, byPity: byPity && roll >= config.cultivatorPercent)
    }
}
