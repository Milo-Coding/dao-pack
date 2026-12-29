#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// A choice the player can make in a Fortuitous Encounter (GDD 14k, 14n).
public enum EncounterChoice: Hashable, Sendable {
    /// Hermit's Gift: take the free Item at this place in the offer.
    case takeItem(Int)
    /// Hermit's Gift: take the Item one Tier higher at this place, for a health cost.
    case takeCostlyItem(Int)
    /// Spirit Spring: heal to full.
    case drink
    /// Spirit Spring: more maximum health for the rest of the Run.
    case absorb
    /// Ancient Tomb: fight its guardian for the Evolved Item inside.
    case openTomb
    /// Sect Library: learn one Recipe, or sell the scraps when nothing is left to learn.
    case study
    /// Sect Library: learn two Recipes, for a health cost.
    case studyAllNight
    /// Gambling Den: stake this many Spirit Stones.
    case stake(Int)
    /// Take nothing. Always offered.
    case walkOn
}

/// Why an Encounter choice cannot be made now.
public enum EncounterBlock: Hashable, Sendable {
    /// The Item fits neither the Backpack nor the Storage Ring.
    case noRoom
    case notEnoughSpiritStones
}

/// One choice in a Fortuitous Encounter, with what it costs. `Describe.encounterOption` gives
/// its text.
public struct EncounterOption: Hashable, Sendable, Identifiable {
    public var choice: EncounterChoice
    public var id: EncounterChoice { choice }
    /// Why it cannot be chosen now, or nil if it can.
    public var blocked: EncounterBlock?
    /// Health it costs, taken from current health (GDD 14n).
    public var healthCost: Int = 0
    /// True if choosing it ends the Run: it costs all the health left. It can still be chosen.
    public var lethal: Bool = false

    public init(_ choice: EncounterChoice, blocked: EncounterBlock? = nil) {
        self.choice = choice; self.blocked = blocked
    }
}

/// What a Fortuitous Encounter choice did.
public struct EncounterOutcome: Hashable, Sendable {
    /// Ancient Tomb: the fight.
    public var battle: BattleReport?
    /// An Item gained (Hermit's Gift, or the tomb's Evolved Item on a win).
    public var itemID: String?
    public var refinements: [RefinementEvent] = []
    /// Sect Library: the Recipes learned.
    public var revealedRecipeIDs: [String] = []
    /// Health paid for the option (GDD 14n).
    public var healthLost = 0
    /// Spirit Stones gained (negative when lost).
    public var spiritStones = 0
    public var healed = 0
    public var maxHealth = 0
    /// Gambling Den and Ancient Tomb: whether it went the player's way.
    public var won: Bool?
}

// MARK: Fortuitous Encounters

extension Run {
    /// This Round's Fortuitous Encounter, if it has one instead of a battle (GDD 14k).
    public var upcomingEncounter: EncounterDefinition? { encounter(round: state.round) }

    /// The Fortuitous Encounter planned for `round`, past or coming.
    func encounter(round: Int) -> EncounterDefinition? {
        state.encounterPlans.first { $0.round == round }.flatMap { content.encounter($0.encounterID) }
    }

    public var isEncounterRound: Bool { upcomingEncounter != nil }

    /// True if the Fortuitous Encounter can begin: like a battle, it starts from a Legal
    /// Arrangement, since the Ancient Tomb is a fight.
    public var canEnterEncounter: Bool { state.phase == .shop && isEncounterRound && state.backpack.isLegal }

    /// The Encounter being faced.
    public var activeEncounter: EncounterDefinition? { state.activeEncounter.flatMap { content.encounter($0.encounterID) } }

    /// Leaves the shop for this Round's Fortuitous Encounter.
    public mutating func enterEncounter() throws {
        guard state.phase == .shop, upcomingEncounter != nil else { throw RunError.wrongPhase }
        guard state.backpack.isLegal else { throw RunError.illegalArrangement }
        record(.enterEncounter)
        try beginEncounter()
    }

