#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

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

public enum EffectKind: String, Codable, Sendable, CaseIterable {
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
    /// Poison stacks on the front enemy. They never fade; each second they deal a part of their
    /// stacks as damage, through armor and shields (GDD 14p).
    case poison
    /// Pauses the front enemy's cooldowns for `amount` tenths of a second (GDD 14p).
    case stun
    /// Chill stacks on the front enemy: each slows its cooldowns. One stack fades each second.
    case chill
    /// Weaken stacks on the front enemy: each lowers its damage. One stack fades each second.
    case weaken
}

/// A Cultivator stat that Item numbers are written as multiples of (GDD 14v, ADR 0008).
public enum CultivatorStat: String, Codable, Sendable {
    case qi, defense, maxHealth

    public var displayName: String {
        switch self {
        case .qi: return "Qi"
        case .defense: return "Defense"
        case .maxHealth: return "max health"
        }
    }
}

extension EffectKind {
    /// The stat this kind's amount is a multiple of. Statuses and triggers keep flat amounts.
    public var scalingStat: CultivatorStat? {
        switch self {
        case .damage, .damageAll: return .qi
        case .shield: return .defense
        case .heal: return .maxHealth
        case .burn, .triggerAdjacent, .poison, .stun, .chill, .weaken: return nil
        }
    }
}

extension BonusStat {
    /// The stat this bonus's amount is a multiple of, like the effects it adds to.
    public var scalingStat: CultivatorStat? {
        switch self {
        case .damage: return .qi
        case .shield: return .defense
        case .heal: return .maxHealth
        case .burn, .power, .speed, .maxHealth, .income: return nil
        }
    }
}

/// When a conditional effect applies (GDD 14v).
public enum EffectCondition: String, Codable, Sendable {
    /// Only if this firing's damage hit an enemy.
    case onHit
    /// Only while the Cultivator is under half health.
    case belowHalf
}

public struct EffectDefinition: Codable, Hashable, Sendable {
    public var kind: EffectKind
    /// A multiple of the kind's `scalingStat` (damage 0.6 is 0.6x Qi), or a flat amount for
    /// Statuses.
    public var amount: Double?
    public var tag: Tag?
    /// Shorthand for `timesPerBattle: 1`.
    public var oncePerBattle: Bool?
    /// Fires at most this many times in one battle (GDD 14z, M40).
    public var timesPerBattle: Int?
    public var condition: EffectCondition?
    /// Applies only on every Nth firing of the Item.
    public var every: Int?
    /// Overrides the Item's trigger for this effect. Only `battleStart` on a cooldown Item is
    /// allowed: the effect fires once when the battle starts, and not on the cooldown (GDD 14z, M40).
    public var trigger: Trigger?

    public init(kind: EffectKind, amount: Double? = nil, tag: Tag? = nil, oncePerBattle: Bool? = nil,
                timesPerBattle: Int? = nil, condition: EffectCondition? = nil, every: Int? = nil,
                trigger: Trigger? = nil) {
        self.kind = kind
        self.amount = amount
        self.tag = tag
        self.oncePerBattle = oncePerBattle
        self.timesPerBattle = timesPerBattle
        self.condition = condition
        self.every = every
        self.trigger = trigger
    }

    /// How many times it may fire in one battle; nil for no limit.
    public var limit: Int? { timesPerBattle ?? ((oncePerBattle ?? false) ? 1 : nil) }
}

/// What a bonus changes.
public enum BonusStat: String, Codable, Sendable, CaseIterable {
    /// Added to damage and damageAll effects, as a multiple of Qi.
    case damage
    /// Added to shield effects, as a multiple of Defense.
    case shield
    /// Added to heal effects, as a multiple of maximum health.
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

/// The shared animation an Item plays in the arena when it triggers, drawn with the Item's own
/// sprite (CONTEXT.md, GDD 14p). Items of one Type share a default Motion.
public enum Motion: String, Codable, Sendable, CaseIterable {
    /// Swung at the enemy in an arc (swords, sabers, staffs).
    case swing
    /// Driven straight at the enemy and pulled back (spears).
    case thrust
    /// Thrown spinning at the enemy (daggers, needles).
    case `throw`
    /// Leaps at the enemy (Beasts).
    case pounce
    /// Swallowed by the Cultivator (Pills).
    case quaff
    /// Unrolled above the Cultivator, then sends its power out (Scrolls).
    case unfurl
    /// Raised and waved above the Cultivator (Flags).
    case wave
    /// Rung or struck beside the Cultivator, sending out rings (bells, gongs).
    case ring
    /// Glows above the Cultivator (Charms).
    case glow

    /// The Motion an Item of this Type plays unless it names its own.
    public static func standard(for type: ItemType) -> Motion {
        switch type {
        case .weapon: return .swing
        case .beast: return .pounce
        case .pill: return .quaff
        case .scroll: return .unfurl
        case .flag: return .wave
        case .charm: return .glow
        }
    }

    /// Whether the Item itself travels to the enemy, rather than acting beside the Cultivator.
    public var travels: Bool { [.swing, .thrust, .throw, .pounce].contains(self) }
}

public struct ItemDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var flavor: String
    public var element: Element
    public var type: ItemType
    public var footprint: [Cell]
    /// The Item's fixed Tier, 1 (Mortal) to 6 (Immortal) (GDD 14k, ADR 0006). Base Items are
    /// Tier 1 to 3; an Evolved Item is above both ingredients and one or two above its Vessel.
    public var tier: Int
    /// Price override. Defaults to the Tier's price in `BalanceConfig.tierPrices`.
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
    /// Sects whose shop offers this Item. Nil means every Sect (neutral).
    public var paths: [String]?
    /// Insight needed to unlock the Item. Nil means it is available from the start.
    public var unlockCost: Int?
    /// An Evolved Item: made only by a Recipe, never offered in the ordinary shop or unlocked.
    public var evolved: Bool?
    /// The animation it plays when it triggers. Nil means its Type's standard Motion.
    public var motion: Motion?

    public init(id: String, name: String, flavor: String, element: Element, type: ItemType, footprint: [Cell],
                tier: Int = 1, price: Int? = nil, trigger: Trigger, cooldown: Double? = nil, consumable: Bool? = nil,
                effects: [EffectDefinition], bonuses: [Bonus]? = nil, synergies: [Synergy]? = nil, auras: [Aura]? = nil,
                paths: [String]? = nil, unlockCost: Int? = nil, evolved: Bool? = nil, motion: Motion? = nil) {
        self.id = id; self.name = name; self.flavor = flavor; self.element = element; self.type = type
        self.footprint = footprint; self.tier = tier; self.price = price; self.trigger = trigger
        self.cooldown = cooldown; self.consumable = consumable; self.effects = effects; self.bonuses = bonuses
        self.synergies = synergies; self.auras = auras; self.paths = paths; self.unlockCost = unlockCost
        self.evolved = evolved
        self.motion = motion
    }

    public var isEvolved: Bool { evolved ?? false }

    /// The Motion it plays: its own, or its Type's standard one.
    public var resolvedMotion: Motion { motion ?? .standard(for: type) }

    public func has(_ tag: Tag) -> Bool {
        switch tag {
        case .element(let e): return element == e
        case .type(let t): return type == t
        }
    }

    public var tags: [Tag] { [.element(element), .type(type)] }
}

// MARK: Recipes

/// A Vessel and a Reagent, two different Items or two copies of one, that Refine into an
/// Evolved Item when they sit adjacent in the Backpack (GDD section 5 and 14v, ADR 0008). The
/// result takes the Vessel's place; the Reagent is used up. Recipes chain: an Evolved Item can
/// be the Vessel or Reagent of a further Recipe.
public struct RecipeDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var vessel: String
    public var reagent: String
    /// The Evolved Item id.
    public var result: String

    public init(id: String, vessel: String, reagent: String, result: String) {
        self.id = id
        self.vessel = vessel
        self.reagent = reagent
        self.result = result
    }

    /// The Vessel, then the Reagent.
    public var ingredients: [String] { [vessel, reagent] }
}

