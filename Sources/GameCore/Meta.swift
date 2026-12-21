#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// What one Item looks like in the Collection Log.
public struct CollectionEntry: Codable, Hashable, Sendable {
    /// Times bought, in the shop or the Treasure Pavilion.
    public var timesBought: Int = 0
    /// Times made by a Recipe (Evolved Items). Replaces M5's "best Tier", since Tiers are now
    /// fixed (GDD 14k).
    public var timesCrafted: Int = 0

    public init(timesBought: Int = 0, timesCrafted: Int = 0) {
        self.timesBought = timesBought
        self.timesCrafted = timesCrafted
    }

    enum CodingKeys: String, CodingKey { case timesBought, timesCrafted }

    /// Entries saved before M13 have `bestTier` instead of `timesCrafted`; a crafted Item
    /// then counts as crafted once.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        timesBought = try c.decodeIfPresent(Int.self, forKey: .timesBought) ?? 0
        timesCrafted = try c.decodeIfPresent(Int.self, forKey: .timesCrafted) ?? 0
    }
}

/// How a Run ended, for rewards.
public enum RunEnding: String, Codable, Sendable {
    /// Cashed Out after beating Boss 3, at the last Round or in Endless: keeps every reward.
    case cashOut
    case defeat, abandoned
}

/// Insight paid for one Run, with the parts shown on the Run Summary.
public struct RunRewards: Codable, Hashable, Sendable {
    public var roundsCleared: Int
    public var bossesDefeated: Int
    public var fromRounds: Int
    public var fromBosses: Int
    public var fromVictory: Int
    /// Endless Rounds and Endless Bosses beaten.
    public var endlessRounds: Int = 0
    public var endlessBosses: Int = 0
    /// Insight kept from Endless, after any cut for a defeat.
    public var fromEndless: Int = 0
    /// Insight from Endless lost to a defeat or abandon.
    public var endlessLost: Int = 0
    public var total: Int { fromRounds + fromBosses + fromVictory + fromEndless }
}

/// One day's Daily Check-In reward (GDD 14ad, M49d). In `balance.json` it is an object with one
/// key: `{"insight": 5}`, `{"jade": 10}` or `{"fateLot": 1}`.
public enum CheckInReward: Hashable, Sendable, Codable {
    case insight(Int)
    case jade(Int)
    /// Free Fate Lots, drawn on any unlocked Sect the player picks.
    case fateLot(Int)

    enum CodingKeys: String, CodingKey { case insight, jade, fateLot }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let n = try c.decodeIfPresent(Int.self, forKey: .insight) { self = .insight(n) }
        else if let n = try c.decodeIfPresent(Int.self, forKey: .jade) { self = .jade(n) }
        else if let n = try c.decodeIfPresent(Int.self, forKey: .fateLot) { self = .fateLot(n) }
        else { throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "A check-in reward needs insight, jade or fateLot")) }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .insight(let n): try c.encode(n, forKey: .insight)
        case .jade(let n): try c.encode(n, forKey: .jade)
        case .fateLot(let n): try c.encode(n, forKey: .fateLot)
        }
    }

    public var amount: Int {
        switch self { case .insight(let n), .jade(let n), .fateLot(let n): return n }
    }
}

/// The result of a Daily Check-In.
public struct CheckInResult: Hashable, Sendable {
    /// 1 to 7.
    public var day: Int
    public var reward: CheckInReward
}

public enum MetaError: Error, Equatable {
    case notEnoughInsight
    case notEnoughJade
    case unknownItem
    case alreadyUnlocked
    case notOwned
    case pathLocked
    case unknownCultivator
    case unknownSkin
    case unknownCosmetic
}

/// Everything that persists across Runs (GDD section 10): Insight, unlocks, the Collection
/// Log and the Daily Check-In. Unlocks only; nothing here adds power to a Run.
/// Saved as `meta.json`. Dates come in as day numbers from the app: GameCore never reads the clock.
public struct MetaProgress: Codable, Hashable, Sendable {
    public var insight: Int = 0
    /// Items bought with Insight. Starting Items are not listed.
    public var unlockedItemIDs: Set<String> = []
    public var runsFinished: Int = 0
    public var victories: Int = 0
    public var bossesDefeated: Int = 0
    public var bestRound: Int = 0
    public var totalInsightEarned: Int = 0
    /// Keyed by Item id. An Item is discovered once it is in here.
    public var collection: [String: CollectionEntry] = [:]
    /// Recipe ids crafted at least once.
    public var discoveredRecipes: Set<String> = []
    /// Recipe ids learned without crafting them, at a Sect Library (GDD 14k). Optional so
    /// saves from before M14 still load.
    public var revealedRecipes: Set<String>?

