import Foundation
@testable import GameCore

enum TestContent {
    static let directory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Content")

    /// The real content in `Content/`, loaded once.
    static let library: ContentLibrary = try! ContentLibrary.load(from: directory)

    /// A library with the real balance and the given Items and enemies, for focused rule tests.
    static func custom(items: [ItemDefinition], enemies: [EnemyDefinition] = [], recipes: [RecipeDefinition] = [],
                       tweak: (inout BalanceConfig) -> Void = { _ in }) -> ContentLibrary {
        var balance = library.balance
        tweak(&balance)
        return ContentLibrary(items: items, enemies: enemies, regions: library.regions,
                              boons: library.boons, paths: library.paths, cosmetics: library.cosmetics,
                              recipes: recipes, patterns: library.patterns, encounters: library.encounters,
                              skins: library.skins, balance: balance)
    }
}

func item(_ id: String, element: Element = .metal, type: ItemType = .weapon, footprint: [Cell] = [Cell(0, 0)],
          trigger: Trigger = .cooldown, cooldown: Double? = 1.0, effects: [EffectDefinition] = [.init(kind: .damage, amount: 10)],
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