// MARK: Enemies

public enum EnemyAbilityKind: String, Codable, Sendable {
    case attack, heal, shield
    /// Statuses put on the Cultivator (GDD 14p). Stun's amount is in tenths of a second.
    case poison, stun, chill, weaken
}

/// A lasting condition in battle that a badge shows with a count (CONTEXT.md, GDD 14p).
public enum StatusKind: String, Codable, Sendable, CaseIterable {
    case burn, poison, stun, chill, weaken

    /// The Element whose Items mostly apply it.
    public var element: Element? {
        switch self {
        case .burn: return .fire
        case .poison: return .wood
        case .stun: return .lightning
        case .chill: return .water
        case .weaken: return .earth
        }
    }
}

/// How the Statuses of GDD 14p work. All **(tune)**.
public struct StatusBalance: Codable, Hashable, Sendable {
    /// Percent of its stacks poison deals each second.
    public var poisonPercent: Int
    /// Percent slower cooldowns per chill stack, and the most chill can slow.
    public var chillPercentPerStack: Int
    public var chillMaxPercent: Int
    /// Percent less damage per weaken stack, and the most weaken can take off.
    public var weakenPercentPerStack: Int
    public var weakenMaxPercent: Int
    /// Seconds an enemy, or a Cultivator's Item, cannot be stunned again after a stun ends.
    public var stunImmuneSeconds: Double

    public static let standard = StatusBalance(poisonPercent: 50, chillPercentPerStack: 8, chillMaxPercent: 50,
                                               weakenPercentPerStack: 8, weakenMaxPercent: 50, stunImmuneSeconds: 2)

    public init(poisonPercent: Int, chillPercentPerStack: Int, chillMaxPercent: Int,
                weakenPercentPerStack: Int, weakenMaxPercent: Int, stunImmuneSeconds: Double) {
        self.poisonPercent = poisonPercent
        self.chillPercentPerStack = chillPercentPerStack
        self.chillMaxPercent = chillMaxPercent
        self.weakenPercentPerStack = weakenPercentPerStack
        self.weakenMaxPercent = weakenMaxPercent
        self.stunImmuneSeconds = stunImmuneSeconds
    }
}

public struct EnemyAbility: Codable, Hashable, Sendable {
    public var kind: EnemyAbilityKind
    public var amount: Double
    public var cooldown: Double
    /// Damage the enemy takes each time this fires (Demons).
    public var selfDamage: Double?
}

/// Mirror Skin (GDD 14n): each burn the Cultivator applies to this enemy has a `burnPercent`
/// chance to bounce, landing on the Cultivator instead.
public struct Reflect: Codable, Hashable, Sendable {
    public var burnPercent: Int

    public init(burnPercent: Int) { self.burnPercent = burnPercent }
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
    /// A hand-written hint for the Next panel. Takes over from the generated one (GDD 14p).
    public var tip: String?
    /// The character drawn for it, when it borrows another's sprite (an Ascendant Boss).
    public var spriteID: String?
    /// A Sect Disciple who appears as a disciple of a Sect other than the player's, in that
    /// Sect's look and name (GDD 14z, M43). Look and name only: the numbers are the same.
    public var sectLooks: Bool?
    /// How large it is drawn in the arena, next to the Cultivator, who is 1 (GDD 14ag). Look only.
    public var size: Double?
    /// Drawn floating above its shadow.
    public var hovers: Bool?

    public var arenaSize: Double { size ?? 1 }
}

/// A themed stretch of Rounds with its own enemies, Boss and shop weighting (GDD section 2
/// and 14i). Regions fill slots in order; a slot may hold several Regions, and the Run's seed
/// picks one per slot.
public struct RegionDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var flavor: String
    /// Which stretch of the Run it fills: slot 1 is Rounds 1 to 6, and so on.
    public var slot: Int
    /// The enemy families it features, besides its signature enemy and Bosses.
    public var families: [String]
    /// The shop weights Items of this Element up while the Run is in this Region.
    public var favoredElement: Element
    /// An enemy found in no other Region.
    public var signatureEnemy: String
    /// Fought on the Region's last Round.
    public var boss: String
    /// Fought on the Region's last Round in Endless.
    public var endlessBoss: String
    /// Enemy groups for each of the Region's fights before its Boss, fight 1 first (GDD 14k).
    /// The fights fill the Region's Rounds in order, skipping its Fortuitous Encounter. One
    /// group is picked per fight with the Run's generator.
    public var fights: [[[String]]]
    /// Groups for ordinary Rounds of an Endless pass through the Region.
    public var endlessGroups: [[String]]
    /// Its Scene, and the Boss version of it, in `scenes.json` (GDD 14af).
    public var scene: String?
    public var bossScene: String?

    /// Every enemy id it uses.
    public var enemyIDs: Set<String> {
        Set(fights.flatMap { $0.flatMap { $0 } } + endlessGroups.flatMap { $0 } + [boss, endlessBoss])
    }
}

// MARK: Fortuitous Encounters

/// What a Fortuitous Encounter does (GDD 14k). Each kind's options are built by the Run.
public enum EncounterKind: String, Codable, Sendable, CaseIterable {
    /// Hermit's Gift: pick one of `amount` free Base Items.
    case gift
    /// Spirit Spring: a full heal, or `amount` more maximum health for the Run.
    case spring
    /// Ancient Tomb: an optional fight with the Region's signature enemy, its health and damage
    /// at `amount` percent, for an Evolved Item.
    case tomb
    /// Sect Library: learn one undiscovered Recipe, or `amount` Spirit Stones when none is left.
    case library
    /// Gambling Den: stake Spirit Stones on a `winPercent` chance to double them.
    case gamble
}

/// The one Round in each Region with no battle (GDD 14k). Every option is a choice shown
/// with its odds and cost; none hides a penalty.
public struct EncounterDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var flavor: String
    public var kind: EncounterKind
    public var amount: Double?
    /// Gambling Den: the stakes offered.
    public var stakes: [Int]?
    /// Gambling Den: the chance to win, in percent.
    public var winPercent: Int?
    /// Hermit's Gift: percent of maximum health paid to choose from Items one Tier higher
    /// (GDD 14n). Nil means no such option.
    public var healthCostPercent: Int?
    /// Sect Library: health lost to learn two Recipes instead of one (GDD 14n).
    public var healthCost: Int?
    /// Its Scene, in `scenes.json` (GDD 14af).
    public var scene: String?

    public init(id: String, name: String, flavor: String, kind: EncounterKind, amount: Double? = nil,
                stakes: [Int]? = nil, winPercent: Int? = nil, healthCostPercent: Int? = nil, healthCost: Int? = nil,
                scene: String? = nil) {
        self.scene = scene
        self.id = id; self.name = name; self.flavor = flavor; self.kind = kind; self.amount = amount
        self.stakes = stakes; self.winPercent = winPercent
        self.healthCostPercent = healthCostPercent; self.healthCost = healthCost
    }
}

// MARK: Boons and Sects

