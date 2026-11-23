import Foundation

// All content is JSON in `Content/` (CLAUDE.md). These types mirror those files.

// MARK: Items

/// When an Item's effects fire.
public enum Trigger: String, Codable, Sendable {
    /// Fires each time its cooldown completes.
    case cooldown
    /// Fires once when the battle starts.
    case battleStart
    /// Never fires; only provides bonuses.
    case passive
}

public enum EffectKind: String, Codable, Sendable {
    /// Damage to the front enemy.
    case damage
    /// Damage to every enemy.
    case damageAll
    case heal
    case shield
    /// Burn stacks on the front enemy. Each second a stack deals 1 damage, then one stack fades.
    case burn
    /// Fires every adjacent Item with `tag` immediately and restarts its cooldown.
    case triggerAdjacent
}

public struct EffectDefinition: Codable, Hashable, Sendable {
    public var kind: EffectKind
    public var amount: Double?
    public var tag: Tag?
    public var oncePerBattle: Bool?

    public init(kind: EffectKind, amount: Double? = nil, tag: Tag? = nil, oncePerBattle: Bool? = nil) {
        self.kind = kind
        self.amount = amount
        self.tag = tag
        self.oncePerBattle = oncePerBattle
    }
}

/// What a bonus changes.
public enum BonusStat: String, Codable, Sendable, CaseIterable {
    /// Flat damage added to damage and damageAll effects.
    case damage
    /// Flat amount added to shield effects.
    case shield
    /// Flat amount added to heal effects.
    case heal
    /// Flat stacks added to burn effects.
    case burn
    /// Percent added to every effect amount.
    case power
    /// Percent faster cooldown.
    case speed
    /// Flat Cultivator maximum health.
    case maxHealth
    /// Extra Spirit Stones after each won Round.
    case income
}

public struct Bonus: Codable, Hashable, Sendable {
    public var stat: BonusStat
    public var amount: Double

    public init(stat: BonusStat, amount: Double) {
        self.stat = stat
        self.amount = amount
    }
}

/// The one relationship a synergy or aura references (GDD section 3).
public enum Relation: String, Codable, Sendable {
    case adjacent, sameRow, sameColumn
    /// The Item itself covers a corner of the unlocked Backpack. Takes no tag.
    case corner
}

/// A bonus the Item gives itself when other Items match `tag` in `relation`.
public struct Synergy: Codable, Hashable, Sendable {
    public var relation: Relation
    public var tag: Tag?
    public var bonus: Bonus
    /// If true the bonus applies once per matching Item; otherwise once if any match.
    public var perMatch: Bool?
}

/// A bonus the Item gives to other Items that match `tag` in `relation`.
public struct Aura: Codable, Hashable, Sendable {
    public var relation: Relation
    public var tag: Tag
    public var bonus: Bonus
}

public struct ItemDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var flavor: String
    public var element: Element
    public var type: ItemType
    public var footprint: [Cell]
    /// Tier 1 price. Defaults to `BalanceConfig.basePrice`.
    public var price: Int?
    public var trigger: Trigger
    /// Seconds. Required when `trigger` is `cooldown`.
    public var cooldown: Double?
    /// Removed from the Backpack after the battle in which it fired.
    public var consumable: Bool?
    public var effects: [EffectDefinition]
    /// Bonuses the Item always gives itself (or the Cultivator, for maxHealth and income).
    public var bonuses: [Bonus]?
    public var synergies: [Synergy]?
    public var auras: [Aura]?
    /// Paths whose shop offers this Item. Nil means every Path (neutral).
    public var paths: [String]?
    /// Insight needed to unlock the Item. Nil means it is available from the start.
    public var unlockCost: Int?
    /// An evolved Item: made only by a Recipe, never offered in the shop or unlocked.
    public var evolved: Bool?

    public var isEvolved: Bool { evolved ?? false }

    public func has(_ tag: Tag) -> Bool {
        switch tag {
        case .element(let e): return element == e
        case .type(let t): return type == t
        }
    }

    public var tags: [Tag] { [.element(element), .type(type)] }
}

// MARK: Recipes

/// Two specific, different Items that Refine into an evolved Item when they sit adjacent
/// in the Backpack (GDD section 5).
public struct RecipeDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    /// Exactly two different, non-evolved Item ids.
    public var ingredients: [String]
    /// The evolved Item id.
    public var result: String

    public init(id: String, ingredients: [String], result: String) {
        self.id = id
        self.ingredients = ingredients
        self.result = result
    }
}

