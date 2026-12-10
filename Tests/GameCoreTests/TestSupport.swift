import Foundation
@testable import GameCore

enum TestContent {
    static let directory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Content")

    /// The real content in `Content/`, loaded once.
    static let shipped: ContentLibrary = try! ContentLibrary.load(from: directory)

    /// The real content without the Sects' Issued Items, so a rule test's Run starts with an
    /// empty Backpack (GDD 14ab). `IssuedItemTests` and content validation use `shipped`.
    static let library: ContentLibrary = {
        let c = shipped
        return ContentLibrary(items: c.items, enemies: c.enemies, regions: c.regions, boons: c.boons,
                              paths: c.paths.map { var p = $0; p.issuedItem = nil; return p },
                              cosmetics: c.cosmetics, recipes: c.recipes, patterns: c.patterns,
                              encounters: c.encounters, cultivators: c.cultivators, skins: c.skins,
                              rivals: c.rivals, tutorial: c.tutorial, balance: c.balance)
    }()

    /// A library with the real balance and the given Items and enemies, for focused rule tests.
    static func custom(items: [ItemDefinition], enemies: [EnemyDefinition] = [], recipes: [RecipeDefinition] = [],
                       tweak: (inout BalanceConfig) -> Void = { _ in }) -> ContentLibrary {
        var balance = library.balance
        tweak(&balance)
        return ContentLibrary(items: items, enemies: enemies, regions: library.regions,
                              boons: library.boons, paths: library.paths, cosmetics: library.cosmetics,
                              recipes: recipes, patterns: library.patterns, encounters: library.encounters,
                              cultivators: library.cultivators, balance: balance)
    }
}

func item(_ id: String, element: Element = .metal, type: ItemType = .weapon, footprint: [Cell] = [Cell(0, 0)],
          trigger: Trigger = .cooldown, cooldown: Double? = 1.0, effects: [EffectDefinition] = [.init(kind: .damage, amount: 1)],
          bonuses: [Bonus]? = nil, synergies: [Synergy]? = nil, auras: [Aura]? = nil, consumable: Bool? = nil) -> ItemDefinition {
    ItemDefinition(id: id, name: id, flavor: "", element: element, type: type, footprint: footprint, price: nil,
                   trigger: trigger, cooldown: trigger == .cooldown ? cooldown : nil, consumable: consumable,
                   effects: trigger == .passive ? [] : effects, bonuses: bonuses, synergies: synergies, auras: auras, paths: nil)
}

func enemy(_ id: String, health: Double = 100, attack: Double = 1, cooldown: Double = 1, armor: Int? = nil,
           boss: Bool = true, reflect: Reflect? = nil, extra: [EnemyAbility] = []) -> EnemyDefinition {
    EnemyDefinition(id: id, name: id, family: "Test", flavor: "", health: health, armor: armor, boss: boss,
                    mechanic: nil, abilities: [EnemyAbility(kind: .attack, amount: attack, cooldown: cooldown, selfDamage: nil)] + extra,
                    enragePercentPerSecond: nil, reflect: reflect)
}

func open(_ columns: Int = 5, _ rows: Int = 6) -> Backpack {
    Backpack(columns: columns, rows: rows,
             unlocked: Set((0..<columns).flatMap { c in (0..<rows).map { Cell(c, $0) } }))
}

func placed(_ id: Int, _ def: ItemDefinition, at origin: Cell, rotation: Int = 0) -> PlacedItem {
    PlacedItem(id: id, itemID: def.id, footprint: def.footprint, origin: origin, rotation: rotation)
}

/// An offer of a real Item at its shop price.
func offer(_ id: String, content: ContentLibrary = TestContent.library) -> ShopOffer {
    ShopOffer(itemID: id, price: content.price(of: id))
}

extension Run {
    /// A Run set up for a rule test: a new Run from `seed`, then the given changes. Leave a
    /// parameter out to keep what the new Run has.
    /// - `offers`: replaces the shop.
    /// - `encounter`: plans this Fortuitous Encounter for `round`, and clears the enemies.
    /// - `edit`: anything else, applied last.
    static func scenario(_ content: ContentLibrary = TestContent.library, seed: UInt64 = 1, path: String = "sword",
                         round: Int? = nil, stones: Int? = nil, offers: [ShopOffer]? = nil,
                         backpack: Backpack? = nil, storage: [PlacedItem]? = nil, encounter: String? = nil,
                         edit: (inout RunState) -> Void = { _ in }) -> Run {
        var state = Run(content: content, seed: seed, pathID: path).state
        if let round { state.round = round }
        if let stones { state.spiritStones = stones }
        if let offers { state.shop = offers }
        if let backpack { state.backpack = backpack }
        if let storage { state.storage = storage }
        if let encounter {
            state.encounterPlans = [EncounterPlan(round: state.round, encounterID: encounter)]
            state.upcomingEnemies = []
        }
        edit(&state)
        return Run(content: content, state: state)
    }
}