/// What a Boon or an Innate changes (GDD section 7, 14y).
public enum BoonModifierKind: String, Codable, Sendable {
    case maxHealth, linePercent, clusterPercent, scrollRange, headStart, patternBonus, typePower, typeSpeed, typeDamage, freeRerolls, income, startShield
    /// `amount` percent more power for Items of `element` (GDD 14y).
    case elementPower
    /// Each time one of the Cultivator's Items hits an enemy for damage, an `amount` percent
    /// chance to put `stacks` of `status` on that enemy. Limited to Items of `element` or
    /// `type` when either is set (GDD 14y).
    case hitStatus
    /// Every battle starts with `amount` stacks of `status` on the front enemy (GDD 14y). A
    /// stun's `amount` is in tenths of a second, as for Items.
    case openingStatus
    /// The Run starts with `cells`, all buyable cells, already unlocked. They are free and do
    /// not raise the price of the next bought cell. Innates only, since it acts when the Run
    /// begins (GDD 14y).
    case startCells
}

public struct BoonModifier: Codable, Hashable, Sendable {
    public var kind: BoonModifierKind
    public var amount: Double
    public var type: ItemType?
    /// For `patternBonus`: the pattern whose bonus grows by `amount` percent.
    public var pattern: PatternKind?
    /// For `elementPower`, and to limit `hitStatus`.
    public var element: Element?
    /// For `hitStatus` and `openingStatus`.
    public var status: StatusKind?
    /// For `hitStatus`: stacks put on per success.
    public var stacks: Int?
    /// For `startCells`: the cells unlocked when the Run begins.
    public var cells: [Cell]?

    public init(kind: BoonModifierKind, amount: Double, type: ItemType? = nil, pattern: PatternKind? = nil,
                element: Element? = nil, status: StatusKind? = nil, stacks: Int? = nil, cells: [Cell]? = nil) {
        self.kind = kind; self.amount = amount; self.type = type; self.pattern = pattern
        self.element = element; self.status = status; self.stacks = stacks; self.cells = cells
    }

    /// What is wrong with it, if anything, for content validation.
    public var problems: [String] {
        var p: [String] = []
        if [.typePower, .typeSpeed, .typeDamage].contains(kind) && type == nil { p.append("\(kind) needs a type") }
        if kind == .patternBonus && pattern == nil { p.append("patternBonus needs a pattern") }
        if kind == .elementPower && element == nil { p.append("elementPower needs an element") }
        if kind == .hitStatus {
            if status == nil || (stacks ?? 0) <= 0 { p.append("hitStatus needs a status and positive stacks") }
            if amount <= 0 || amount > 100 { p.append("hitStatus needs a chance from 1 to 100") }
        }
        if kind == .openingStatus && (status == nil || amount <= 0) { p.append("openingStatus needs a status and positive stacks") }
        if kind == .startCells && (cells ?? []).isEmpty { p.append("startCells needs cells") }
        return p
    }
}

public struct BoonDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var text: String
    /// Nil means any Sect.
    public var path: String?
    public var modifiers: [BoonModifier]
}

/// A Formation Sect Flag pattern and its fixed bonus (GDD section 14f). `amount` means:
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

/// The one grid rule a Sect changes (GDD section 6).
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
    /// Total Bosses defeated, across all Runs, needed to unlock the Sect.
    public var unlockAfterBosses: Int
    /// False for Sects not built yet in this version.
    public var playable: Bool
    /// The Sect details sheet's text and example (GDD 14j). Required for playable Sects.
    public var details: PathDetails?
    /// Percent power for the Sect's boosted type. Missing means `pathTypePowerPercent` in
    /// `balance.json`, so each Sect can be tuned on its own (GDD 14r).
    public var typePowerPercent: Double?
    /// The Issued Item: a basic damage Base Item of the boosted Type, already in the Backpack
    /// on this spot when a Run begins (GDD 14ab). Required for playable Sects.
    public var issuedItem: ExampleItem?
}

extension ContentLibrary {
    /// The power bonus a Sect's boosted type gets.
    public func typePowerPercent(_ path: PathDefinition) -> Double { path.typePowerPercent ?? balance.pathTypePowerPercent }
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
    /// Immortal Jade to buy it in the Wardrobe (GDD 14ad). Nil for a starting theme.
    public var price: Int?
}

/// How one Cultivator's starting numbers differ from `balance.json` (GDD 14y). Every field is
/// added to its `balance.json` value; a missing field means no difference.
public struct CultivatorStats: Codable, Hashable, Sendable {
    public var qi: Double?
    public var defense: Double?
    public var maxHealth: Int?
    /// Spirit Stones at the start of the Run.
    public var spiritStones: Int?
    /// Spirit Stones added to every Round's income.
    public var income: Int?
    public var storageSlots: Int?
    public var freeRerolls: Int?

    public init(qi: Double? = nil, defense: Double? = nil, maxHealth: Int? = nil, spiritStones: Int? = nil,
                income: Int? = nil, storageSlots: Int? = nil, freeRerolls: Int? = nil) {
        self.qi = qi; self.defense = defense; self.maxHealth = maxHealth; self.spiritStones = spiritStones
        self.income = income; self.storageSlots = storageSlots; self.freeRerolls = freeRerolls
    }

    /// True when nothing differs from `balance.json`.
    public var isEmpty: Bool {
        (qi ?? 0) == 0 && (defense ?? 0) == 0 && (maxHealth ?? 0) == 0 && (spiritStones ?? 0) == 0
            && (income ?? 0) == 0 && (storageSlots ?? 0) == 0 && (freeRerolls ?? 0) == 0
    }

    /// `balance` with these differences added.
    public func applied(to balance: BalanceConfig) -> BalanceConfig {
        var b = balance
        b.qi += qi ?? 0
        b.defense += defense ?? 0
        b.baseMaxHealth += maxHealth ?? 0
        b.startingSpiritStones += spiritStones ?? 0
        b.incomeBase += income ?? 0
        b.storageRingSlots = (balance.storageRingSlots ?? 3) + (storageSlots ?? 0)
        b.freeRerollsPerRound += freeRerolls ?? 0
        return b
    }
}

/// A Cultivator's one special ability (GDD 14y): a name, one sentence of rule text, and the
/// Boon-style modifiers that do it.
public struct InnateDefinition: Codable, Hashable, Sendable {
    public var name: String
    public var text: String
    public var modifiers: [BoonModifier]

    public init(name: String, text: String, modifiers: [BoonModifier]) {
        self.name = name; self.text = text; self.modifiers = modifiers
    }
}

/// One named hero the player can play (GDD 14y). Each belongs to one Sect and may differ from
/// `balance.json` in its starting numbers. Each Sect's Disciple is owned from the start and
/// drawn with the Sect's Cultivator sprite; the others are bought with Insight.
public struct CultivatorDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var path: String
    public var name: String
    public var flavor: String
    /// The character sheet it is drawn with, in `sheets.json`.
    public var sprite: String
    /// Insight to buy it on Cultivator Select; nil for a Sect's Disciple.
    public var unlockCost: Int?
    public var stats: CultivatorStats?
    /// Their one special ability. Optional until every Cultivator has one (M36).
    public var innate: InnateDefinition?

    public var isDisciple: Bool { unlockCost == nil }

    /// The id of a Sect's Disciple.
    public static func discipleID(path: String) -> String { "\(path)_disciple" }
}