    /// Day number of the last Check-In, or nil if never.
    public var lastCheckInDay: Int?
    /// Days claimed in the current 7-day cycle, 0 to 6. Missing a day never resets it.
    public var checkInStreakDay: Int = 0
    public var ownedCosmetics: Set<String> = []
    public var selectedCosmetic: String?
    /// Cultivators bought on Cultivator Select (GDD 14y). Disciples are not listed. Optional so
    /// older saves load; `MetaSave.decode` carries Skins bought before M34 over into it.
    public var ownedCultivators: Set<String>?
    /// The last Cultivator played on each Sect id; a Sect missing here starts on its Disciple.
    public var lastCultivators: [String: String]?
    /// Skins bought in the Wardrobe (GDD 14y). Optional so older saves load. Named apart from the
    /// pre-M34 `ownedSkins`, which `MetaSave.decode` reads as Cultivators.
    public var skinsOwned: Set<String>?
    /// The Skin each Cultivator wears, by Cultivator id; one missing here wears their own look.
    public var skinsEquipped: [String: String]?
    /// Rivals beaten at least once, by Cultivator id (GDD 14z, M43). Optional so older saves load.
    public var beatenRivals: Set<String>?
    /// Immortal Jade, the meta currency that buys Skins and Backpack themes (GDD 14ad, M49b).
    /// Optional so older saves load; read it through `jade`.
    public var immortalJade: Int?
    /// The Fate Lot generator's state (GDD 14ad, M49c). Nil until the app seeds it or the first draw.
    public var fateLotState: UInt64?
    /// Fate Lots drawn on each Sect id since it last gave a Cultivator, for the pity rule.
    public var fateLotPity: [String: Int]?
    /// Free Fate Lots waiting to be drawn, from the Daily Check-In (GDD 14ad, M49d).
    public var freeFateLots: Int?

    public init() {}

    /// Immortal Jade held.
    public var jade: Int {
        get { immortalJade ?? 0 }
        set { immortalJade = newValue }
    }

    /// Adds Immortal Jade.
    public mutating func earnJade(_ amount: Int) { jade += amount }

    // MARK: Unlocks

    /// Every Item the shop may offer: starting Items plus unlocked ones.
    public func availableItemIDs(_ content: ContentLibrary) -> Set<String> {
        content.startingItemIDs.union(unlockedItemIDs)
    }

    public func isUnlocked(_ item: ItemDefinition) -> Bool {
        item.unlockCost == nil || unlockedItemIDs.contains(item.id)
    }

    public mutating func unlock(_ itemID: String, content: ContentLibrary) throws {
        guard let item = content.item(itemID), let cost = item.unlockCost else {
            throw content.item(itemID) == nil ? MetaError.unknownItem : MetaError.alreadyUnlocked
        }
        guard !unlockedItemIDs.contains(itemID) else { throw MetaError.alreadyUnlocked }
        // Items that only appear on locked Sects wait until a Sect that offers them unlocks.
        guard canUseInSomePath(item, content: content) else { throw MetaError.pathLocked }
        guard insight >= cost else { throw MetaError.notEnoughInsight }
        insight -= cost
        unlockedItemIDs.insert(itemID)
    }

    /// True if the Item is neutral or belongs to at least one unlocked Sect.
    public func canUseInSomePath(_ item: ItemDefinition, content: ContentLibrary) -> Bool {
        guard let paths = item.paths else { return true }
        return paths.contains { id in content.path(id).map(isUnlocked) ?? false }
    }

    /// Sects unlock by total Bosses defeated across all Runs.
    public func isUnlocked(_ path: PathDefinition) -> Bool {
        bossesDefeated >= path.unlockAfterBosses
    }

    /// Sects a new Run can begin on: unlocked and playable, in content order.
    public func startablePaths(_ content: ContentLibrary) -> [PathDefinition] {
        content.paths.filter { isUnlocked($0) && $0.playable }
    }