// MARK: Enemies

public enum EnemyAbilityKind: String, Codable, Sendable {
    case attack, heal, shield
}

public struct EnemyAbility: Codable, Hashable, Sendable {
    public var kind: EnemyAbilityKind
    public var amount: Double
    public var cooldown: Double
    /// Damage the enemy takes each time this fires (Demons).
    public var selfDamage: Double?
}

/// Hits at or above `threshold` reflect `percent` of their damage back at the Cultivator.
public struct Reflect: Codable, Hashable, Sendable {
    public var threshold: Int
    public var percent: Double
}

public struct EnemyDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var family: String
    public var flavor: String
    public var health: Double
    /// Flat reduction to every hit, minimum 1 damage.
    public var armor: Int?
    /// Bosses ignore Round scaling.
    public var boss: Bool?
    /// The Boss's named mechanic, shown to the player.
    public var mechanic: String?
    public var abilities: [EnemyAbility]
    /// Attack damage rises by this percent per second of battle.
    public var enragePercentPerSecond: Double?
    public var reflect: Reflect?
}

public struct RoundEncounters: Codable, Hashable, Sendable {
    public var round: Int
    /// Possible enemy groups for this Round. One is picked with the Run's generator.
    public var groups: [[String]]
}

// MARK: Boons and Paths

public enum BoonModifierKind: String, Codable, Sendable {
    case maxHealth, linePercent, clusterPercent, scrollRange, headStart, patternBonus, typePower, typeSpeed, typeDamage, freeRerolls, income, startShield
}

public struct BoonModifier: Codable, Hashable, Sendable {
    public var kind: BoonModifierKind
    public var amount: Double
    public var type: ItemType?
    /// For `patternBonus`: the pattern whose bonus grows by `amount` percent.
    public var pattern: PatternKind?
}

public struct BoonDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var text: String
    /// Nil means any Path.
    public var path: String?
    public var modifiers: [BoonModifier]
}

/// A Formation Path Flag pattern and its fixed bonus (GDD section 14f). `amount` means:
/// diagonal, speed percent for every Item; ring, power percent for the enclosed Item;
/// mirror, shield at the start of each battle.
public struct PatternDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String { kind.rawValue }
    public var kind: PatternKind
    public var name: String
    public var text: String
    public var amount: Double
    /// Flags needed (diagonal and mirror).
    public var minFlags: Int?

    public init(kind: PatternKind, name: String, text: String, amount: Double, minFlags: Int? = nil) {
        self.kind = kind; self.name = name; self.text = text; self.amount = amount; self.minFlags = minFlags
    }
}

/// The one grid rule a Path changes (GDD section 6).
public enum GridRule: String, Codable, Sendable {
    /// Sword: Items side by side in a row or column that share a tag form a Line.
    case lines
    /// Alchemy: connected Items that all share one tag form a Cluster, and Pills set off
    /// connected Pills.
    case clusters
    /// Mage: Scrolls reach distant Items, and firing order runs from the top-left.
    case range
    /// Formation: Flag arrangements grant fixed bonuses.
    case patterns
}

public struct PathDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var boostedType: ItemType
    public var rule: String
    public var gridRule: GridRule
    /// Total Bosses defeated, across all Runs, needed to unlock the Path.
    public var unlockAfterBosses: Int
    /// False for Paths not built yet in this version.
    public var playable: Bool
}

/// A cosmetic Backpack theme. Colors are hex strings (RRGGBB). Changes looks only, never power.
public struct CosmeticDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var background: String
    public var panel: String
    public var cell: String
    public var accent: String
    /// Owned from the start.
    public var starting: Bool
}

// MARK: Balance

public struct TierOdds: Codable, Hashable, Sendable {
    public var fromRound: Int
    /// Weight for Tier 1, Tier 2, ...
    public var weights: [Int]
}