/// A look for one Cultivator (GDD 14y "Skins"): a new outfit on their own rig, covering every
/// Pose. Bought with Insight in the Wardrobe and equipped one per Cultivator. Cosmetic only.
public struct SkinDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    /// The Cultivator who wears it.
    public var cultivator: String
    public var name: String
    public var flavor: String
    /// The character sheet it is drawn with, in `sheets.json`.
    public var sprite: String
    /// Immortal Jade to buy it in the Wardrobe (GDD 14ad, M49b).
    public var price: Int

    public init(id: String, cultivator: String, name: String, flavor: String, sprite: String, price: Int) {
        self.id = id; self.cultivator = cultivator; self.name = name; self.flavor = flavor
        self.sprite = sprite; self.price = price
    }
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
    /// The Cultivator's Qi and Defense (GDD 14v): Item damage and shields are multiples of them.
    public var qi: Double
    public var defense: Double
    public var winHealPercent: Double
    public var startingSpiritStones: Int
    public var incomeBase: Int
    public var incomePerRound: Int
    public var shopSize: Int
    public var freeRerollsPerRound: Int
    /// Price of an Item at Tier 1, 2, ... 6 (GDD 14k). An Item's own `price` overrides it.
    public var tierPrices: [Int]
    /// Shop weights for Base Items of Tier 1, 2, 3 by Round.
    public var tierOdds: [TierOdds]
    public var pathTypePowerPercent: Double
    public var pathTypeSpeedPercent: Double
    /// Sword Sect: power percent per other Item in the same Line.
    public var linePercent: Double
    /// Alchemy Sect: power percent per other Item in the same Cluster.
    public var clusterPercent: Double
    /// Alchemy Sect: a Pill set off by a connected Pill fires at this percent of its power.
    public var chainEchoPercent: Double
    /// How poison, stun, chill and weaken work (GDD 14p). Missing means the standard values.
    public var statuses: StatusBalance?
    public var statusRules: StatusBalance { statuses ?? .standard }
    /// Mage Sect: steps a Scroll's "adjacent" rules reach (1 is plain adjacency).
    public var scrollRange: Int
    /// Mage Sect: percent of its cooldown an Item in the top-left unlocked corner starts with.
    public var headStartPercent: Double
    /// Mage Sect: head start lost per step away from that corner.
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
    /// The Daily Check-In's reward for each of its 7 days (GDD 14ad, M49d).
    public var checkInRewards: [CheckInReward]
    /// Shop weight of the current Region's favored Element; other Elements weigh 1.
    /// Optional so older content still loads.
    public var regionFavoredWeight: Double?
    /// Locked cells that can be bought in the shop, one at a time, each touching an
    /// unlocked cell (GDD section 9).
    public var buyableCells: [Cell]?
    /// Buyable cells that go on sale only once the matching Breakthrough's cells are unlocked,
    /// in Breakthrough order: the corners wait for their side column (GDD 14w). Optional so
    /// older content still loads.
    public var buyableAfterBreakthrough: [[Cell]]?
    /// The first bought cell costs this; each later one costs `cellPriceStep` more.
    public var cellBasePrice: Int?
    public var cellPriceStep: Int?
    /// Rounds after the last one (GDD section 2).
    public var endless: EndlessConfig
    /// Storage Ring slots (GDD section 3). Optional so older content still loads.
    public var storageRingSlots: Int?
    /// Evolved Items offered in each Treasure Pavilion (GDD 14k).
    public var pavilionSize: Int?
    /// Rounds where a Rival takes a fight's place (GDD 14z, M43). Optional so older content loads.
    public var rivalRounds: [Int]?
    /// Insight for beating each Rival the first time (GDD 14z, M43, tune).
    public var rivalInsight: Int?
    /// Fate Lots (GDD 14ad, M49c). Optional so older content loads; without it there are none.
    public var fateLot: FateLotConfig?
    /// Expected contribution per cell at Tier 1, 2, ... 6, relative to Tier 1 (GDD 14k). Used
    /// only by the Simulator's report, never by the rules.
    public var tierPowerBudget: [Double]?
    /// The AutoPlayer's value for each effect kind, by kind name, fitted to measured Worth
    /// (GDD 14r, M26f). Used only by the AutoPlayer, never by the rules. Missing kinds use
    /// `AutoPlayer.defaultWeights`.
    public var autoPlayerWeights: [String: Double]?
}

/// Endless: the Rounds after Boss 3 (GDD section 2 and 14g).
public struct EndlessConfig: Codable, Hashable, Sendable {
    /// Past the last Round, enemy scaling grows this many times faster per Round.
    public var scalingMultiplier: Double
    /// Percent of the Insight earned in Endless that a defeat or abandon keeps. Cash Out keeps all.
    public var defeatKeepsPercent: Int
    /// An Ascendant Boss's health and attack damage, as multiples of the Boss it grows from
    /// (GDD 14p). Missing means 1.6 and 1.5 **(tune)**.
    public var ascendantHealth: Double?
    public var ascendantDamage: Double?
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
    public let regions: [RegionDefinition]
    public let boons: [BoonDefinition]
    public let paths: [PathDefinition]
    public let cosmetics: [CosmeticDefinition]
    public let cultivators: [CultivatorDefinition]
    public let skins: [SkinDefinition]
    /// Each Cultivator's Backpack for each Rival Round (GDD 14z, M43).
    public let rivals: [RivalDefinition]
    public let patterns: [PatternDefinition]
    public let encounters: [EncounterDefinition]
    /// The guided first Run and the first-time tips (GDD 14ab). Nil in content without one.
    public let tutorial: TutorialScript?
    /// The pictures behind the screens (GDD 14af). Nil in content without any.
    public let scenes: SceneList?
    public let balance: BalanceConfig

    private let itemsByID: [String: ItemDefinition]
    private let enemiesByID: [String: EnemyDefinition]