    /// The Random Sect pick (GDD 14k): one startable Sect, chosen from the new Run's seed, so the
    /// same seed and unlocks always pick the same Sect. It draws from its own generator, so the
    /// Run itself is the same as one started on that Sect directly. Nil if no Sect can begin.
    public func randomPath(seed: UInt64, content: ContentLibrary) -> PathDefinition? {
        let paths = startablePaths(content)
        guard !paths.isEmpty else { return nil }
        var generator = SeededGenerator(seed: seed ^ 0x5241_4E44_5041_5448)
        return paths[Int(generator.next() % UInt64(paths.count))]
    }

    // MARK: Collection Log

    public func isDiscovered(_ itemID: String) -> Bool { collection[itemID] != nil }

    /// Records a bought Item. Returns the Insight earned, which is non-zero only the
    /// first time the Item is discovered.
    @discardableResult
    public mutating func recordPurchase(_ itemID: String, content: ContentLibrary) -> Int {
        let reward = recordFound(itemID, content: content)
        collection[itemID]?.timesBought += 1
        return reward
    }

    /// Records an Item gained without buying it (a Hermit's Gift, an Ancient Tomb). Returns
    /// the Insight earned, which is non-zero only the first time the Item is discovered.
    @discardableResult
    public mutating func recordFound(_ itemID: String, content: ContentLibrary) -> Int {
        let isNew = collection[itemID] == nil
        collection[itemID] = collection[itemID] ?? CollectionEntry()
        guard isNew else { return 0 }
        let reward = content.balance.insightPerDiscovery
        earn(reward)
        return reward
    }

    /// True once a Recipe is crafted or learned at a Sect Library.
    public func isDiscovered(recipe id: String) -> Bool {
        discoveredRecipes.contains(id) || (revealedRecipes ?? []).contains(id)
    }

    /// Learns a Recipe without crafting it (Sect Library). Crafting it later still pays the
    /// first-craft Insight.
    public mutating func reveal(recipe id: String) {
        revealedRecipes = (revealedRecipes ?? []).union([id])
    }

    /// Records a crafted Recipe and its evolved Item in the Collection Log. Returns the
    /// Insight earned, which is non-zero only the first time the Recipe is crafted.
    @discardableResult
    public mutating func recordRecipe(_ recipeID: String, content: ContentLibrary) -> Int {
        guard let recipe = content.recipe(recipeID) else { return 0 }
        var entry = collection[recipe.result] ?? CollectionEntry()
        entry.timesCrafted += 1
        collection[recipe.result] = entry
        guard discoveredRecipes.insert(recipeID).inserted else { return 0 }
        let reward = content.balance.insightPerRecipe
        earn(reward)
        return reward
    }

    /// Records every Recipe crafted by one action. Returns the Insight earned from
    /// first-time Recipes.
    @discardableResult
    public mutating func record(_ refinements: [RefinementEvent], content: ContentLibrary) -> Int {
        refinements.reduce(0) { $0 + recordRecipe($1.recipeID, content: content) }
    }

    /// Applies what happened in a Run to the Collection Log and Insight: a bought or found
    /// Item is discovered the first time, a crafted Recipe pays the first time, and a Recipe
    /// learned at a Sect Library becomes known (GDD sections 5 and 12). Returns what was gained.
    @discardableResult
    public mutating func apply(_ events: [RunEvent], content: ContentLibrary) -> MetaGains {
        var gains = MetaGains()
        for event in events {
            switch event {
            case .bought(let id):
                gains.itemInsight[id, default: 0] += recordPurchase(id, content: content)
            case .found(let id):
                gains.itemInsight[id, default: 0] += recordFound(id, content: content)
            case .refined(let refinement):
                gains.recipeInsight += recordRecipe(refinement.recipeID, content: content)
            case .revealed(let id):
                reveal(recipe: id)
            case .beatRival(let id):
                gains.rivalInsight += recordRivalWin(id, content: content)
            }
        }
        return gains
    }

    /// Records a Rival beaten. Returns the Insight earned, which is non-zero only the first
    /// time that Rival is beaten (GDD 14z, M43).
    @discardableResult
    public mutating func recordRivalWin(_ cultivatorID: String, content: ContentLibrary) -> Int {
        var beaten = beatenRivals ?? []
        guard beaten.insert(cultivatorID).inserted else { return 0 }
        beatenRivals = beaten
        let reward = content.balance.rivalInsight ?? 0
        earn(reward)
        return reward
    }

