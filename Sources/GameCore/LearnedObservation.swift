/// What the Learned Play Style sees, as numbers (GDD 14aa, M46). Only what the player sees on
/// screen: never the seed, the coming shops or the Encounter plan. Every Recipe is known, as
/// it is for an Expert.
///
/// Four parts, each with named fields (`LearnedObservation.globalFields` and so on) so the
/// trainer reads them by name:
/// - `global`: the Run as a whole.
/// - `tokens`: one row per offer, owned Item and Encounter option, in pick order, so token
///   `offerSlots + k` is owned pick `k`.
/// - `enemies`: this Round's enemies, then the Rival.
/// - `grid`: per Backpack cell, row by row.
/// Fields named as vocabularies (`item`, `enemy`, ...) hold an index into `LearnedSpace`'s
/// list plus 1, with 0 for none.
public struct LearnedObservation: Hashable, Sendable {
    public var global: [Double]
    public var tokens: [[Double]]
    public var enemies: [[Double]]
    public var grid: [Double]

    /// Bumped whenever a field is added, removed or rescaled, so weights trained on another
    /// encoding are refused.
    public static let version = 1

    static let encounterKinds = ["takeItem", "takeCostlyItem", "drink", "absorb", "openTomb", "study",
                                 "studyAllNight", "stake", "walkOn"]
    static let abilityKinds: [EnemyAbilityKind] = [.attack, .heal, .shield, .poison, .stun, .chill, .weaken]
    static let triggers: [Trigger] = [.cooldown, .battleStart, .passive]

    public static func globalFields(_ space: LearnedSpace) -> [String] {
        var f = ["round", "roundInRegion", "region", "phaseShop", "phaseBreakthrough", "phaseEncounter",
                 "phaseVictory", "phaseOver", "healthShare", "health", "maxHealth", "spiritStones", "income",
                 "rerollCost", "canReroll", "cellPrice", "cellsBought", "buyableCells", "storageUsed", "storageSlots",
                 "pavilionOpen", "encounterRound", "bossRound", "rivalRound", "legal", "shopActions", "capReached",
                 "path", "cultivator", "encounter"]
        f += space.boonIDs.map { "boon_\($0)" }
        f += (0..<space.boonSlots).map { "boonOffer\($0)" }
        for i in 0..<space.encounterSlots {
            f += encounterKinds.map { "option\(i)_\($0)" } + ["option\(i)_healthCost", "option\(i)_lethal", "option\(i)_stake"]
        }
        return f
    }

    public static let tokenFields: [String] = {
        var f = ["present", "item", "inBackpack", "inStorage", "inShop", "inPavilion", "inEncounter", "costly",
                 "column", "row", "rotation", "price", "affordable", "sealed", "illegal", "recipeReady",
                 "tier", "cells", "width", "height", "evolved", "consumable", "cooldown"]
        f += triggers.map { "trigger_\($0.rawValue)" }
        f += ItemType.allCases.map { "type_\($0.rawValue)" }
        f += Element.allCases.map { "element_\($0.rawValue)" }
        f += EffectKind.allCases.map { "base_\($0.rawValue)" }
        f += EffectKind.allCases.map { "live_\($0.rawValue)" }
        f += ["liveCooldown", "livePower", "liveSpeed"]
        return f
    }()

    public static let enemyFields: [String] = {
        ["present", "enemy", "rival", "boss", "health", "armor", "reflect", "enrage"]
            + abilityKinds.map { "ability_\($0.rawValue)" }
    }()

    public static let gridFields = ["unlocked", "buyable", "occupants", "ownedSlot"]

    public static let enemySlots = 4
}

extension LearnedEnvironment {
    public var tokenCount: Int { space.offerSlots + space.ownedSlots + space.encounterSlots }