    public init(items: [ItemDefinition], enemies: [EnemyDefinition], regions: [RegionDefinition],
                boons: [BoonDefinition], paths: [PathDefinition], cosmetics: [CosmeticDefinition] = [],
                recipes: [RecipeDefinition] = [], patterns: [PatternDefinition] = [],
                encounters: [EncounterDefinition] = [], cultivators: [CultivatorDefinition] = [],
                skins: [SkinDefinition] = [], rivals: [RivalDefinition] = [], tutorial: TutorialScript? = nil,
                scenes: SceneList? = nil, balance: BalanceConfig) {
        self.scenes = scenes
        self.items = items
        self.tutorial = tutorial
        self.rivals = rivals
        self.cultivators = cultivators
        self.skins = skins
        self.encounters = encounters
        self.recipes = recipes
        self.patterns = patterns
        self.enemies = enemies
        // By slot, keeping the file's order within a slot: the first Region of each slot is
        // the default for saves from before Regions were picked.
        self.regions = regions.enumerated().sorted { ($0.element.slot, $0.offset) < ($1.element.slot, $1.offset) }.map(\.element)
        self.boons = boons
        self.paths = paths
        self.cosmetics = cosmetics
        self.balance = balance
        self.itemsByID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        self.enemiesByID = Dictionary(enemies.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    public func item(_ id: String) -> ItemDefinition? { itemsByID[id] }
    public func enemy(_ id: String) -> EnemyDefinition? { enemiesByID[id] ?? ascendant(id) ?? sectDisciple(id) }

    // MARK: Sect Disciples (GDD 14z, M43)

    /// The id of `base` dressed as a disciple of `sect`.
    public static func sectDiscipleID(_ base: String, sect: String) -> String { "\(base)@\(sect)" }

    /// A Sect Disciple in a Sect's look and name, such as "Inner Disciple of the Mage Sect".
    /// Built on demand from its id, like an Ascendant Boss, with the base enemy's numbers.
    func sectDisciple(_ id: String) -> EnemyDefinition? {
        let parts = id.split(separator: "@").map(String.init)
        guard parts.count == 2, let base = enemiesByID[parts[0]], base.sectLooks == true, let sect = path(parts[1]) else { return nil }
        var def = base
        def.id = id
        def.name = "\(base.name) of the \(sect.name) Sect"
        def.spriteID = "\(base.id)_\(sect.id)"
        return def
    }

    // MARK: Ascendant Bosses

    static let ascendantPrefix = "ascendant:"

    /// The id of the Endless Boss grown from `boss` with `other`'s mechanic added (GDD 14p).
    public static func ascendantID(_ boss: String, with other: String) -> String {
        "\(ascendantPrefix)\(boss):\(other)"
    }

    /// An Ascendant Boss: the first Boss, stronger, with the second Boss's mechanic added (its
    /// Rising Thunder, Mirror Skin, armor and every ability but its attacks). Built on demand
    /// from its id, so it needs no content of its own and a save only keeps the id.
    func ascendant(_ id: String) -> EnemyDefinition? {
        guard id.hasPrefix(Self.ascendantPrefix) else { return nil }
        let parts = id.dropFirst(Self.ascendantPrefix.count).split(separator: ":").map(String.init)
        guard parts.count == 2, let base = enemiesByID[parts[0]], let other = enemiesByID[parts[1]] else { return nil }
        let health = balance.endless.ascendantHealth ?? 1.6
        let damage = balance.endless.ascendantDamage ?? 1.5
        var def = base
        def.id = id
        def.name = "Ascendant " + base.name
        def.health = (base.health * health).rounded()
        def.abilities = base.abilities.map { a in
            var a = a
            if a.kind == .attack { a.amount = (a.amount * damage).rounded() }
            return a
        } + other.abilities.filter { $0.kind != .attack }
        def.enragePercentPerSecond = max(base.enragePercentPerSecond ?? 0, other.enragePercentPerSecond ?? 0)
        if def.enragePercentPerSecond == 0 { def.enragePercentPerSecond = nil }
        def.reflect = base.reflect ?? other.reflect
        def.armor = max(base.armor ?? 0, other.armor ?? 0) == 0 ? nil : max(base.armor ?? 0, other.armor ?? 0)
        def.mechanic = [base.mechanic, other.mechanic].compactMap { $0 }.joined(separator: " ")
        let name = { (e: EnemyDefinition) in e.mechanic?.split(separator: ":").first.map(String.init) }
        def.tip = [name(base), name(other)].compactMap { $0 }.joined(separator: " and ") + ": both Bosses' tricks at once. "
            + (base.tip?.split(separator: ".").dropFirst().first.map { $0.trimmingWhitespace + "." } ?? "")
        def.spriteID = base.spriteID ?? base.id
        def.flavor = base.flavor
        return def
    }
    public func path(_ id: String) -> PathDefinition? { paths.first { $0.id == id } }
    public func boon(_ id: String) -> BoonDefinition? { boons.first { $0.id == id } }
    public func cosmetic(_ id: String) -> CosmeticDefinition? { cosmetics.first { $0.id == id } }
    public func cultivator(_ id: String) -> CultivatorDefinition? { cultivators.first { $0.id == id } }
    /// A Sect's Cultivators, its Disciple first.
    public func cultivators(path: String) -> [CultivatorDefinition] {
        cultivators.filter { $0.path == path }.sorted { ($0.isDisciple ? 0 : 1) < ($1.isDisciple ? 0 : 1) }
    }

    public func skin(_ id: String) -> SkinDefinition? { skins.first { $0.id == id } }
    /// A Cultivator's Skins, in the file's order.
    public func skins(cultivator id: String) -> [SkinDefinition] { skins.filter { $0.cultivator == id } }

    /// The same content with `balance` holding this Cultivator's starting numbers (GDD 14y), so
    /// every rule and every line of Item text reads that Cultivator's Qi, Defense and the rest.
    /// Returns itself when the Cultivator differs in nothing.
    /// The Cultivator's stat differences and `startCells` Innate are folded into the balance.
    public func forCultivator(_ cultivator: CultivatorDefinition?) -> ContentLibrary {
        let stats = cultivator?.stats ?? CultivatorStats()
        let startCells = (cultivator?.innate?.modifiers ?? []).filter { $0.kind == .startCells }.flatMap { $0.cells ?? [] }
        guard !stats.isEmpty || !startCells.isEmpty else { return self }
        var b = stats.applied(to: balance)
        b.startingCells += startCells.filter { !b.startingCells.contains($0) }
        return ContentLibrary(items: items, enemies: enemies, regions: regions, boons: boons, paths: paths,
                              cosmetics: cosmetics, recipes: recipes, patterns: patterns, encounters: encounters,
                              cultivators: cultivators, skins: skins, rivals: rivals, tutorial: tutorial, scenes: scenes, balance: b)
    }
    /// The same content with other Rival Backpacks (the Simulator's `--make-rivals`).
    public func withRivals(_ rivals: [RivalDefinition]) -> ContentLibrary {
        ContentLibrary(items: items, enemies: enemies, regions: regions, boons: boons, paths: paths,
                       cosmetics: cosmetics, recipes: recipes, patterns: patterns, encounters: encounters,
                       cultivators: cultivators, skins: skins, rivals: rivals, balance: balance)
    }

    public func recipe(_ id: String) -> RecipeDefinition? { recipes.first { $0.id == id } }
    public func pattern(_ kind: PatternKind) -> PatternDefinition? { patterns.first { $0.kind == kind } }
    public func region(_ id: String) -> RegionDefinition? { regions.first { $0.id == id } }
    public func encounter(_ id: String) -> EncounterDefinition? { encounters.first { $0.id == id } }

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

    /// An Item's fixed Tier, or 1 for an unknown id.
    public func tier(of itemID: String) -> Int { item(itemID)?.tier ?? 1 }

    /// The price of a Tier with no override.
    public func price(tier: Int) -> Int {
        balance.tierPrices[max(0, min(tier, balance.tierPrices.count) - 1)]
    }

    /// What an Item costs: its own price, else its Tier's (GDD 14k).
    public func price(of itemID: String) -> Int {
        guard let def = item(itemID) else { return price(tier: 1) }
        return def.price ?? price(tier: def.tier)
    }

    /// Selling gives back half the price, rounded down.
    public func sellValue(of itemID: String) -> Int { price(of: itemID) / 2 }

    public static let maxTier = 6
    /// The highest Tier a Base Item may have.
    public static let maxBaseTier = 3
    /// The largest stat multiple an Item number may be. Larger means unconverted flat content.
    public static let maxStatMultiple = 8.0

    /// The most Recipe steps between a Base Item and an Evolved Item.
    public static let maxRecipeDepth = 3

    /// The grade name of a Tier (GDD 14k).
    public static func tierName(_ tier: Int) -> String {
        ["Mortal", "Spirit", "Earth", "Heaven", "Saint", "Immortal"][max(0, min(tier, maxTier) - 1)]
    }

    /// How many Recipe steps it takes to make an Item: 0 for a Base Item. Nil for a cycle.
    public func recipeDepth(of itemID: String, visiting: Set<String> = []) -> Int? {
        guard let recipe = recipe(making: itemID) else { return 0 }
        guard !visiting.contains(itemID) else { return nil }
        var deepest = 0
        for ingredient in recipe.ingredients {
            guard let depth = recipeDepth(of: ingredient, visiting: visiting.union([itemID])) else { return nil }
            deepest = max(deepest, depth)
        }
        return deepest + 1
    }

    /// True if no further Recipe uses the Item: an Evolved Item at the end of its chain
    /// (never offered by the Treasure Pavilion, GDD 14k).
    public func isLastStep(_ itemID: String) -> Bool {
        (item(itemID)?.isEvolved ?? false) && recipes(using: itemID).isEmpty
    }

    // MARK: Rounds

    /// True for Rounds after the last one.
    public func isEndless(round: Int) -> Bool { round > balance.rounds }

    // MARK: Regions

    /// The Region slots in order (slot 1 first), each with its Regions.
    public var regionSlots: [[RegionDefinition]] {
        Dictionary(grouping: regions, by: \.slot).sorted { $0.key < $1.key }.map(\.value)
    }

    /// Rounds in each Region: its fights and Fortuitous Encounter, then its Boss.
    public var roundsPerRegion: Int { max(1, balance.rounds / max(1, regionSlots.count)) }

    /// The first Region of each slot, for Runs saved before Regions were picked.
    public var defaultRegionIDs: [String] { regionSlots.compactMap { $0.first?.id } }

    /// The Region a Round belongs to. `regionIDs` lists the Region of each pass so far: one per
    /// slot, then (from M22) one per Endless pass. Past its end, Endless cycles through it, as
    /// Runs saved before M22 do.
    public func region(round: Int, regionIDs: [String]? = nil) -> RegionDefinition? {
        let ids = regionIDs ?? defaultRegionIDs
        guard !ids.isEmpty else { return nil }
        return region(ids[((max(1, round) - 1) / roundsPerRegion) % ids.count])
    }

    /// The Round's place in its Region, from 1 to `roundsPerRegion`. The last is the Boss.
    public func roundInRegion(_ round: Int) -> Int { (max(1, round) - 1) % roundsPerRegion + 1 }

    /// True on a Region's last Round, where its Boss waits.
    public func isBossRound(_ round: Int) -> Bool { roundInRegion(round) == roundsPerRegion }

    /// The Endless Boss fought this Round, or nil if it is not an Endless Boss Round. A Run
    /// from M22 on fights an Ascendant Boss instead, which `Run` picks (GDD 14p).
    public func endlessBoss(round: Int, regionIDs: [String]? = nil) -> String? {
        guard isEndless(round: round), isBossRound(round) else { return nil }
        return region(round: round, regionIDs: regionIDs)?.endlessBoss
    }

    /// Fortuitous Encounters fall on one of these places in a Region (GDD 14k): never the
    /// first Round or the Boss.
    public var encounterSpots: ClosedRange<Int> { 2...max(2, roundsPerRegion - 1) }

    // MARK: Rivals (GDD 14z, M43)

    /// Rounds a Rival is fought, in order. Never in Endless.
    public var rivalRounds: [Int] { (balance.rivalRounds ?? []).sorted() }

    public func isRivalRound(_ round: Int) -> Bool { rivalRounds.contains(round) }

    /// The place in its Region of the Rival in `round`'s Region pass, if it has one.
    public func rivalSpot(round: Int) -> Int? {
        let pass = (max(1, round) - 1) / roundsPerRegion
        return rivalRounds.first { ($0 - 1) / roundsPerRegion == pass }.map(roundInRegion)
    }

    /// How many fights a Region in `slot` has before its Boss: one Round is its Fortuitous
    /// Encounter, and one its Rival where the slot has one.
    public func fightCount(slot: Int) -> Int {
        let rivalHere = rivalRounds.contains { ($0 - 1) / roundsPerRegion == slot - 1 }
        return roundsPerRegion - 2 - (rivalHere ? 1 : 0)
    }

    /// The Backpack `cultivatorID` fights with as the Rival of `round`.
    public func rival(_ cultivatorID: String, round: Int) -> RivalDefinition? {
        rivals.first { $0.cultivator == cultivatorID && $0.round == round }
    }

    /// The enemy groups one of which is fought this Round. `encounterSpot` is the place in the
    /// Region of its Fortuitous Encounter: that Round has no enemies (an empty list), and the
    /// fights after it move up one. Without one, Rounds map to fights in order.
    public func enemyGroups(round: Int, regionIDs: [String]? = nil, encounterSpot: Int? = nil) -> [[String]] {
        guard let region = region(round: round, regionIDs: regionIDs) else { return [[]] }
        if isBossRound(round) { return [[isEndless(round: round) ? region.endlessBoss : region.boss]] }
        let place = roundInRegion(round)
        if place == encounterSpot { return [] }
        if isEndless(round: round) { return region.endlessGroups.isEmpty ? [[]] : region.endlessGroups }
        // The fights fill the Region's other places in order, skipping its Encounter and its Rival.
        let rival = rivalSpot(round: round)
        let index = place - 1 - (encounterSpot.map { place > $0 ? 1 : 0 } ?? 0) - (rival.map { place > $0 ? 1 : 0 } ?? 0)
        return region.fights.indices.contains(index) ? region.fights[index] : [[]]
    }

    /// What the `index`th bought cell costs (0 for the first), rising across the Run.
    /// True once a battle has run past the point where Tribulation Pressure starts.
    public func isUnderPressure(atSeconds seconds: Double) -> Bool {
        seconds > Double(balance.pressureStartSeconds)
    }

    public func cellPrice(bought index: Int) -> Int {
        (balance.cellBasePrice ?? 4) + (balance.cellPriceStep ?? 2) * index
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

    /// Loads `items.json`, `recipes.json`, `enemies.json`, `regions.json`, `boons.json`,
    /// `paths.json`, `cosmetics.json`, `cultivators.json`, `skins.json`, `scenes.json` and `balance.json` from a directory, then validates them.
    public static func load(from directory: URL) throws -> ContentLibrary {
        try load { try? Data(contentsOf: directory.appendingPathComponent($0)) }
    }

    /// Loads the same files through `read`, which returns a file's bytes by name or nil if it
    /// is missing. The web app passes files fetched by the browser, which has no folder to read.
    public static func load(reading read: (String) -> Data?) throws -> ContentLibrary {
        func decode<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
            guard let data = read(name) else { throw ContentError.missingFile(name) }
            return try JSONDecoder().decode(T.self, from: data)
        }
        let library = ContentLibrary(
            items: try decode("items.json", as: [ItemDefinition].self),
            enemies: try decode("enemies.json", as: [EnemyDefinition].self),
            regions: try decode("regions.json", as: [RegionDefinition].self),
            boons: try decode("boons.json", as: [BoonDefinition].self),
            paths: try decode("paths.json", as: [PathDefinition].self),
            cosmetics: try decode("cosmetics.json", as: [CosmeticDefinition].self),
            recipes: try decode("recipes.json", as: [RecipeDefinition].self),
            patterns: try decode("patterns.json", as: [PatternDefinition].self),
            encounters: try decode("encounters.json", as: [EncounterDefinition].self),
            cultivators: try decode("cultivators.json", as: [CultivatorDefinition].self),
            skins: try decode("skins.json", as: [SkinDefinition].self),
            rivals: try decode("rivals.json", as: [RivalDefinition].self),
            tutorial: try decode("tutorial.json", as: TutorialScript.self),
            scenes: try decode("scenes.json", as: SceneList.self),
            balance: try decode("balance.json", as: BalanceConfig.self))
        let problems = library.validate()
        if !problems.isEmpty { throw ContentError.invalid(problems) }
        return library
    }

    /// Returns every problem found. Empty means the content is valid.
    public func validate() -> [String] {
        var problems = validateScenes()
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
                } else if effect.kind.scalingStat != nil, (effect.amount ?? 0) > Self.maxStatMultiple {
                    problems.append("\(item.id): \(effect.kind) is a multiple of a stat, at most \(Self.maxStatMultiple)")
                }
                if let every = effect.every, every < 2 { problems.append("\(item.id): every needs 2 or more") }
                if let times = effect.timesPerBattle, times < 1 { problems.append("\(item.id): timesPerBattle needs 1 or more") }
                if effect.timesPerBattle != nil && effect.oncePerBattle != nil {
                    problems.append("\(item.id): use timesPerBattle or oncePerBattle, not both")
                }
                if let trigger = effect.trigger, !(trigger == .battleStart && item.trigger == .cooldown) {
                    problems.append("\(item.id): an effect's own trigger can only be battleStart, on a cooldown Item")
                }
            }
            let bonuses = (item.bonuses ?? []) + (item.synergies ?? []).map(\.bonus) + (item.auras ?? []).map(\.bonus)
            for bonus in bonuses where bonus.stat.scalingStat != nil && abs(bonus.amount) > Self.maxStatMultiple {
                problems.append("\(item.id): a \(bonus.stat) bonus is a multiple of a stat, at most \(Self.maxStatMultiple)")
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
                problems.append("\(item.id): unknown Sect \(path)")
            }
        }