public struct BalanceConfig: Codable, Hashable, Sendable {
    public var backpackColumns: Int
    public var backpackRows: Int
    public var startingCells: [Cell]
    /// Cells unlocked at each Breakthrough, in order.
    public var breakthroughUnlocks: [[Cell]]
    public var rounds: Int
    public var breakthroughRounds: [Int]
    public var baseMaxHealth: Int
    public var winHealPercent: Double
    public var startingSpiritStones: Int
    public var incomeBase: Int
    public var incomePerRound: Int
    public var shopSize: Int
    public var freeRerollsPerRound: Int
    public var basePrice: Int
    /// Price multiplier for Tier 1, 2, 3.
    public var tierPriceMultipliers: [Int]
    /// Effect and bonus multiplier for Tier 1, 2, 3.
    public var tierPowerMultipliers: [Double]
    public var tierOdds: [TierOdds]
    public var pathTypePowerPercent: Double
    public var pathTypeSpeedPercent: Double
    /// Sword Path: power percent per other Item in the same Line.
    public var linePercent: Double
    /// Alchemy Path: power percent per other Item in the same Cluster.
    public var clusterPercent: Double
    /// Alchemy Path: a Pill set off by a connected Pill fires at this percent of its power.
    public var chainEchoPercent: Double
    /// Mage Path: steps a Scroll's "adjacent" rules reach (1 is plain adjacency).
    public var scrollRange: Int
    /// Mage Path: percent of its cooldown an Item in the top-left unlocked corner starts with.
    public var headStartPercent: Double
    /// Mage Path: head start lost per step away from that corner.
    public var headStartFalloffPercent: Double
    /// Bonuses on a countered Item are multiplied by this.
    public var counteredBonusFactor: Double
    public var maxSpeedPercent: Double
    public var pressureStartSeconds: Int
    /// Tribulation Pressure damage at second n past the start is n times this.
    public var pressureDamagePerSecond: Double
    public var maxBattleSeconds: Int
    public var enemyHealthPerRound: Double
    public var enemyDamagePerRound: Double
    /// Insight paid at the end of a Run (GDD section 10).
    public var insightPerRoundCleared: Int
    public var insightPerBoss: Int
    public var insightForVictory: Int
    /// Insight for the first time an Item is bought.
    public var insightPerDiscovery: Int
    /// Insight for the first time a Recipe is crafted.
    public var insightPerRecipe: Int
    /// Daily Check-In Insight for days 1 to 6. Day 7 gives a cosmetic.
    public var checkInInsight: [Int]
    /// Day 7 Insight once every cosmetic is owned.
    public var checkInFallbackInsight: Int
    /// Rounds after the last one (GDD section 2).
    public var endless: EndlessConfig
    /// Storage Ring slots (GDD section 3). Optional so older content still loads.
    public var storageRingSlots: Int?
}

/// Endless: the Rounds after Boss 3 (GDD section 2 and 14g).
public struct EndlessConfig: Codable, Hashable, Sendable {
    /// Ordinary Endless Rounds draw a group from these Rounds' encounters.
    public var encounterRounds: [Int]
    /// An Endless Boss every this many Rounds after the last Round.
    public var bossEvery: Int
    /// Endless Bosses in order; the list repeats.
    public var bosses: [String]
    /// Past the last Round, enemy scaling grows this many times faster per Round.
    public var scalingMultiplier: Double
    /// Percent of the Insight earned in Endless that a defeat or abandon keeps. Cash Out keeps all.
    public var defeatKeepsPercent: Int
}

// MARK: Library

public enum ContentError: Error, CustomStringConvertible {
    case missingFile(String)
    case invalid([String])

    public var description: String {
        switch self {
        case .missingFile(let name): return "Missing content file \(name)"
        case .invalid(let problems): return "Invalid content:\n" + problems.joined(separator: "\n")
        }
    }
}

/// Every piece of content, loaded from the JSON files in `Content/`.
public struct ContentLibrary: Sendable {
    public let items: [ItemDefinition]
    public let recipes: [RecipeDefinition]
    public let enemies: [EnemyDefinition]
    public let encounters: [RoundEncounters]
    public let boons: [BoonDefinition]
    public let paths: [PathDefinition]
    public let cosmetics: [CosmeticDefinition]
    public let patterns: [PatternDefinition]
    public let balance: BalanceConfig

    private let itemsByID: [String: ItemDefinition]
    private let enemiesByID: [String: EnemyDefinition]