    public func hasBeaten(rival cultivatorID: String) -> Bool { (beatenRivals ?? []).contains(cultivatorID) }

    // MARK: Run rewards

    /// Pays Insight for a Run that has ended and updates the totals. Call once per Run.
    /// Rounds cleared and Bosses beaten pay even on a defeat or abandon (partial rewards).
    @discardableResult
    public mutating func recordRun(_ state: RunState, ending: RunEnding, content: ContentLibrary) -> RunRewards {
        let b = content.balance
        let cleared = Run(content: content, state: state).roundsCleared
        let endlessRounds = max(0, cleared - b.rounds)
        let endlessBosses = (1...max(1, cleared)).filter { content.endlessBoss(round: $0) != nil }.count
        let bosses = state.bossesDefeated
        let won = cleared >= b.rounds
        let endlessInsight = endlessRounds * b.insightPerRoundCleared + endlessBosses * b.insightPerBoss
        let kept = ending == .cashOut ? endlessInsight : endlessInsight * b.endless.defeatKeepsPercent / 100
        let rewards = RunRewards(
            roundsCleared: cleared, bossesDefeated: bosses,
            fromRounds: (cleared - endlessRounds) * b.insightPerRoundCleared,
            fromBosses: max(0, bosses - endlessBosses) * b.insightPerBoss,
            fromVictory: won ? b.insightForVictory : 0,
            endlessRounds: endlessRounds, endlessBosses: endlessBosses,
            fromEndless: kept, endlessLost: endlessInsight - kept)
        earn(rewards.total)
        bossesDefeated += bosses
        bestRound = max(bestRound, ending == .cashOut ? cleared : state.round)
        if ending != .abandoned { runsFinished += 1 }
        if won { victories += 1 }
        return rewards
    }

    // MARK: Daily Check-In

    public func canCheckIn(today: Int) -> Bool {
        guard let last = lastCheckInDay else { return true }
        return today != last
    }

    /// The day (1 to 7) the next Check-In will claim.
    public var nextCheckInDay: Int { checkInStreakDay % 7 + 1 }

    /// Claims today's reward from the 7-day cycle in `balance.json` (GDD 14ad, M49d): Insight,
    /// Immortal Jade or a free Fate Lot, then the cycle restarts. Returns nil if already claimed
    /// today. A different day number counts as a new day even if the device clock went backwards
    /// (GDD accepts clock cheating).
    public mutating func checkIn(today: Int, content: ContentLibrary) -> CheckInResult? {
        guard canCheckIn(today: today) else { return nil }
        let day = nextCheckInDay
        lastCheckInDay = today
        checkInStreakDay = day % 7
        let reward = content.balance.checkInRewards[day - 1]
        switch reward {
        case .insight(let n): earn(n)
        case .jade(let n): earnJade(n)
        case .fateLot(let n): freeFateLots = (freeFateLots ?? 0) + n
        }
        return CheckInResult(day: day, reward: reward)
    }

    // MARK: Cosmetics

    public func owns(_ cosmetic: CosmeticDefinition) -> Bool {
        cosmetic.starting || ownedCosmetics.contains(cosmetic.id)
    }

    /// Buys a Backpack theme with Immortal Jade in the Wardrobe (GDD 14ad, M49b).
    public mutating func buy(cosmetic id: String, content: ContentLibrary) throws {
        guard let cosmetic = content.cosmetic(id) else { throw MetaError.unknownCosmetic }
        guard !owns(cosmetic), let price = cosmetic.price else { throw MetaError.alreadyUnlocked }
        guard jade >= price else { throw MetaError.notEnoughJade }
        jade -= price
        ownedCosmetics.insert(id)
    }

    public mutating func select(cosmetic id: String, content: ContentLibrary) throws {
        guard let cosmetic = content.cosmetic(id), owns(cosmetic) else { throw MetaError.notOwned }
        selectedCosmetic = id
    }

    /// The theme to draw with: the selected one if still valid, else the first starting one.
    public func activeCosmetic(_ content: ContentLibrary) -> CosmeticDefinition? {
        if let id = selectedCosmetic, let c = content.cosmetic(id), owns(c) { return c }
        return content.cosmetics.first(where: \.starting)
    }