        if Set(recipes.map(\.id)).count != recipes.count { problems.append("Duplicate Recipe ids") }
        var pairs: Set<[String]> = []
        for recipe in recipes {
            let ids = recipe.ingredients
            // The same pair of Items never makes two different results.
            if !pairs.insert(ids.sorted()).inserted {
                problems.append("\(recipe.id): another Recipe uses the same ingredients")
            }
            let ingredients = ids.compactMap(item)
            for id in ids where item(id) == nil { problems.append("\(recipe.id): unknown ingredient \(id)") }
            guard let result = item(recipe.result) else {
                problems.append("\(recipe.id): unknown result \(recipe.result)"); continue
            }
            if !result.isEvolved { problems.append("\(recipe.id): result \(recipe.result) must be evolved") }
            if ids.contains(recipe.result) { problems.append("\(recipe.id): an Item cannot make itself") }
            guard ingredients.count == 2 else { continue }
            let vessel = ingredients[0]
            if result.tier <= ingredients.map(\.tier).max()! {
                problems.append("\(recipe.id): result Tier must be above both ingredients")
            }
            if !(vessel.tier + 1...vessel.tier + 2).contains(result.tier) {
                problems.append("\(recipe.id): result Tier must be one or two above its Vessel")
            }
            if ingredients.map(\.tier).max()! >= Self.maxTier {
                problems.append("\(recipe.id): a Tier \(Self.maxTier) Item cannot be an ingredient")
            }
            if result.footprint.count <= vessel.footprint.count {
                problems.append("\(recipe.id): result must cover more cells than its Vessel")
            }
            if let reagent = item(recipe.reagent), result.footprint.count < reagent.footprint.count {
                problems.append("\(recipe.id): result must cover at least as many cells as its Reagent")
            }
        }
        for item in items {
            if !(1...Self.maxTier).contains(item.tier) { problems.append("\(item.id): Tier must be 1 to \(Self.maxTier)") }
            if item.isEvolved {
                if recipes.filter({ $0.result == item.id }).count != 1 {
                    problems.append("\(item.id): evolved Items need exactly one Recipe")
                }
                if item.unlockCost != nil { problems.append("\(item.id): evolved Items are not unlocked with Insight") }
                if item.tier < 2 { problems.append("\(item.id): evolved Items are Tier 2 or higher") }
                switch recipeDepth(of: item.id) {
                case nil: problems.append("\(item.id): its Recipe chain loops back on itself")
                case let depth? where depth > Self.maxRecipeDepth:
                    problems.append("\(item.id): Recipe chain is deeper than \(Self.maxRecipeDepth) steps")
                default: break
                }
            } else if item.tier > Self.maxBaseTier {
                problems.append("\(item.id): Base Items are Tier 1 to \(Self.maxBaseTier)")
            }
        }

