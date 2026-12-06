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
    /// Version 2 (M46 step 4) adds each Item's auras, synergies, own bonuses, effect targets and
    /// conditions, Recipe partners and what it reaches in the Backpack: version 1 showed Echo
    /// Scroll as a scroll with no damage, and Arcane Focus as a charm with no effects.
    public static let version = 2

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
        // Version 2: the rules that work through other Items.
        f += tagNames.map { "effectTag_\($0)" }
        f += conditions.map { "cond_\($0.rawValue)" } + ["limitedEffects", "everyN"]
        f += BonusStat.allCases.map { "bonus_\($0.rawValue)" }
        f += relations.map { "synergy_\($0.rawValue)" } + BonusStat.allCases.map { "synergyStat_\($0.rawValue)" }
            + tagNames.map { "synergyTag_\($0)" } + ["synergyPerMatch"]
        f += relations.map { "aura_\($0.rawValue)" } + BonusStat.allCases.map { "auraStat_\($0.rawValue)" }
            + tagNames.map { "auraTag_\($0)" }
        f += ["recipeVessel", "recipeReagent", "recipeResultTier", "partnerOwned", "partnerOffered",
              "liveReachOut", "liveReachIn"]
        return f
    }()

    /// Every tag a rule can name: the Elements, then the Types.
    static let tagNames: [String] = Element.allCases.map(\.rawValue) + ItemType.allCases.map(\.rawValue)
    static let relations: [Relation] = [.adjacent, .sameRow, .sameColumn, .corner]
    static let conditions: [EffectCondition] = [.onHit, .belowHalf]

    /// A bonus amount on about the same scale as the effect amounts: percents and flat health
    /// over 100, income over 5, burn stacks over 10, and multiples of a stat as they are.
    static func scaled(_ bonus: Bonus) -> Double {
        switch bonus.stat {
        case .power, .speed, .maxHealth: return bonus.amount / 100
        case .income: return bonus.amount / 5
        case .burn: return bonus.amount / 10
        case .damage, .shield, .heal: return bonus.amount
        }
    }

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
        let ownedCounts = Dictionary(self.owned.map { ($0.itemID, 1) }, uniquingKeysWith: +)
        let offerCounts = Dictionary(offers.compactMap { $0.map { ($0.itemID, 1) } }, uniquingKeysWith: +)
        for slot in 0..<space.offerSlots {
            guard slot < offers.count, let offer = offers[slot], let def = content.item(offer.itemID) else {
                tokens.append(emptyToken()); continue
            }
            var t = itemToken(def, vocab: vocab)
            set(&t, "inShop", flag(!run.isPavilionOpen)); set(&t, "inPavilion", flag(run.isPavilionOpen))
            set(&t, "price", Double(offer.price) / 20); set(&t, "affordable", flag(offer.price <= state.spiritStones))
            set(&t, "sealed", flag(offer.isSealed))
            set(&t, "recipeReady", flag(!run.recipesCompleted(byBuying: offer.itemID).isEmpty))
            setPartners(&t, itemID: offer.itemID, ownedCounts: ownedCounts, offerCounts: offerCounts,
                        isOwned: false, isOffer: true)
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
            setPartners(&t, itemID: item.itemID, ownedCounts: ownedCounts, offerCounts: offerCounts,
                        isOwned: true, isOffer: false)
            if inBackpack {
                // The Items its rules boost or fire, and the Items boosting or firing it, as the
                // selection highlight shows them.
                let reach = SelectionReach(selected: item.id, backpack: state.backpack, analysis: analysis,
                                           content: content, pathID: state.pathID)
                set(&t, "liveReachOut", Double(reach.outgoing.count) / 5)
                set(&t, "liveReachIn", Double(reach.incoming.count) / 5)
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
            setPartners(&t, itemID: itemID, ownedCounts: ownedCounts, offerCounts: offerCounts,
                        isOwned: false, isOffer: false)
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
        // Version 2.
        func add(_ field: String, _ value: Double) { t[Self.tokenIndex[field]!] += value }
        for effect in def.effects {
            if let tag = effect.tag { add("effectTag_\(tag.description)", 1) }
            if let condition = effect.condition { add("cond_\(condition.rawValue)", 1) }
            if effect.limit != nil { add("limitedEffects", 1) }
            if let every = effect.every, every > 1 { add("everyN", 1 / Double(every)) }
        }
        for bonus in def.bonuses ?? [] { add("bonus_\(bonus.stat.rawValue)", LearnedObservation.scaled(bonus)) }
        for synergy in def.synergies ?? [] {
            add("synergy_\(synergy.relation.rawValue)", 1)
            add("synergyStat_\(synergy.bonus.stat.rawValue)", LearnedObservation.scaled(synergy.bonus))
            if let tag = synergy.tag { add("synergyTag_\(tag.description)", 1) }
            if synergy.perMatch ?? false { add("synergyPerMatch", 1) }
        }
        for aura in def.auras ?? [] {
            add("aura_\(aura.relation.rawValue)", 1)
            add("auraStat_\(aura.bonus.stat.rawValue)", LearnedObservation.scaled(aura.bonus))
            add("auraTag_\(aura.tag.description)", 1)
        }
        let recipes = run.content.recipes
        set(&t, "recipeVessel", Double(recipes.filter { $0.vessel == def.id }.count) / 3)
        set(&t, "recipeReagent", Double(recipes.filter { $0.reagent == def.id }.count) / 3)
        let resultTier = recipes.filter { $0.vessel == def.id || $0.reagent == def.id }
            .compactMap { run.content.item($0.result)?.tier }.max() ?? 0
        set(&t, "recipeResultTier", Double(resultTier) / 6)
        return t
    }

    /// The other ingredient of each Recipe the Item is in (itself, for a Recipe of two copies).
    private func recipePartners(_ itemID: String) -> Set<String> {
        var partners: Set<String> = []
        for recipe in run.content.recipes {
            if recipe.vessel == itemID { partners.insert(recipe.reagent) }
            if recipe.reagent == itemID { partners.insert(recipe.vessel) }
        }
        return partners
    }

    /// Sets whether a Recipe partner of the token's Item is owned or on offer, not counting the
    /// token's own copy.
    private func setPartners(_ t: inout [Double], itemID: String, ownedCounts: [String: Int], offerCounts: [String: Int],
                             isOwned: Bool, isOffer: Bool) {
        let partners = recipePartners(itemID)
        func has(_ counts: [String: Int], _ id: String, minus own: Bool) -> Bool {
            (counts[id] ?? 0) - (own && id == itemID ? 1 : 0) > 0
        }
        set(&t, "partnerOwned", flag(partners.contains { has(ownedCounts, $0, minus: isOwned) }))
        set(&t, "partnerOffered", flag(partners.contains { has(offerCounts, $0, minus: isOffer) }))
    }

    private func flag(_ b: Bool) -> Double { b ? 1 : 0 }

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