    // MARK: Cultivators (GDD 14y)

    public func owns(_ cultivator: CultivatorDefinition) -> Bool {
        cultivator.isDisciple || (ownedCultivators ?? []).contains(cultivator.id)
    }

    /// Buys a Cultivator with Insight. Only an unlocked Sect's Cultivators are for sale.
    public mutating func buy(cultivator id: String, content: ContentLibrary) throws {
        guard let cultivator = content.cultivator(id) else { throw MetaError.unknownCultivator }
        guard let cost = cultivator.unlockCost, !owns(cultivator) else { throw MetaError.alreadyUnlocked }
        guard let path = content.path(cultivator.path), isUnlocked(path) else { throw MetaError.pathLocked }
        guard insight >= cost else { throw MetaError.notEnoughInsight }
        insight -= cost
        ownedCultivators = (ownedCultivators ?? []).union([id])
        // A Skin already owned, won from a Fate Lot before they joined, is worn at once (GDD 14af).
        if let waiting = content.skins(cultivator: id).first(where: owns) { try? equip(skin: waiting.id, content: content) }
    }

    /// Owned Cultivators of a Sect, its Disciple first.
    public func ownedCultivators(path: String, content: ContentLibrary) -> [CultivatorDefinition] {
        content.cultivators(path: path).filter(owns)
    }

    /// Remembers the Cultivator a Run was begun with, so their Sect shows them next time.
    public mutating func choose(cultivator id: String, content: ContentLibrary) throws {
        guard let cultivator = content.cultivator(id) else { throw MetaError.unknownCultivator }
        guard owns(cultivator) else { throw MetaError.notOwned }
        guard let path = content.path(cultivator.path), isUnlocked(path) else { throw MetaError.pathLocked }
        var last = lastCultivators ?? [:]
        last[cultivator.path] = cultivator.isDisciple ? nil : id
        lastCultivators = last.isEmpty ? nil : last
    }

    /// The Cultivator a Sect shows: the last one played if still owned, else its Disciple.
    public func lastCultivator(path: String, content: ContentLibrary) -> CultivatorDefinition? {
        if let id = lastCultivators?[path], let c = content.cultivator(id), c.path == path, owns(c) { return c }
        return content.cultivators(path: path).first(where: \.isDisciple)
    }

    /// The character sheet to draw a Sect's Cultivator with outside a Run: the last one played,
    /// in their equipped Skin.
    public func cultivatorSprite(path: String, content: ContentLibrary) -> String {
        guard let cultivator = lastCultivator(path: path, content: content) else { return SpriteSheet.cultivatorID(path: path) }
        return sprite(cultivator, content: content)
    }

    // MARK: Skins (GDD 14y)

    public func owns(_ skin: SkinDefinition) -> Bool { (skinsOwned ?? []).contains(skin.id) }

    /// Buys a Skin with Immortal Jade in the Wardrobe (GDD 14ad, M49b). Any Skin can be bought, even for a Cultivator not
    /// owned yet; it is equipped at once, or when that Cultivator is bought.
    public mutating func buy(skin id: String, content: ContentLibrary) throws {
        guard let skin = content.skin(id) else { throw MetaError.unknownSkin }
        guard !owns(skin) else { throw MetaError.alreadyUnlocked }
        guard !isLocked(skin, content: content) else { throw MetaError.notOwned }
        guard jade >= skin.price else { throw MetaError.notEnoughJade }
        jade -= skin.price
        skinsOwned = (skinsOwned ?? []).union([id])
        try? equip(skin: id, content: content)
    }

    /// Whether a Skin cannot be bought yet because its Cultivator is not owned (GDD 14af). A Skin
    /// already owned, such as one won from a Fate Lot, is never locked.
    public func isLocked(_ skin: SkinDefinition, content: ContentLibrary) -> Bool {
        guard !owns(skin) else { return false }
        return !(content.cultivator(skin.cultivator).map(owns) ?? false)
    }

    /// Equips an owned Skin on its Cultivator, who must be owned.
    public mutating func equip(skin id: String, content: ContentLibrary) throws {
        guard let skin = content.skin(id) else { throw MetaError.unknownSkin }
        guard owns(skin), let cultivator = content.cultivator(skin.cultivator), owns(cultivator) else { throw MetaError.notOwned }
        var equipped = skinsEquipped ?? [:]
        equipped[cultivator.id] = id
        skinsEquipped = equipped
    }