        for enemy in enemies {
            if enemy.health <= 0 { problems.append("\(enemy.id): health must be positive") }
            if enemy.abilities.isEmpty { problems.append("\(enemy.id): needs an ability") }
            if enemy.abilities.contains(where: { $0.cooldown <= 0 }) { problems.append("\(enemy.id): bad cooldown") }
            if !(0.5...2).contains(enemy.arenaSize) { problems.append("\(enemy.id): size \(enemy.arenaSize) is not from 0.5 to 2") }
        }

        problems += validateRegions()
        problems += validateEncounters()
        problems += validatePathDetails()

        if Set(patterns.map(\.kind)).count != patterns.count { problems.append("Duplicate pattern kinds") }
        if paths.contains(where: { $0.gridRule == .patterns && $0.playable }) && patterns.count != PatternKind.allCases.count {
            problems.append("patterns.json needs every pattern kind")
        }
        for boon in boons {
            if let path = boon.path, !pathIDs.contains(path) { problems.append("\(boon.id): unknown Sect \(path)") }
            for m in boon.modifiers { problems += m.problems.map { "\(boon.id): \($0)" } }
            if boon.modifiers.contains(where: { $0.kind == .startCells }) {
                problems.append("\(boon.id): startCells is for Innates only")
            }
        }