    public func observation() -> LearnedObservation {
        let run = self.run
        let state = run.state
        let content = run.content
        let analysis = run.analysis
        let maxHealth = Double(analysis.maxHealth)
        func vocab(_ list: [String], _ id: String?) -> Double {
            guard let id, let i = list.firstIndex(of: id) else { return 0 }
            return Double(i + 1)
        }
        func flag(_ b: Bool) -> Double { b ? 1 : 0 }

        // Global.
        var g: [Double] = []
        let phase: (shop: Bool, breakthrough: Bool, encounter: Bool, victory: Bool, over: Bool) = {
            switch state.phase {
            case .shop: return (true, false, false, false, false)
            case .breakthrough: return (false, true, false, false, false)
            case .encounter: return (false, false, true, false, false)
            case .victory: return (false, false, false, true, false)
            case .pavilion, .defeat, .cashedOut: return (false, false, false, false, true)
            }
        }()
        g += [Double(state.round) / Double(max(1, content.balance.rounds)),
              Double(content.roundInRegion(state.round)) / Double(content.roundsPerRegion),
              vocab(space.regionIDs, run.region?.id),
              flag(phase.shop), flag(phase.breakthrough), flag(phase.encounter), flag(phase.victory), flag(phase.over),
              maxHealth > 0 ? Double(state.health) / maxHealth : 0, Double(state.health) / 200, maxHealth / 200,
              Double(state.spiritStones) / 50, Double(run.income) / 20, Double(run.rerollCost) / 10, flag(run.canReroll),
              Double(run.cellPrice) / 20, Double(state.cellsBought) / 20, Double(run.buyableCells.count) / 20,
              Double(run.storage.count) / Double(max(1, run.storageSlots)), Double(run.storageSlots) / 5,
              flag(run.isPavilionOpen), flag(run.isEncounterRound), flag(run.isBossRound), flag(state.upcomingRival != nil),
              flag(state.backpack.isLegal), Double(shopActions) / Double(shopActionCap ?? Self.defaultShopActionCap),
              flag(capReached),
              vocab(space.pathIDs, state.pathID), vocab(space.cultivatorIDs, state.cultivatorID),
              vocab(space.encounterIDs, state.activeEncounter?.encounterID)]
        let boons = Set(state.boonIDs)
        g += space.boonIDs.map { flag(boons.contains($0)) }
        let boonOffers: [String] = { if case .breakthrough(let o) = state.phase { return o } else { return [] } }()
        g += (0..<space.boonSlots).map { $0 < boonOffers.count ? vocab(space.boonIDs, boonOffers[$0]) : 0 }
        let options = run.encounterOptions()
        for i in 0..<space.encounterSlots {
            var kind = Array(repeating: 0.0, count: LearnedObservation.encounterKinds.count)
            var extra = [0.0, 0.0, 0.0]
            if i < options.count {
                let o = options[i]
                let (name, stake) = Self.describe(o.choice)
                if let k = LearnedObservation.encounterKinds.firstIndex(of: name) { kind[k] = 1 }
                extra = [Double(o.healthCost) / 50, flag(o.lethal), Double(stake) / 20]
            }
            g += kind + extra
        }

        // Tokens: offers, owned Items, Encounter options.
        let illegal = Set(state.backpack.illegalItemIDs)
        let ready = Set(run.recipeHints.flatMap(\.instanceIDs))
        let resolved = Dictionary(analysis.items.map { ($0.placed.id, $0) }, uniquingKeysWith: { a, _ in a })
        var tokens: [[Double]] = []
        let offers = run.offers
        for slot in 0..<space.offerSlots {
            guard slot < offers.count, let offer = offers[slot], let def = content.item(offer.itemID) else {
                tokens.append(emptyToken()); continue
            }
            var t = itemToken(def, vocab: vocab)
            set(&t, "inShop", flag(!run.isPavilionOpen)); set(&t, "inPavilion", flag(run.isPavilionOpen))
            set(&t, "price", Double(offer.price) / 20); set(&t, "affordable", flag(offer.price <= state.spiritStones))
            set(&t, "sealed", flag(offer.isSealed))
            set(&t, "recipeReady", flag(!run.recipesCompleted(byBuying: offer.itemID).isEmpty))
            tokens.append(t)
        }
        let owned = self.owned
        for k in 0..<space.ownedSlots {
            guard k < owned.count, let def = content.item(owned[k].itemID) else { tokens.append(emptyToken()); continue }
            let item = owned[k]
            let inBackpack = state.backpack.item(item.id) != nil
            var t = itemToken(def, vocab: vocab)
            set(&t, "inBackpack", flag(inBackpack)); set(&t, "inStorage", flag(!inBackpack))
            if inBackpack {
                set(&t, "column", Double(item.origin.column) / Double(space.columns))
                set(&t, "row", Double(item.origin.row) / Double(space.rows))
            }
            set(&t, "rotation", Double(item.rotation) / 3)
            set(&t, "price", Double(run.sellValue(of: item.id)) / 20)
            set(&t, "illegal", flag(illegal.contains(item.id)))
            set(&t, "recipeReady", flag(ready.contains(item.id)))
            if let r = resolved[item.id] {
                for kind in EffectKind.allCases {
                    let amount = r.effects.filter { $0.kind == kind }.reduce(0) { $0 + $1.amount }
                    set(&t, "live_\(kind.rawValue)", Double(amount) / 50)
                }
                set(&t, "liveCooldown", (r.effectiveCooldownSeconds ?? 0) / 10)
                set(&t, "livePower", r.powerPercent / 100)
                set(&t, "liveSpeed", r.speedPercent / 100)
            }
            tokens.append(t)
        }
        let active = state.activeEncounter
        for i in 0..<space.encounterSlots {
            var itemID: String?
            var costly = false
            if i < options.count, let active {
                switch options[i].choice {
                case .takeItem(let j): itemID = active.itemIDs.indices.contains(j) ? active.itemIDs[j] : nil
                case .takeCostlyItem(let j):
                    itemID = active.costlyItemIDs.indices.contains(j) ? active.costlyItemIDs[j] : nil
                    costly = true
                case .openTomb: itemID = active.itemIDs.first
                default: break
                }
            }
            guard let itemID, let def = content.item(itemID) else { tokens.append(emptyToken()); continue }
            var t = itemToken(def, vocab: vocab)
            set(&t, "inEncounter", 1); set(&t, "costly", flag(costly))
            set(&t, "recipeReady", flag(!run.recipesCompleted(byBuying: itemID).isEmpty))
            tokens.append(t)
        }

        // Enemies, then the Rival (only who they are: their Backpack is shown after the battle).
        var enemies: [[Double]] = []
        let width = LearnedObservation.enemyFields.count
        for i in 0..<(LearnedObservation.enemySlots - 1) {
            guard i < state.upcomingEnemies.count, let def = content.enemy(state.upcomingEnemies[i]) else {
                enemies.append(Array(repeating: 0, count: width)); continue
            }
            let baseID = String(state.upcomingEnemies[i].split(separator: "@").first ?? "")
            var e = [1, vocab(space.enemyIDs, baseID), 0, flag(def.boss ?? false), def.health / 1000,
                     Double(def.armor ?? 0) / 20, Double(def.reflect?.burnPercent ?? 0) / 100,
                     (def.enragePercentPerSecond ?? 0) / 10]
            for kind in LearnedObservation.abilityKinds {
                let perSecond = def.abilities.filter { $0.kind == kind }.reduce(0.0) { $0 + $1.amount / max(0.1, $1.cooldown) }
                e.append(perSecond / 10)
            }
            enemies.append(e)
        }
        var rival = Array(repeating: 0.0, count: width)
        if let id = state.upcomingRival { rival[0] = 1; rival[2] = vocab(space.cultivatorIDs, id) }
        enemies.append(rival)

        // Grid.
        var grid: [Double] = []
        let buyable = Set(run.buyableCells)
        let backpackOwned = Array(owned.prefix(state.backpack.items.count))
        var occupants: [Cell: [Int]] = [:]
        for (k, item) in backpackOwned.enumerated() { for cell in item.cells { occupants[cell, default: []].append(k) } }
        for row in 0..<space.rows {
            for column in 0..<space.columns {
                let cell = Cell(column, row)
                let here = occupants[cell] ?? []
                grid += [flag(state.backpack.isUnlocked(cell)), flag(buyable.contains(cell)), Double(here.count) / 2,
                         here.first.map { Double($0 + 1) } ?? 0]
            }
        }
        return LearnedObservation(global: g, tokens: tokens, enemies: enemies, grid: grid)
    }