    public init(items: [ItemDefinition], enemies: [EnemyDefinition], encounters: [RoundEncounters],
                boons: [BoonDefinition], paths: [PathDefinition], cosmetics: [CosmeticDefinition] = [],
                recipes: [RecipeDefinition] = [], patterns: [PatternDefinition] = [], balance: BalanceConfig) {
        self.items = items
        self.recipes = recipes
        self.patterns = patterns
        self.enemies = enemies
        self.encounters = encounters
        self.boons = boons
        self.paths = paths
        self.cosmetics = cosmetics
        self.balance = balance
        self.itemsByID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        self.enemiesByID = Dictionary(enemies.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    public func item(_ id: String) -> ItemDefinition? { itemsByID[id] }
    public func enemy(_ id: String) -> EnemyDefinition? { enemiesByID[id] }
    public func path(_ id: String) -> PathDefinition? { paths.first { $0.id == id } }
    public func boon(_ id: String) -> BoonDefinition? { boons.first { $0.id == id } }
    public func cosmetic(_ id: String) -> CosmeticDefinition? { cosmetics.first { $0.id == id } }
    public func recipe(_ id: String) -> RecipeDefinition? { recipes.first { $0.id == id } }
    public func pattern(_ kind: PatternKind) -> PatternDefinition? { patterns.first { $0.kind == kind } }

    /// Items the shop can ever offer: every Item that is not evolved.
    public var shopItems: [ItemDefinition] { items.filter { !$0.isEvolved } }

    /// Items available before any unlocks.
    public var startingItemIDs: Set<String> { Set(shopItems.filter { $0.unlockCost == nil }.map(\.id)) }

    /// Recipes that use the Item as an ingredient.
    public func recipes(using itemID: String) -> [RecipeDefinition] {
        recipes.filter { $0.ingredients.contains(itemID) }
    }

    /// The Recipe that makes an evolved Item, if any.
    public func recipe(making itemID: String) -> RecipeDefinition? { recipes.first { $0.result == itemID } }

    public func price(of itemID: String, tier: Int) -> Int {
        let base = item(itemID)?.price ?? balance.basePrice
        return base * balance.tierPriceMultipliers[max(0, min(tier, balance.tierPriceMultipliers.count) - 1)]
    }

    public func sellValue(of itemID: String, tier: Int) -> Int { price(of: itemID, tier: tier) / 2 }

    public func powerMultiplier(tier: Int) -> Double {
        balance.tierPowerMultipliers[max(0, min(tier, balance.tierPowerMultipliers.count) - 1)]
    }

    public static let maxTier = 3

    // MARK: Rounds

    /// True for Rounds after the last one.
    public func isEndless(round: Int) -> Bool { round > balance.rounds }

    /// The Endless Boss fought this Round, or nil if it is not an Endless Boss Round.
    public func endlessBoss(round: Int) -> String? {
        let past = round - balance.rounds
        let e = balance.endless
        guard past > 0, e.bossEvery > 0, past % e.bossEvery == 0, !e.bosses.isEmpty else { return nil }
        return e.bosses[(past / e.bossEvery - 1) % e.bosses.count]
    }

    /// The enemy groups one of which is fought this Round.
    public func encounterGroups(round: Int) -> [[String]] {
        if let boss = endlessBoss(round: round) { return [[boss]] }
        let rounds = isEndless(round: round) ? balance.endless.encounterRounds : [round]
        let groups = encounters.filter { rounds.contains($0.round) }.flatMap(\.groups)
        return groups.isEmpty ? [[]] : groups
    }

    /// Rounds of enemy scaling applied in this Round: one per Round after the first, and
    /// `scalingMultiplier` per Round in Endless.
    public func scalingSteps(round: Int) -> Double {
        let last = balance.rounds
        guard round > last else { return Double(max(0, round - 1)) }
        return Double(last - 1) + balance.endless.scalingMultiplier * Double(round - last)
    }

    /// Health and damage multipliers for an enemy in this Round. Bosses ignore scaling up to
    /// the last Round, then grow at the same rate as every other enemy.
    public func enemyScale(boss: Bool, round: Int) -> (health: Double, damage: Double) {
        let b = balance
        func scale(_ rate: Double, _ round: Int) -> Double { 1 + rate * scalingSteps(round: round) }
        guard boss else { return (scale(b.enemyHealthPerRound, round), scale(b.enemyDamagePerRound, round)) }
        guard isEndless(round: round) else { return (1, 1) }
        return (scale(b.enemyHealthPerRound, round) / scale(b.enemyHealthPerRound, b.rounds),
                scale(b.enemyDamagePerRound, round) / scale(b.enemyDamagePerRound, b.rounds))
    }

    // MARK: Loading

    /// Loads `items.json`, `recipes.json`, `enemies.json`, `encounters.json`, `boons.json`,
    /// `paths.json`, `cosmetics.json` and `balance.json` from a directory, then validates them.
    public static func load(from directory: URL) throws -> ContentLibrary {
        func decode<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
            let url = directory.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: url) else { throw ContentError.missingFile(name) }
            return try JSONDecoder().decode(T.self, from: data)
        }
        let library = ContentLibrary(
            items: try decode("items.json", as: [ItemDefinition].self),
            enemies: try decode("enemies.json", as: [EnemyDefinition].self),
            encounters: try decode("encounters.json", as: [RoundEncounters].self),
            boons: try decode("boons.json", as: [BoonDefinition].self),
            paths: try decode("paths.json", as: [PathDefinition].self),
            cosmetics: try decode("cosmetics.json", as: [CosmeticDefinition].self),
            recipes: try decode("recipes.json", as: [RecipeDefinition].self),
            patterns: try decode("patterns.json", as: [PatternDefinition].self),
            balance: try decode("balance.json", as: BalanceConfig.self))
        let problems = library.validate()
        if !problems.isEmpty { throw ContentError.invalid(problems) }
        return library
    }