    /// Puts a Cultivator back in their own look.
    public mutating func unequipSkin(cultivator id: String) {
        var equipped = skinsEquipped ?? [:]
        equipped[id] = nil
        skinsEquipped = equipped.isEmpty ? nil : equipped
    }

    /// The Skin a Cultivator wears, if it is still owned and theirs; nil means their own look.
    public func activeSkin(cultivator: CultivatorDefinition, content: ContentLibrary) -> SkinDefinition? {
        guard owns(cultivator), let id = skinsEquipped?[cultivator.id], let skin = content.skin(id),
              skin.cultivator == cultivator.id, owns(skin) else { return nil }
        return skin
    }

    /// The character sheet a Cultivator is drawn with: their equipped Skin's, else their own.
    public func sprite(_ cultivator: CultivatorDefinition, content: ContentLibrary) -> String {
        activeSkin(cultivator: cultivator, content: content)?.sprite ?? cultivator.sprite
    }

    /// The Random Sect pick's Cultivator: one owned Cultivator of `path`, chosen from the new
    /// Run's seed on its own generator, so the Run itself is unchanged.
    public func randomCultivator(path: String, seed: UInt64, content: ContentLibrary) -> CultivatorDefinition? {
        let owned = ownedCultivators(path: path, content: content)
        guard !owned.isEmpty else { return nil }
        var generator = SeededGenerator(seed: seed ^ 0x4355_4C54_4956_4154)
        return owned[Int(generator.next() % UInt64(owned.count))]
    }

    private mutating func earn(_ amount: Int) {
        insight += amount
        totalInsightEarned += amount
    }
}

/// `meta.json`: versioned like `run.json` (GDD section 13).
public struct MetaSave: Codable {
    public var schemaVersion: Int
    public var meta: MetaProgress

    public static func encode(_ meta: MetaProgress) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(MetaSave(schemaVersion: GameCore.saveSchemaVersion, meta: meta))
    }

    public static func decode(_ data: Data) throws -> MetaProgress {
        let save = try JSONDecoder().decode(MetaSave.self, from: data)
        guard save.schemaVersion == GameCore.saveSchemaVersion else {
            throw RunSave.SaveError.unsupportedVersion(save.schemaVersion)
        }
        var meta = save.meta
        // Before M34 the named looks were Skins (GDD 14y): each one bought is now an owned
        // Cultivator with the same id, and the equipped one is the Sect's last Cultivator.
        if meta.ownedCultivators == nil && meta.lastCultivators == nil,
           let old = try? JSONDecoder().decode(SkinSave.self, from: data).meta {
            meta.ownedCultivators = old.ownedSkins
            meta.lastCultivators = old.equippedSkins
        }
        return meta
    }

    /// The Skin fields of a `meta.json` from before M34.
    private struct SkinSave: Decodable {
        struct Skins: Decodable { var ownedSkins: Set<String>?; var equippedSkins: [String: String]? }
        var meta: Skins
    }
}

/// Something a player's action did in a Run that counts beyond it, for `MetaProgress.apply`.
public enum RunEvent: Hashable, Sendable {
    /// An Item bought from the shop or the Treasure Pavilion.
    case bought(itemID: String)
    /// An Item gained without buying it (Hermit's Gift, Ancient Tomb).
    case found(itemID: String)
    /// A Recipe crafted.
    case refined(RefinementEvent)
    /// A Recipe learned at a Sect Library without crafting it.
    case revealed(recipeID: String)
    /// A Rival beaten, by their Cultivator id (GDD 14z, M43).
    case beatRival(cultivatorID: String)
}

/// What `MetaProgress.apply` earned.
public struct MetaGains: Hashable, Sendable {
    /// Insight for Items discovered, by Item id. Zero for Items seen before.
    public var itemInsight: [String: Int] = [:]
    /// Insight for Recipes crafted for the first time.
    public var recipeInsight = 0
    /// Insight for beating a Rival for the first time (GDD 14z, M43).
    public var rivalInsight = 0

    public init() {}

    public var insight: Int { itemInsight.values.reduce(0, +) + recipeInsight + rivalInsight }
}