        let b = balance
        if b.tierPrices.count != Self.maxTier || b.tierPrices.contains(where: { $0 <= 0 }) {
            problems.append("balance: need a positive price for each of the \(Self.maxTier) Tiers")
        }
        if b.breakthroughUnlocks.count < b.breakthroughRounds.count {
            problems.append("balance: need unlock cells for each Breakthrough")
        }
        if b.tierOdds.isEmpty || b.tierOdds.contains(where: { $0.weights.reduce(0, +) <= 0 || $0.weights.count > Self.maxBaseTier }) {
            problems.append("balance: tier odds need positive weights for at most \(Self.maxBaseTier) Tiers")
        }
        if b.checkInRewards.count != 7 { problems.append("balance: checkInRewards needs 7 days") }
        if b.checkInRewards.contains(where: { $0.amount <= 0 }) { problems.append("balance: every check-in reward must be positive") }
        if items.contains(where: { ($0.unlockCost ?? 1) <= 0 }) { problems.append("unlockCost must be positive") }
        if startingItemIDs.count < b.shopSize { problems.append("Fewer starting Items than shop slots") }
        if !cosmetics.isEmpty && !cosmetics.contains(where: \.starting) { problems.append("No starting cosmetic") }
        if Set(cosmetics.map(\.id)).count != cosmetics.count { problems.append("Duplicate cosmetic ids") }
        if Set(cultivators.map(\.id)).count != cultivators.count { problems.append("Duplicate Cultivator ids") }
        for c in cultivators {
            if path(c.path) == nil { problems.append("\(c.id): unknown Sect \(c.path)") }
            if (c.unlockCost ?? 1) <= 0 { problems.append("\(c.id): unlockCost must be positive") }
            // Every Cultivator has exactly one Innate (GDD 14y).
            if c.innate == nil { problems.append("\(c.id): needs an Innate") }
            // A Disciple plays on the Sect's starting numbers (GDD 14y).
            if c.isDisciple, !(c.stats?.isEmpty ?? true) { problems.append("\(c.id): a Disciple has no stat differences") }
            if let innate = c.innate {
                if innate.modifiers.isEmpty { problems.append("\(c.id): an Innate needs a modifier") }
                for m in innate.modifiers { problems += m.problems.map { "\(c.id): \($0)" } }
                let buyable = Set(balance.buyableCells ?? [])
                for cell in innate.modifiers.filter({ $0.kind == .startCells }).flatMap({ $0.cells ?? [] })
                where !buyable.contains(cell) {
                    problems.append("\(c.id): start cell [\(cell.column), \(cell.row)] is not a buyable cell")
                }
            }
            if let stats = c.stats {
                let b = stats.applied(to: balance)
                if b.qi <= 0 || b.defense <= 0 || b.baseMaxHealth <= 0 || b.startingSpiritStones < 0
                    || (b.storageRingSlots ?? 0) < 0 || b.freeRerollsPerRound < 0 {
                    problems.append("\(c.id): stats leave a starting number at or below zero")
                }
            }
        }
        problems += validateIssuedItems()
        problems += validateTutorial()
        if !cultivators.isEmpty {
            for p in paths {
                let disciples = cultivators.filter { $0.path == p.id && $0.isDisciple }
                if disciples.count != 1 { problems.append("\(p.id): needs exactly one Disciple") }
                if let d = disciples.first {
                    if d.id != CultivatorDefinition.discipleID(path: p.id) {
                        problems.append("\(d.id): a Disciple's id is \(CultivatorDefinition.discipleID(path: p.id))")
                    }
                    if d.sprite != SpriteSheet.cultivatorID(path: p.id) {
                        problems.append("\(d.id): a Disciple uses the Sect's Cultivator sprite")
                    }
                }
            }
        }
        // Skins (GDD 14y): each belongs to a real Cultivator and has its own sheet.
        problems += validateRivals()
        if Set(skins.map(\.id)).count != skins.count { problems.append("Duplicate Skin ids") }
        for s in skins {
            guard let c = cultivator(s.cultivator) else { problems.append("\(s.id): unknown Cultivator \(s.cultivator)"); continue }
            if s.price <= 0 { problems.append("\(s.id): price must be positive") }
            if s.sprite == c.sprite { problems.append("\(s.id): a Skin needs its own sheet, not \(c.name)'s") }
        }
        if Set(skins.map(\.sprite)).count != skins.count { problems.append("Two Skins share a sheet") }
        if let f = balance.fateLot {
            if f.price <= 0 || f.pity < 1 { problems.append("Fate Lot: price and pity must be positive") }
            if f.cultivatorPercent < 0 || f.skinPercent < 0 || f.cultivatorPercent + f.skinPercent > 100 {
                problems.append("Fate Lot: Cultivator and Skin percents must be 0 to 100 together")
            }
            if f.jadeMin < 1 || f.jadeMax < f.jadeMin { problems.append("Fate Lot: Jade from 1 up, min at most max") }
        }
        let hex = Set("0123456789abcdefABCDEF")
        for c in cosmetics {
            // A theme not owned from the start is bought with Immortal Jade (GDD 14ad).
            if c.starting ? c.price != nil : (c.price ?? 0) <= 0 {
                problems.append("\(c.id): a starting theme has no price, any other a positive one")
            }
            for value in [c.background, c.panel, c.cell, c.accent] where value.count != 6 || !value.allSatisfy(hex.contains) {
                problems.append("\(c.id): bad color \(value)")
            }
        }
        let allCells = b.startingCells + b.breakthroughUnlocks.flatMap { $0 }
        if allCells.contains(where: { $0.column < 0 || $0.row < 0 || $0.column >= b.backpackColumns || $0.row >= b.backpackRows }) {
            problems.append("balance: unlocked cell outside the Backpack")
        }
        if (b.buyableCells ?? []).contains(where: { $0.column < 0 || $0.row < 0 || $0.column >= b.backpackColumns || $0.row >= b.backpackRows }) {
            problems.append("balance: buyable cell outside the Backpack")
        }
        if Set(b.buyableCells ?? []).intersection(allCells).count > 0 {
            problems.append("balance: a buyable cell is already unlocked by the start or a Breakthrough")
        }
        if let gated = b.buyableAfterBreakthrough {
            if gated.count > b.breakthroughUnlocks.count {
                problems.append("balance: buyableAfterBreakthrough has more entries than Breakthroughs")
            }
            if !Set(gated.flatMap { $0 }).isSubset(of: Set(b.buyableCells ?? [])) {
                problems.append("balance: a cell gated by a Breakthrough is not buyable")
            }
        }
        return problems
    }

    /// Each playable Sect's Issued Item is a damage-dealing Base Item of its boosted Type that
    /// sits wholly on the starting cells (GDD 14ab).
    private func validateIssuedItems() -> [String] {
        var problems: [String] = []
        let start = Set(balance.startingCells)
        for p in paths where p.playable {
            guard let issued = p.issuedItem else { problems.append("\(p.id): needs an Issued Item"); continue }
            guard let def = item(issued.itemID) else {
                problems.append("\(p.id): unknown Issued Item \(issued.itemID)"); continue
            }
            if def.isEvolved { problems.append("\(p.id): the Issued Item must be a Base Item") }
            if def.type != p.boostedType { problems.append("\(p.id): the Issued Item must be a \(p.boostedType.rawValue)") }
            if !def.effects.contains(where: { $0.kind == .damage || $0.kind == .damageAll }) {
                problems.append("\(p.id): the Issued Item must deal damage")
            }
            let cells = PlacedItem.cells(footprint: Footprint.normalize(def.footprint), origin: issued.origin,
                                         rotation: issued.rotation ?? 0)
            if !cells.allSatisfy(start.contains) { problems.append("\(p.id): the Issued Item must sit on starting cells") }
        }
        return problems
    }

    private func validateRegions() -> [String] {
        var problems: [String] = []
        if regions.isEmpty { return ["No Regions"] }
        if Set(regions.map(\.id)).count != regions.count { problems.append("Duplicate Region ids") }
        let slots = regionSlots
        if slots.map({ $0[0].slot }) != Array(1...slots.count) { problems.append("Region slots must run 1, 2, 3...") }
        if balance.rounds % slots.count != 0 { problems.append("Rounds must split evenly into Region slots") }
        let bossRounds = (1...balance.rounds).filter(isBossRound)
        if Array(balance.breakthroughRounds) != Array(bossRounds.dropLast()) {
            problems.append("Breakthroughs must follow every Region Boss but the last")
        }
        for region in regions {
            let id = region.id
            // One Round per Region is a Fortuitous Encounter, and one may be a Rival, so there
            // are fewer fights.
            if region.fights.count != fightCount(slot: region.slot) {
                problems.append("\(id): needs groups for \(fightCount(slot: region.slot)) fights before its Boss")
            }
            for (i, groups) in region.fights.enumerated() where groups.isEmpty || groups.contains(where: \.isEmpty) {
                problems.append("\(id): fight \(i + 1) needs non-empty groups")
            }
            if region.endlessGroups.isEmpty || region.endlessGroups.contains(where: \.isEmpty) {
                problems.append("\(id): needs non-empty Endless groups")
            }
            for bossID in [region.boss, region.endlessBoss] where enemy(bossID)?.boss != true {
                problems.append("\(id): \(bossID) is not a Boss")
            }
            for enemyID in region.enemyIDs.sorted() {
                guard let e = enemy(enemyID) else { problems.append("\(id): unknown enemy \(enemyID)"); continue }
                if e.boss != true, enemyID != region.signatureEnemy, !region.families.contains(e.family) {
                    problems.append("\(id): \(enemyID) is not of a featured family")
                }
            }
            let ordinary = region.fights.flatMap { $0 } + region.endlessGroups
            if ordinary.contains(where: { $0.contains { enemy($0)?.boss == true } }) {
                problems.append("\(id): only the last Round has a Boss")
            }
            if !region.enemyIDs.contains(region.signatureEnemy) {
                problems.append("\(id): signature enemy \(region.signatureEnemy) never appears")
            }
            for other in regions where other.id != id && other.enemyIDs.contains(region.signatureEnemy) {
                problems.append("\(id): signature enemy \(region.signatureEnemy) also appears in \(other.id)")
            }
        }
        return problems
    }

    private func validateEncounters() -> [String] {
        var problems: [String] = []
        if encounters.isEmpty { return ["No Fortuitous Encounters"] }
        if Set(encounters.map(\.id)).count != encounters.count { problems.append("Duplicate Fortuitous Encounter ids") }
        if !encounters.contains(where: { $0.kind == .gift }) { problems.append("Need a gift Fortuitous Encounter, which always has something to offer") }
        for e in encounters {
            switch e.kind {
            case .gift, .spring, .tomb, .library:
                if (e.amount ?? 0) <= 0 { problems.append("\(e.id): needs a positive amount") }
            case .gamble:
                if (e.stakes ?? []).isEmpty || (e.stakes ?? []).contains(where: { $0 <= 0 }) {
                    problems.append("\(e.id): needs positive stakes")
                }
                if !(1...99).contains(e.winPercent ?? 0) { problems.append("\(e.id): winPercent must be 1 to 99") }
            }
        }
        return problems
    }
}