    /// Returns every problem found. Empty means the content is valid.
    public func validate() -> [String] {
        var problems: [String] = []
        if Set(items.map(\.id)).count != items.count { problems.append("Duplicate Item ids") }
        if Set(enemies.map(\.id)).count != enemies.count { problems.append("Duplicate enemy ids") }
        if Set(boons.map(\.id)).count != boons.count { problems.append("Duplicate Boon ids") }
        let pathIDs = Set(paths.map(\.id))

        for item in items {
            if !Footprint.isValid(item.footprint) { problems.append("\(item.id): invalid footprint") }
            if item.trigger == .cooldown && (item.cooldown ?? 0) <= 0 {
                problems.append("\(item.id): cooldown trigger needs a positive cooldown")
            }
            if item.trigger == .passive && !item.effects.isEmpty {
                problems.append("\(item.id): passive Items have no effects")
            }
            if item.trigger != .passive && item.effects.isEmpty {
                problems.append("\(item.id): needs at least one effect")
            }
            for effect in item.effects {
                if effect.kind == .triggerAdjacent {
                    if effect.tag == nil { problems.append("\(item.id): triggerAdjacent needs a tag") }
                } else if (effect.amount ?? 0) <= 0 {
                    problems.append("\(item.id): \(effect.kind) needs a positive amount")
                }
            }
            for synergy in item.synergies ?? [] {
                if synergy.relation == .corner, synergy.tag != nil {
                    problems.append("\(item.id): corner synergy takes no tag")
                }
                if synergy.relation != .corner, synergy.tag == nil {
                    problems.append("\(item.id): synergy needs exactly one tag")
                }
            }
            for path in item.paths ?? [] where !pathIDs.contains(path) {
                problems.append("\(item.id): unknown Path \(path)")
            }
        }

        if Set(recipes.map(\.id)).count != recipes.count { problems.append("Duplicate Recipe ids") }
        var pairs: Set<Set<String>> = []
        for recipe in recipes {
            let ids = recipe.ingredients
            if ids.count != 2 || Set(ids).count != 2 {
                problems.append("\(recipe.id): needs two different ingredients")
            } else if !pairs.insert(Set(ids)).inserted {
                problems.append("\(recipe.id): another Recipe uses the same ingredients")
            }
            for id in ids {
                guard let ingredient = item(id) else { problems.append("\(recipe.id): unknown ingredient \(id)"); continue }
                // No Recipe chaining at launch (GDD section 5).
                if ingredient.isEvolved { problems.append("\(recipe.id): evolved Item \(id) cannot be an ingredient") }
            }
            if let result = item(recipe.result) {
                if !result.isEvolved { problems.append("\(recipe.id): result \(recipe.result) must be evolved") }
            } else {
                problems.append("\(recipe.id): unknown result \(recipe.result)")
            }
        }
        for item in items where item.isEvolved {
            if recipes.filter({ $0.result == item.id }).count != 1 {
                problems.append("\(item.id): evolved Items need exactly one Recipe")
            }
            if item.unlockCost != nil { problems.append("\(item.id): evolved Items are not unlocked with Insight") }
        }

        for enemy in enemies {
            if enemy.health <= 0 { problems.append("\(enemy.id): health must be positive") }
            if enemy.abilities.isEmpty { problems.append("\(enemy.id): needs an ability") }
            if enemy.abilities.contains(where: { $0.cooldown <= 0 }) { problems.append("\(enemy.id): bad cooldown") }
        }

        let roundsCovered = Set(encounters.map(\.round))
        for round in 1...balance.rounds where !roundsCovered.contains(round) {
            problems.append("No encounters for Round \(round)")
        }
        let endless = balance.endless
        if endless.bossEvery < 1 { problems.append("Endless: bossEvery must be at least 1") }
        if endless.bosses.isEmpty { problems.append("Endless: needs at least one Boss") }
        for id in endless.bosses where enemy(id)?.boss != true {
            problems.append("Endless: \(id) is not a Boss")
        }
        if endless.encounterRounds.isEmpty { problems.append("Endless: needs encounter Rounds") }
        for round in endless.encounterRounds where !roundsCovered.contains(round) {
            problems.append("Endless: no encounters for Round \(round)")
        }
        for entry in encounters {
            if entry.groups.isEmpty { problems.append("Round \(entry.round): no groups") }
            for group in entry.groups {
                if group.isEmpty { problems.append("Round \(entry.round): empty group") }
                for id in group where enemy(id) == nil {
                    problems.append("Round \(entry.round): unknown enemy \(id)")
                }
            }
        }

        if Set(patterns.map(\.kind)).count != patterns.count { problems.append("Duplicate pattern kinds") }
        if paths.contains(where: { $0.gridRule == .patterns && $0.playable }) && patterns.count != PatternKind.allCases.count {
            problems.append("patterns.json needs every pattern kind")
        }
        for boon in boons {
            if let path = boon.path, !pathIDs.contains(path) { problems.append("\(boon.id): unknown Path \(path)") }
            for m in boon.modifiers where [.typePower, .typeSpeed, .typeDamage].contains(m.kind) && m.type == nil {
                problems.append("\(boon.id): \(m.kind) needs a type")
            }
            for m in boon.modifiers where m.kind == .patternBonus && m.pattern == nil {
                problems.append("\(boon.id): patternBonus needs a pattern")
            }
        }

        let b = balance
        if b.tierPriceMultipliers.count < Self.maxTier || b.tierPowerMultipliers.count < Self.maxTier {
            problems.append("balance: need a multiplier for each Tier")
        }
        if b.breakthroughUnlocks.count < b.breakthroughRounds.count {
            problems.append("balance: need unlock cells for each Breakthrough")
        }
        if b.tierOdds.isEmpty || b.tierOdds.contains(where: { $0.weights.reduce(0, +) <= 0 }) {
            problems.append("balance: tier odds need positive weights")
        }
        if b.checkInInsight.count != 6 { problems.append("balance: checkInInsight needs 6 days") }
        if items.contains(where: { ($0.unlockCost ?? 1) <= 0 }) { problems.append("unlockCost must be positive") }
        if startingItemIDs.count < b.shopSize { problems.append("Fewer starting Items than shop slots") }
        if !cosmetics.isEmpty && !cosmetics.contains(where: \.starting) { problems.append("No starting cosmetic") }
        if Set(cosmetics.map(\.id)).count != cosmetics.count { problems.append("Duplicate cosmetic ids") }
        let hex = Set("0123456789abcdefABCDEF")
        for c in cosmetics {
            for value in [c.background, c.panel, c.cell, c.accent] where value.count != 6 || !value.allSatisfy(hex.contains) {
                problems.append("\(c.id): bad color \(value)")
            }
        }
        let allCells = b.startingCells + b.breakthroughUnlocks.flatMap { $0 }
        if allCells.contains(where: { $0.column < 0 || $0.row < 0 || $0.column >= b.backpackColumns || $0.row >= b.backpackRows }) {
            problems.append("balance: unlocked cell outside the Backpack")
        }
        return problems
    }
}