    /// Enters the Encounter without counting it as the player's action: a new Encounter Round
    /// opens straight into it (`startRound`).
    mutating func beginEncounter() throws {
        guard state.phase == .shop, let encounter = upcomingEncounter else { throw RunError.wrongPhase }
        guard state.backpack.isLegal else { throw RunError.illegalArrangement }
        var active = ActiveEncounter(encounterID: encounter.id)
        switch encounter.kind {
        case .gift:
            // Different Items when the pool allows, drawn like the shop.
            let count = Int(encounter.amount ?? 3)
            active.itemIDs = drawShopItems(count)
            // For a health cost: Items one Tier above the best free one (GDD 14n).
            let tier = active.itemIDs.compactMap { content.item($0)?.tier }.max() ?? 1
            if encounter.healthCostPercent != nil, shopPool.contains(where: { $0.tier == tier + 1 }) {
                active.costlyItemIDs = drawShopItems(count, tier: tier + 1)
                // Few Base Items reach the higher Tiers, so Evolved Items of the same Tier fill
                // the places left: the offer never repeats an Item (GDD 14ah).
                var evolved = evolvedForSale.filter { $0.tier == tier + 1 }
                while active.costlyItemIDs.count < count, !evolved.isEmpty {
                    active.costlyItemIDs.append(evolved.remove(at: state.rng.int(below: evolved.count)).id)
                }
            }
        case .tomb:
            let pool = evolvedForSale
            if !pool.isEmpty { active.itemIDs = [pool[state.rng.int(below: pool.count)].id] }
        case .spring, .library, .gamble:
            break
        }
        state.activeEncounter = active
        state.phase = .encounter
    }

    /// The choices in the Fortuitous Encounter being faced, ending with Walk on.
    /// `knownRecipes` are the Recipes the player has discovered, which the Sect Library will
    /// not teach again.
    public func encounterOptions(knownRecipes: Set<String> = []) -> [EncounterOption] {
        guard state.phase == .encounter, let active = state.activeEncounter,
              let encounter = content.encounter(active.encounterID) else { return [] }
        func room(_ id: String) -> EncounterBlock? {
            guard let def = content.item(id) else { return nil }
            return hasRoom(for: def) ? nil : .noRoom
        }
        var options: [EncounterOption] = []
        switch encounter.kind {
        case .gift:
            for (index, id) in active.itemIDs.enumerated() where content.item(id) != nil {
                options.append(EncounterOption(.takeItem(index), blocked: room(id)))
            }
            let cost = giftHealthCost(encounter)
            for (index, id) in active.costlyItemIDs.enumerated() where content.item(id) != nil {
                options.append(costly(EncounterOption(.takeCostlyItem(index), blocked: room(id)), cost: cost))
            }
        case .spring:
            options += [EncounterOption(.drink), EncounterOption(.absorb)]
        case .tomb:
            if let id = active.itemIDs.first, content.item(id) != nil, tombGuardian != nil {
                options.append(EncounterOption(.openTomb, blocked: room(id)))
            }
        case .library:
            options.append(EncounterOption(.study))
            if let cost = encounter.healthCost, recipesToLearn(knownRecipes: knownRecipes).count >= 2 {
                options.append(costly(EncounterOption(.studyAllNight), cost: cost))
            }
        case .gamble:
            for stake in encounter.stakes ?? [] {
                options.append(EncounterOption(.stake(stake), blocked: state.spiritStones >= stake ? nil : .notEnoughSpiritStones))
            }
        }
        options.append(EncounterOption(.walkOn))
        return options
    }

    /// The Item a choice in the Fortuitous Encounter being faced would give, if any: a gift, or
    /// what the Ancient Tomb holds.
    public func encounterItem(_ choice: EncounterChoice) -> ItemDefinition? {
        guard let active = state.activeEncounter else { return nil }
        let ids: [String], index: Int
        switch choice {
        case .takeItem(let i): (ids, index) = (active.itemIDs, i)
        case .takeCostlyItem(let i): (ids, index) = (active.costlyItemIDs, i)
        case .openTomb: (ids, index) = (active.itemIDs, 0)
        default: return nil
        }
        return ids.indices.contains(index) ? content.item(ids[index]) : nil
    }