    private static let tokenIndex: [String: Int] = Dictionary(
        uniqueKeysWithValues: LearnedObservation.tokenFields.enumerated().map { ($1, $0) })

    private func set(_ t: inout [Double], _ field: String, _ value: Double) {
        t[Self.tokenIndex[field]!] = value
    }

    private func emptyToken() -> [Double] { Array(repeating: 0, count: LearnedObservation.tokenFields.count) }

    /// The parts of a token that come from the Item's rules alone.
    private func itemToken(_ def: ItemDefinition, vocab: ([String], String?) -> Double) -> [Double] {
        var t = emptyToken()
        set(&t, "present", 1)
        set(&t, "item", vocab(space.itemIDs, def.id))
        set(&t, "tier", Double(def.tier) / 6)
        set(&t, "cells", Double(def.footprint.count) / 9)
        set(&t, "width", Double((def.footprint.map(\.column).max() ?? 0) + 1) / Double(space.columns))
        set(&t, "height", Double((def.footprint.map(\.row).max() ?? 0) + 1) / Double(space.rows))
        set(&t, "evolved", def.isEvolved ? 1 : 0)
        set(&t, "consumable", (def.consumable ?? false) ? 1 : 0)
        set(&t, "cooldown", (def.cooldown ?? 0) / 10)
        set(&t, "trigger_\(def.trigger.rawValue)", 1)
        set(&t, "type_\(def.type.rawValue)", 1)
        set(&t, "element_\(def.element.rawValue)", 1)
        for kind in EffectKind.allCases {
            let amount = def.effects.filter { $0.kind == kind }.reduce(0.0) { $0 + ($1.amount ?? 1) }
            set(&t, "base_\(kind.rawValue)", amount)
        }
        return t
    }

    /// An Encounter choice's kind name and stake.
    static func describe(_ choice: EncounterChoice) -> (String, Int) {
        switch choice {
        case .takeItem: return ("takeItem", 0)
        case .takeCostlyItem: return ("takeCostlyItem", 0)
        case .drink: return ("drink", 0)
        case .absorb: return ("absorb", 0)
        case .openTomb: return ("openTomb", 0)
        case .study: return ("study", 0)
        case .studyAllNight: return ("studyAllNight", 0)
        case .stake(let s): return ("stake", s)
        case .walkOn: return ("walkOn", 0)
        }
    }
}