    /// Resolves a Fortuitous Encounter choice, pays the Round's income and starts the next
    /// Round. An encounter Round counts as cleared. Losing the Ancient Tomb, or paying all the
    /// health left, ends the Run instead (GDD 14n).
    @discardableResult
    public mutating func chooseEncounterOption(_ choice: EncounterChoice, knownRecipes: Set<String> = []) throws -> EncounterOutcome {
        guard state.phase == .encounter, let active = state.activeEncounter,
              let encounter = content.encounter(active.encounterID) else { throw RunError.wrongPhase }
        guard let option = encounterOptions(knownRecipes: knownRecipes).first(where: { $0.choice == choice }),
              option.blocked == nil else { throw RunError.unavailableOption }
        record(.chooseEncounterOption(choice, knownRecipes: knownRecipes))
        var outcome = EncounterOutcome()
        let amount = Int(encounter.amount ?? 0)
        if option.healthCost > 0 {
            outcome.healthLost = min(state.health, option.healthCost)
            state.health -= outcome.healthLost
            if state.health <= 0 {
                state.activeEncounter = nil
                state.phase = .defeat
                return outcome
            }
        }
        switch choice {
        case .takeItem(let index):
            outcome.refinements = gain(active.itemIDs[index]) ?? []
            outcome.itemID = active.itemIDs[index]
        case .takeCostlyItem(let index):
            outcome.refinements = gain(active.costlyItemIDs[index]) ?? []
            outcome.itemID = active.costlyItemIDs[index]
        case .drink:
            outcome.healed = maxHealth - state.health
            state.health = maxHealth
        case .absorb:
            state.bonusMaxHealth += amount
            state.health += amount
            outcome.maxHealth = amount
        case .openTomb:
            guard let guardian = tombGuardian, let reward = active.itemIDs.first else { throw RunError.unavailableOption }
            let report = battle([guardian.id], strength: Double(amount) / 100)
            outcome.battle = report
            outcome.won = report.outcome == .victory
            guard report.outcome == .victory else {
                // Losing the tomb ends the Run like any lost battle (GDD 14n).
                state.activeEncounter = nil
                state.phase = .defeat
                return outcome
            }
            outcome.refinements = gain(reward) ?? []
            outcome.itemID = reward
        case .study, .studyAllNight:
            var left = recipesToLearn(knownRecipes: knownRecipes)
            if left.isEmpty {
                state.spiritStones += amount
                outcome.spiritStones = amount
            } else {
                for _ in 0..<(choice == .studyAllNight ? 2 : 1) where !left.isEmpty {
                    let recipe = left.remove(at: state.rng.int(below: left.count))
                    outcome.revealedRecipeIDs.append(recipe.id)
                    events.append(.revealed(recipeID: recipe.id))
                }
            }
        case .stake(let stake):
            let won = state.rng.int(below: 100) < (encounter.winPercent ?? 50)
            state.spiritStones += won ? stake : -stake
            outcome.spiritStones = won ? stake : -stake
            outcome.won = won
        case .walkOn:
            break
        }
        state.activeEncounter = nil
        state.roundsCleared = state.round
        state.spiritStones += income
        nextRound()
        return outcome
    }

    /// Hermit's Gift: what an Item one Tier higher costs, a share of maximum health.
    func giftHealthCost(_ encounter: EncounterDefinition) -> Int {
        Int((Double(maxHealth) * Double(encounter.healthCostPercent ?? 0) / 100).rounded())
    }

    /// Marks an option's health cost, and whether paying it ends the Run.
    private func costly(_ option: EncounterOption, cost: Int) -> EncounterOption {
        var option = option
        option.healthCost = cost
        option.lethal = cost >= state.health
        return option
    }

    /// The Ancient Tomb's guardian: the Region's signature enemy.
    var tombGuardian: EnemyDefinition? { region.flatMap { content.enemy($0.signatureEnemy) } }

    /// Recipes the Sect Library can teach: undiscovered, and craftable on this Run's Sect.
    public func recipesToLearn(knownRecipes: Set<String>) -> [RecipeDefinition] {
        content.recipes.filter { !knownRecipes.contains($0.id) && isReachable($0.result) }
    }
}
