import Foundation

/// One Item offered in the shop.
public struct ShopOffer: Codable, Hashable, Sendable {
    public var itemID: String
    public var price: Int
    /// Sealed by the player: kept through rerolls and new Rounds (GDD 14j).
    public var sealed: Bool

    public init(itemID: String, price: Int, sealed: Bool = false) {
        self.itemID = itemID; self.price = price; self.sealed = sealed
    }

    public var isSealed: Bool { sealed }

    /// Saves from before M11 have no Seal.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        itemID = try c.decode(String.self, forKey: .itemID)
        price = try c.decode(Int.self, forKey: .price)
        sealed = try c.decodeIfPresent(Bool.self, forKey: .sealed) ?? false
    }
}

public enum RunPhase: Codable, Hashable, Sendable {
    /// Shop and arrange.
    case shop
    /// Pick one of the offered Boon ids. Also follows each Endless Boss, without new cells.
    case breakthrough(offers: [String])
    /// Facing this Round's Fortuitous Encounter, in place of a battle (GDD 14k). Its options
    /// are in `Run.encounterOptions`.
    case encounter
    /// The Treasure Pavilion as a separate step after a Boss, before M17. Only old saves are
    /// in it: resuming one moves on to the Boons, and the Pavilion opens in the next shop.
    case pavilion
    /// Boss 3 is beaten: Cash Out or continue into Endless.
    case victory
    case defeat
    /// The player Cashed Out, after Boss 3 or after any Endless Round.
    case cashedOut
}

public enum RunError: Error, Equatable {
    case wrongPhase
    case notEnoughSpiritStones
    case noRoom
    case soldOut
    case unknownItem
    case blocked
    case unknownBoon
    case cannotCashOut
    /// The Fortuitous Encounter option is unknown or cannot be chosen now.
    case unavailableOption
    /// The Backpack is not a Legal Arrangement, so the battle cannot start.
    case illegalArrangement
    /// Every Storage Ring slot is taken.
    case storageFull
    /// Part of the Item would fall outside the grid.
    case offGrid
    /// The cell is not for sale: already unlocked, not a buyable cell, or touching no unlocked cell.
    case cellNotForSale
    /// Every shop slot holds a Sealed offer, so a reroll would change nothing.
    case allSealed
}

/// Everything about a Run in progress. Codable so it can be saved and resumed.
///
/// Only GameCore changes it: the app and the Simulator act through `Run`. Older saves are
/// migrated in `init(from:)` and nowhere else, so rules never fall back for missing fields.
public struct RunState: Codable, Hashable, Sendable {
    public internal(set) var seed: UInt64
    public internal(set) var rng: SeededGenerator
    public internal(set) var pathID: String
    public internal(set) var round: Int
    public internal(set) var phase: RunPhase
    public internal(set) var health: Int
    public internal(set) var spiritStones: Int
    public internal(set) var backpack: Backpack
    /// Nil entries were bought this Round.
    public internal(set) var shop: [ShopOffer?]
    public internal(set) var rerollsThisRound: Int
    public internal(set) var boonIDs: [String]
    /// Enemy ids for this Round's battle, picked at the start of the Round.
    public internal(set) var upcomingEnemies: [String]
    public internal(set) var nextInstanceID: Int
    /// The last battle fought, nil before the first.
    public internal(set) var lastBattle: BattleReport?
    /// Total battle seconds so far, used by the Simulator to estimate Run length.
    public internal(set) var battleSeconds: Double
    /// Item ids the shop may offer, fixed when the Run starts. Nil means every Item.
    public internal(set) var itemPool: [String]?
    /// Bosses beaten in this Run.
    public internal(set) var bossesDefeated: Int = 0
    /// True once the Run has continued into Endless.
    public internal(set) var endless: Bool = false
    /// The last Round won.
    public internal(set) var roundsCleared: Int = 0
    /// Items in the Storage Ring (GDD section 3).
    public internal(set) var storage: [PlacedItem] = []
    /// The Run's Region for each slot, picked when the Run starts (GDD section 2).
    public internal(set) var regionIDs: [String] = []
    /// The Region of each Endless pass, picked by the seed as the pass begins, and the
    /// Ascendant Boss that ends it (GDD 14p).
    public internal(set) var endlessRegionIDs: [String] = []
    public internal(set) var endlessBossIDs: [String] = []
    /// Backpack cells bought in the shop this Run.
    public internal(set) var cellsBought: Int = 0
    /// Each Region pass's Fortuitous Encounter, planned as the pass begins (GDD 14k).
    public internal(set) var encounterPlans: [EncounterPlan] = []
    /// The Fortuitous Encounter being faced, while the phase is `.encounter`.
    public internal(set) var activeEncounter: ActiveEncounter?
    /// The Treasure Pavilion's offers (GDD 14n): drawn after a Boss, shown in place of the
    /// shop at the start of the next Round until one is bought or the player Passes. Nil
    /// when the Pavilion is closed.
    public internal(set) var pavilion: [ShopOffer?]?
    /// Maximum health gained outside Items and Boons (Spirit Spring).
    public internal(set) var bonusMaxHealth: Int = 0
}

extension RunState {
    /// Reads a save. Fields added after a save was written get their starting values, so an
    /// outdated save can still be read for its partial rewards (`RunSave.load`).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        seed = try c.decode(UInt64.self, forKey: .seed)
        rng = try c.decode(SeededGenerator.self, forKey: .rng)
        pathID = try c.decode(String.self, forKey: .pathID)
        round = try c.decode(Int.self, forKey: .round)
        phase = try c.decode(RunPhase.self, forKey: .phase)
        health = try c.decode(Int.self, forKey: .health)
        spiritStones = try c.decode(Int.self, forKey: .spiritStones)
        backpack = try c.decode(Backpack.self, forKey: .backpack)
        shop = try c.decode([ShopOffer?].self, forKey: .shop)
        rerollsThisRound = try c.decode(Int.self, forKey: .rerollsThisRound)
        boonIDs = try c.decode([String].self, forKey: .boonIDs)
        upcomingEnemies = try c.decode([String].self, forKey: .upcomingEnemies)
        nextInstanceID = try c.decode(Int.self, forKey: .nextInstanceID)
        lastBattle = try c.decodeIfPresent(BattleReport.self, forKey: .lastBattle)
        battleSeconds = try c.decode(Double.self, forKey: .battleSeconds)
        itemPool = try c.decodeIfPresent([String].self, forKey: .itemPool)
        bossesDefeated = try c.decodeIfPresent(Int.self, forKey: .bossesDefeated) ?? 0
        endless = try c.decodeIfPresent(Bool.self, forKey: .endless) ?? false
        // Saves from before M7 did not store it: the Round in hand counts once it is won.
        roundsCleared = try c.decodeIfPresent(Int.self, forKey: .roundsCleared) ?? {
            switch phase {
            case .victory, .breakthrough, .pavilion: return round
            default: return max(0, round - 1)
            }
        }()
        storage = try c.decodeIfPresent([PlacedItem].self, forKey: .storage) ?? []
        regionIDs = try c.decodeIfPresent([String].self, forKey: .regionIDs) ?? []
        endlessRegionIDs = try c.decodeIfPresent([String].self, forKey: .endlessRegionIDs) ?? []
        endlessBossIDs = try c.decodeIfPresent([String].self, forKey: .endlessBossIDs) ?? []
        cellsBought = try c.decodeIfPresent(Int.self, forKey: .cellsBought) ?? 0
        encounterPlans = try c.decodeIfPresent([EncounterPlan].self, forKey: .encounterPlans) ?? []
        activeEncounter = try c.decodeIfPresent(ActiveEncounter.self, forKey: .activeEncounter)
        pavilion = try c.decodeIfPresent([ShopOffer?].self, forKey: .pavilion)
        bonusMaxHealth = try c.decodeIfPresent(Int.self, forKey: .bonusMaxHealth) ?? 0
    }
}

/// Where and what a Region pass's Fortuitous Encounter is.
public struct EncounterPlan: Codable, Hashable, Sendable {
    public var round: Int
    public var encounterID: String

    public init(round: Int, encounterID: String) { self.round = round; self.encounterID = encounterID }
}

/// A Fortuitous Encounter in progress, with what it offers.
public struct ActiveEncounter: Codable, Hashable, Sendable {
    public var encounterID: String
    /// Hermit's Gift: the Base Items to pick from. Ancient Tomb: the Evolved Item inside.
    public var itemIDs: [String]
    /// Hermit's Gift: Base Items one Tier higher, chosen for a health cost (GDD 14n).
    public var costlyItemIDs: [String]

    public init(encounterID: String, itemIDs: [String] = [], costlyItemIDs: [String] = []) {
        self.encounterID = encounterID; self.itemIDs = itemIDs; self.costlyItemIDs = costlyItemIDs
    }

    /// Saves from before M17 have no costly Items.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        encounterID = try c.decode(String.self, forKey: .encounterID)
        itemIDs = try c.decode([String].self, forKey: .itemIDs)
        costlyItemIDs = try c.decodeIfPresent([String].self, forKey: .costlyItemIDs) ?? []
    }
}

/// One choice in a Fortuitous Encounter, with its cost and odds in plain words.
public struct EncounterOption: Hashable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var detail: String
    /// Why it cannot be chosen now, or nil if it can.
    public var unavailable: String?
    /// Health it costs, taken from current health (GDD 14n).
    public var healthCost: Int = 0
    /// True if choosing it ends the Run: it costs all the health left. It can still be chosen.
    public var lethal: Bool = false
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

/// A Recipe crafted as the result of an action (GDD section 5).
public struct RefinementEvent: Hashable, Sendable {
    /// The Evolved Item made.
    public var itemID: String
    public var instanceID: Int
    public var recipeID: String
    /// True if there was no room in the Backpack, so the Evolved Item went to the Storage Ring.
    public var stored: Bool

    public init(itemID: String, instanceID: Int, recipeID: String, stored: Bool = false) {
        self.itemID = itemID; self.instanceID = instanceID; self.recipeID = recipeID; self.stored = stored
    }
}

/// A Recipe whose two ingredients are both in the Backpack but not crafted: apart, or side by
/// side with no room anywhere for the result. The app shows it as a hint (a "?" for
/// undiscovered Recipes, or "no room", GDD section 5 and 14k).
public struct RecipeHint: Hashable, Sendable {
    public var recipeID: String
    /// One instance of each ingredient.
    public var instanceIDs: [Int]
    /// The ingredients sit side by side, but the result fits neither the Backpack nor the
    /// Storage Ring, so the Recipe waits.
    public var noRoom: Bool

    public init(recipeID: String, instanceIDs: [Int], noRoom: Bool = false) {
        self.recipeID = recipeID; self.instanceIDs = instanceIDs; self.noRoom = noRoom
    }
}

/// The Run rules (GDD sections 2, 5, 7 and 9). The app and Simulator drive a Run only
/// through these methods.
public struct Run: Sendable {
    public let content: ContentLibrary
    public private(set) var state: RunState

    // MARK: Start and resume

    /// `unlockedItemIDs` limits the shop to unlocked Items; nil offers every Item.
    public init(content: ContentLibrary, seed: UInt64, pathID: String = "sword", unlockedItemIDs: Set<String>? = nil) {
        self.content = content
        let b = content.balance
        self.state = RunState(
            seed: seed, rng: SeededGenerator(seed: seed), pathID: pathID, round: 1, phase: .shop,
            health: b.baseMaxHealth, spiritStones: b.startingSpiritStones,
            backpack: Backpack(columns: b.backpackColumns, rows: b.backpackRows, unlocked: Set(b.startingCells)),
            shop: [], rerollsThisRound: 0, boonIDs: [], upcomingEnemies: [], nextInstanceID: 1,
            lastBattle: nil, battleSeconds: 0,
            itemPool: unlockedItemIDs.map { ids in content.shopItems.map(\.id).filter(ids.contains) },
            bossesDefeated: 0)
        // One Region per slot. The generator is only used when a slot has a choice.
        state.regionIDs = content.regionSlots.map { slot in
            slot.count == 1 ? slot[0].id : slot[Int.random(in: 0..<slot.count, using: &state.rng)].id
        }
        startRound()
    }

    public init(content: ContentLibrary, state: RunState) {
        self.content = content
        self.state = state
        // A save from before M17 waiting in the separate Pavilion: its offers open in the next
        // Round's shop instead (GDD 14n).
        if state.phase == .pavilion {
            if pavilionOffers.allSatisfy({ $0 == nil }) { self.state.pavilion = nil }
            offerBoons()
        }
    }

    // MARK: Derived values

    public var path: PathDefinition? { content.path(state.pathID) }
    public var boons: [BoonDefinition] { state.boonIDs.compactMap(content.boon) }
    public var modifiers: RunModifiers {
        var m = RunModifiers(path: path, boons: boons, balance: content.balance)
        m.maxHealth += Double(state.bonusMaxHealth)
        return m
    }

    public var analysis: BuildAnalysis {
        BuildAnalysis(backpack: state.backpack, content: content, pathID: state.pathID, modifiers: modifiers)
    }

    public var maxHealth: Int { analysis.maxHealth }

    /// The Run's Region for each slot.
    public var regionIDs: [String] { state.regionIDs + state.endlessRegionIDs }

    /// The Region this Round belongs to.
    public var region: RegionDefinition? { content.region(round: state.round, regionIDs: regionIDs) }

    /// What the next bought cell costs.
    public var cellPrice: Int { content.cellPrice(bought: state.cellsBought) }

    /// Locked cells that can be bought now: buyable cells inside this Run's Backpack, touching
    /// an unlocked cell. A corner waits until its side's Breakthrough column is unlocked (GDD 14w).
    /// Runs saved on an older, smaller grid only see the cells that fit.
    public var buyableCells: [Cell] {
        let backpack = state.backpack
        let b = content.balance
        var waiting = Set<Cell>()
        for (index, gated) in (b.buyableAfterBreakthrough ?? []).enumerated() {
            let column = index < b.breakthroughUnlocks.count ? b.breakthroughUnlocks[index] : []
            if !column.allSatisfy(backpack.isUnlocked) { waiting.formUnion(gated) }
        }
        return (b.buyableCells ?? []).filter { cell in
            backpack.contains(cell) && !waiting.contains(cell) && !backpack.isUnlocked(cell)
                && cell.orthogonalNeighbors.contains(where: backpack.isUnlocked)
        }.sorted()
    }

    public var isBossRound: Bool {
        state.upcomingEnemies.contains { content.enemy($0)?.boss ?? false }
    }

    public var freeRerollsPerRound: Int { content.balance.freeRerollsPerRound + modifiers.freeRerolls }

    /// Free rerolls first, then 1, 2, 3... Spirit Stones within a Round (GDD section 9).
    public var rerollCost: Int { max(0, state.rerollsThisRound - freeRerollsPerRound + 1) }

    public var income: Int {
        content.balance.incomeBase + content.balance.incomePerRound * state.round + analysis.incomeBonus
    }

    /// True once the Run has ended in a defeat or a Cash Out. Beating Boss 3 is not the end:
    /// the player still chooses between Cash Out and Endless.
    public var isOver: Bool { state.phase == .defeat || state.phase == .cashedOut }

    public var isEndless: Bool { state.endless }

    /// True once Boss 3 is beaten, whatever happens in Endless after.
    public var hasWon: Bool { roundsCleared >= content.balance.rounds }

    /// The last Round won.
    public var roundsCleared: Int { state.roundsCleared }

    /// Cash Out is offered after Boss 3 and after any Endless Round (GDD section 2).
    public var canCashOut: Bool {
        switch state.phase {
        case .victory: return true
        case .shop, .breakthrough, .pavilion: return isEndless
        case .encounter, .defeat, .cashedOut: return false
        }
    }

    /// How the Run ended, for rewards, or nil while it goes on.
    public var ending: RunEnding? {
        switch state.phase {
        case .defeat: return .defeat
        case .cashedOut: return .cashOut
        default: return nil
        }
    }

    /// Recipes whose ingredients are both in the Backpack but not crafted, in content order.
    /// A pair waiting side by side for room comes first, as a "no room" hint.
    public var recipeHints: [RecipeHint] {
        let items = state.backpack.items.sorted { $0.id < $1.id }
        let legal = legalItems
        return recipes(within: Set(items.map(\.itemID))).compactMap { recipe in
            if let (a, b) = adjacentPairs(recipe, among: legal).first {
                return RecipeHint(recipeID: recipe.id, instanceIDs: [a.id, b.id], noRoom: true)
            }
            guard let (a, b) = Self.pairs(recipe, among: items).first else { return nil }
            return RecipeHint(recipeID: recipe.id, instanceIDs: [a.id, b.id])
        }
    }

    /// Recipes whose ingredients the player would own both of after buying `itemID`: the
    /// other ingredient is in the Backpack or the Storage Ring (one copy already owned, for a
    /// Recipe that takes two copies). The shop marks such offers.
    public func recipesCompleted(byBuying itemID: String) -> [String] {
        let owned = (state.backpack.items + storage).map(\.itemID)
        return content.recipes(using: itemID).filter { recipe in
            var other = recipe.ingredients
            other.remove(at: other.firstIndex(of: itemID)!)
            return owned.contains(other[0])
        }.map(\.id)
    }

    /// Items in the Storage Ring, oldest first.
    public var storage: [PlacedItem] { state.storage }

    public var storageSlots: Int { content.balance.storageRingSlots ?? 3 }

    public var storageHasRoom: Bool { storage.count < storageSlots }

    /// True if the battle can start: the Backpack is a Legal Arrangement (GDD section 3).
    public var canFight: Bool { state.phase == .shop && !isEncounterRound && state.backpack.isLegal }

    /// An owned Item, in the Backpack or the Storage Ring.
    public func ownedItem(_ id: Int) -> PlacedItem? { state.backpack.item(id) ?? storage.first { $0.id == id } }

    // MARK: Shop

    /// True while the Treasure Pavilion fills the shop (GDD 14n).
    public var isPavilionOpen: Bool { state.phase == .shop && state.pavilion != nil }

    /// What the shop strip offers now: the Treasure Pavilion's Evolved Items while it is open,
    /// else the shop. Slots are the same for buying.
    public var offers: [ShopOffer?] { isPavilionOpen ? pavilionOffers : state.shop }

    /// False when every shop slot holds a Sealed offer, or while the Treasure Pavilion is open
    /// (its button is Pass instead).
    public var canReroll: Bool {
        !isPavilionOpen && !(state.shop.count == content.balance.shopSize && state.shop.allSatisfy { $0?.isSealed ?? false })
    }

    /// Turns down the Treasure Pavilion and draws the ordinary shop. Free, and not a reroll.
    public mutating func passPavilion() throws {
        guard isPavilionOpen else { throw RunError.wrongPhase }
        closePavilion()
    }

    private mutating func closePavilion() {
        state.pavilion = nil
        rollShop()
    }

    /// Seals or unseals a shop offer (GDD 14j). Free and unlimited. Treasure Pavilion offers
    /// cannot be Sealed.
    public mutating func toggleSeal(slot: Int) throws {
        guard state.phase == .shop, !isPavilionOpen else { throw RunError.wrongPhase }
        guard state.shop.indices.contains(slot), let offer = state.shop[slot] else { throw RunError.soldOut }
        state.shop[slot]?.sealed = !offer.isSealed
    }

    public mutating func reroll() throws {
        guard state.phase == .shop, !isPavilionOpen else { throw RunError.wrongPhase }
        guard canReroll else { throw RunError.allSealed }
        let cost = rerollCost
        guard state.spiritStones >= cost else { throw RunError.notEnoughSpiritStones }
        state.spiritStones -= cost
        state.rerollsThisRound += 1
        rollShop()
    }

    /// Buys a shop offer and places it in the first free spot it fits, else in the Storage
    /// Ring. Used by the AutoPlayer; the app buys by dragging (`buy(slot:at:rotation:)`).
    @discardableResult
    public mutating func buy(slot: Int) throws -> [RefinementEvent] {
        let (_, def) = try checkOffer(slot)
        if let fit = state.backpack.firstFit(footprint: def.footprint) {
            return try buy(slot: slot, at: fit.origin, rotation: fit.rotation)
        }
        if storageHasRoom { return try buyToStorage(slot: slot) }
        throw RunError.noRoom
    }

    /// Buys a shop offer dropped on the Backpack at `origin` with `rotation`. Like any free
    /// move it may land over another Item or on locked cells (GDD section 3, ADR 0005).
    @discardableResult
    public mutating func buy(slot: Int, at origin: Cell, rotation: Int = 0) throws -> [RefinementEvent] {
        let (offer, def) = try checkOffer(slot)
        let instance = PlacedItem(id: state.nextInstanceID, itemID: def.id, footprint: def.footprint,
                                  origin: origin, rotation: (rotation % 4 + 4) % 4)
        do { try state.backpack.placeFreely(instance) } catch { throw RunError.offGrid }
        state.nextInstanceID += 1
        pay(offer, slot: slot)
        return refineAll()
    }

    /// Buys a shop offer into the Storage Ring.
    @discardableResult
    public mutating func buyToStorage(slot: Int, rotation: Int = 0) throws -> [RefinementEvent] {
        let (offer, def) = try checkOffer(slot)
        guard storageHasRoom else { throw RunError.storageFull }
        let instance = PlacedItem(id: takeInstanceID(), itemID: def.id, footprint: def.footprint,
                                  origin: Cell(0, 0), rotation: (rotation % 4 + 4) % 4)
        state.storage = storage + [instance]
        pay(offer, slot: slot)
        return refineAll()
    }

    /// Sells an Item from the Backpack or the Storage Ring for half its cost.
    public mutating func sell(_ instanceID: Int) throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard let item = takeOwned(instanceID) else { throw RunError.unknownItem }
        state.spiritStones += content.sellValue(of: item.itemID)
        // Selling can free room for a waiting Recipe's result.
        _ = refineAll()
    }

    public func sellValue(of instanceID: Int) -> Int {
        guard let item = ownedItem(instanceID) else { return 0 }
        return content.sellValue(of: item.itemID)
    }

    /// Buys a locked cell of the Backpack (GDD section 9). It stays unlocked for the Run.
    public mutating func buyCell(_ cell: Cell) throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard buyableCells.contains(cell) else { throw RunError.cellNotForSale }
        let price = cellPrice
        guard state.spiritStones >= price else { throw RunError.notEnoughSpiritStones }
        state.spiritStones -= price
        state.cellsBought += 1
        state.backpack.unlock([cell])
        _ = refineAll()
    }

    // MARK: Arrange

    /// Moves an Item anywhere on the grid; the Backpack may become illegal (ADR 0005). An
    /// Item in the Storage Ring moves out of it. Returns any Refinements, since a move can
    /// make Recipe ingredients adjacent.
    @discardableResult
    public mutating func move(_ instanceID: Int, to origin: Cell, rotation: Int? = nil) throws -> [RefinementEvent] {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        if let stored = storage.first(where: { $0.id == instanceID }) {
            var item = stored
            item.origin = origin
            if let rotation { item.rotation = (rotation % 4 + 4) % 4 }
            do { try state.backpack.placeFreely(item) } catch { throw RunError.offGrid }
            state.storage = storage.filter { $0.id != instanceID }
            return refineAll()
        }
        do { try state.backpack.move(instanceID, to: origin, rotation: rotation) } catch BackpackError.offGrid {
            throw RunError.offGrid
        } catch { throw RunError.unknownItem }
        return refineAll()
    }

    /// Rotates an Item 90 degrees clockwise, in the Backpack or the Storage Ring.
    @discardableResult
    public mutating func rotate(_ instanceID: Int) throws -> [RefinementEvent] {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        if let index = storage.firstIndex(where: { $0.id == instanceID }) {
            state.storage[index].rotation = (state.storage[index].rotation + 1) % 4
            return []
        }
        do { try state.backpack.rotate(instanceID) } catch { throw RunError.unknownItem }
        return refineAll()
    }

    /// Moves an Item from the Backpack into a free Storage Ring slot. Returns any Refinements,
    /// since the freed cells may make room for a waiting Recipe's result.
    @discardableResult
    public mutating func store(_ instanceID: Int) throws -> [RefinementEvent] {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard state.backpack.item(instanceID) != nil else { throw RunError.unknownItem }
        guard storageHasRoom else { throw RunError.storageFull }
        let item = try! state.backpack.remove(instanceID)
        state.storage = storage + [item]
        return refineAll()
    }

    // MARK: Battle

    /// Fights this Round's enemies and advances the Run.
    @discardableResult
    public mutating func fight() throws -> BattleReport {
        guard state.phase == .shop, !isEncounterRound else { throw RunError.wrongPhase }
        guard state.backpack.isLegal else { throw RunError.illegalArrangement }
        let report = BattleSimulator.run(backpack: state.backpack, content: content, pathID: state.pathID,
                                         modifiers: modifiers, health: state.health,
                                         enemyIDs: state.upcomingEnemies, round: state.round, seed: battleSeed)
        state.lastBattle = report
        state.battleSeconds += report.seconds
        for id in report.consumed { _ = try? state.backpack.remove(id) }
        state.health = report.endHealth

        guard report.outcome == .victory else {
            state.phase = .defeat
            return report
        }
        if state.upcomingEnemies.contains(where: { content.enemy($0)?.boss ?? false }) {
            state.bossesDefeated += 1
        }
        let max = maxHealth
        state.health = min(max, state.health + Int((Double(max) * content.balance.winHealPercent / 100).rounded()))
        state.spiritStones += income

        state.roundsCleared = state.round

        if state.round == content.balance.rounds && !isEndless {
            state.phase = .victory
        } else if content.endlessBoss(round: state.round, regionIDs: regionIDs) != nil {
            // An Endless Boss: a full heal and a Boon, but no cells are left to unlock. The
            // Treasure Pavilion opens in the next Round's shop (GDD 14n).
            state.health = maxHealth
            drawPavilion()
            offerBoons()
        } else if let index = content.balance.breakthroughRounds.firstIndex(of: state.round) {
            // The Breakthrough's cells and heal, then the Boon choice; the Treasure Pavilion
            // opens in the next Round's shop (GDD 14n).
            state.backpack.unlock(content.balance.breakthroughUnlocks[index])
            state.health = maxHealth
            drawPavilion()
            offerBoons()
        } else {
            nextRound()
        }
        return report
    }

    /// Seeds a battle's own generator from the Run's seed and the Round, so the Run's generator
    /// is untouched and the same Backpack, enemy and seed give the same result (GDD 14n).
    var battleSeed: UInt64 { state.seed &+ UInt64(state.round) &* 0x9E37_79B9_7F4A_7C15 }

    /// The coming battle fought with another Backpack, changing nothing. The Simulator uses it
    /// to measure what each Item adds, by fighting once without it.
    public func trialFight(_ backpack: Backpack) -> BattleReport {
        BattleSimulator.run(backpack: backpack, content: content, pathID: state.pathID, modifiers: modifiers,
                            health: state.health, enemyIDs: state.upcomingEnemies, round: state.round, seed: battleSeed)
    }

    /// This Run with another Backpack, for measuring what-ifs. Nothing else changes and no
    /// Refinement settles, so it is not a move the player could make.
    public func trying(_ backpack: Backpack) -> Run {
        var copy = self
        copy.state.backpack = backpack
        return copy
    }

    // MARK: Fortuitous Encounters

    /// This Round's Fortuitous Encounter, if it has one instead of a battle (GDD 14k).
    public var upcomingEncounter: EncounterDefinition? {
        guard let plan = state.encounterPlans.first(where: { $0.round == state.round }) else { return nil }
        return content.encounter(plan.encounterID)
    }

    public var isEncounterRound: Bool { upcomingEncounter != nil }

    /// True if the Fortuitous Encounter can begin: like a battle, it starts from a Legal
    /// Arrangement, since the Ancient Tomb is a fight.
    public var canEnterEncounter: Bool { state.phase == .shop && isEncounterRound && state.backpack.isLegal }

    /// The Encounter being faced.
    public var activeEncounter: EncounterDefinition? { state.activeEncounter.flatMap { content.encounter($0.encounterID) } }

    /// Leaves the shop for this Round's Fortuitous Encounter.
    public mutating func enterEncounter() throws {
        guard state.phase == .shop, let encounter = upcomingEncounter else { throw RunError.wrongPhase }
        guard state.backpack.isLegal else { throw RunError.illegalArrangement }
        var active = ActiveEncounter(encounterID: encounter.id)
        switch encounter.kind {
        case .gift:
            // Different Items when the pool allows, drawn like the shop.
            let count = Int(encounter.amount ?? 3)
            active.itemIDs = drawDistinct(count) { $0.drawShopItem() }
            // For a health cost: Items one Tier above the best free one (GDD 14n).
            let tier = active.itemIDs.compactMap { content.item($0)?.tier }.max() ?? 1
            if encounter.healthCostPercent != nil, shopPool.contains(where: { $0.tier == tier + 1 }) {
                active.costlyItemIDs = drawDistinct(count) { $0.drawShopItem(tier: tier + 1) }
            }
        case .tomb:
            let pool = evolvedForSale
            if !pool.isEmpty { active.itemIDs = [pool[Int.random(in: 0..<pool.count, using: &state.rng)].id] }
        case .spring, .library, .gamble:
            break
        }
        state.activeEncounter = active
        state.phase = .encounter
    }

    /// The choices in the Fortuitous Encounter being faced. `knownRecipes` are the Recipes
    /// the player has discovered, which the Sect Library will not teach again.
    public func encounterOptions(knownRecipes: Set<String> = []) -> [EncounterOption] {
        guard state.phase == .encounter, let active = state.activeEncounter,
              let encounter = content.encounter(active.encounterID) else { return [] }
        let noRoom = "No room in the Backpack or the Storage Ring"
        var options: [EncounterOption] = []
        let amount = Int(encounter.amount ?? 0)
        switch encounter.kind {
        case .gift:
            for (index, id) in active.itemIDs.enumerated() {
                guard let def = content.item(id) else { continue }
                options.append(EncounterOption(
                    id: "item:\(index)", title: "Take \(def.name)",
                    detail: "\(ContentLibrary.tierName(def.tier)) \(def.element.rawValue.capitalized) \(def.type.rawValue.capitalized), free",
                    unavailable: hasRoom(for: def) ? nil : noRoom))
            }
            let cost = Int((Double(maxHealth) * Double(encounter.healthCostPercent ?? 0) / 100).rounded())
            for (index, id) in active.costlyItemIDs.enumerated() {
                guard let def = content.item(id) else { continue }
                options.append(costly(EncounterOption(
                    id: "dear:\(index)", title: "Take \(def.name) for \(cost) health",
                    detail: "\(ContentLibrary.tierName(def.tier)) \(def.element.rawValue.capitalized) \(def.type.rawValue.capitalized): "
                        + "pay \(encounter.healthCostPercent ?? 0)% of your maximum health",
                    unavailable: hasRoom(for: def) ? nil : noRoom), cost: cost))
            }
        case .spring:
            let missing = maxHealth - state.health
            options.append(EncounterOption(id: "heal", title: "Drink",
                                           detail: "Heal to full (+\(missing) health)", unavailable: nil))
            options.append(EncounterOption(id: "absorb", title: "Absorb",
                                           detail: "+\(amount) maximum health for the rest of the Run", unavailable: nil))
        case .tomb:
            if let id = active.itemIDs.first, let def = content.item(id), let guardian = tombGuardian {
                options.append(EncounterOption(
                    id: "enter", title: "Open the tomb",
                    detail: "Fight a \(guardian.name) at \(amount)% strength to win \(def.name) (\(ContentLibrary.tierName(def.tier))). "
                        + "Losing ends the Run, like any lost battle.",
                    unavailable: hasRoom(for: def) ? nil : noRoom))
            }
        case .library:
            let left = recipesToLearn(knownRecipes: knownRecipes).count
            options.append(EncounterOption(
                id: "study", title: "Study",
                detail: left > 0 ? "Learn a Recipe you have not discovered" : "Nothing new here: sell the scraps for \(amount) Spirit Stones",
                unavailable: nil))
            if let cost = encounter.healthCost, left >= 2 {
                options.append(costly(EncounterOption(
                    id: "study2", title: "Study through the night",
                    detail: "Learn two Recipes you have not discovered, for \(cost) health"), cost: cost))
            }
        case .gamble:
            let chance = encounter.winPercent ?? 50
            for stake in encounter.stakes ?? [] {
                options.append(EncounterOption(
                    id: "stake:\(stake)", title: "Stake \(stake)",
                    detail: "\(chance)% chance to win \(stake) more, else lose \(stake)",
                    unavailable: state.spiritStones >= stake ? nil : "Not enough Spirit Stones"))
            }
        }
        options.append(EncounterOption(id: "leave", title: "Walk on", detail: "Take nothing and go on to the next Round",
                                       unavailable: nil))
        return options
    }

    /// Marks an option's health cost, and whether paying it ends the Run.
    private func costly(_ option: EncounterOption, cost: Int) -> EncounterOption {
        var option = option
        option.healthCost = cost
        option.lethal = cost >= state.health
        return option
    }

    /// Resolves a Fortuitous Encounter choice, pays the Round's income and starts the next
    /// Round. An encounter Round counts as cleared. Losing the Ancient Tomb, or paying all the
    /// health left, ends the Run instead (GDD 14n).
    @discardableResult
    public mutating func chooseEncounterOption(_ optionID: String, knownRecipes: Set<String> = []) throws -> EncounterOutcome {
        guard state.phase == .encounter, let active = state.activeEncounter,
              let encounter = content.encounter(active.encounterID) else { throw RunError.wrongPhase }
        guard let option = encounterOptions(knownRecipes: knownRecipes).first(where: { $0.id == optionID }),
              option.unavailable == nil else { throw RunError.unavailableOption }
        var outcome = EncounterOutcome()
        let amount = Int(encounter.amount ?? 0)
        let parts = optionID.split(separator: ":")
        if option.healthCost > 0 {
            outcome.healthLost = min(state.health, option.healthCost)
            state.health -= outcome.healthLost
            if state.health <= 0 {
                state.activeEncounter = nil
                state.phase = .defeat
                return outcome
            }
        }
        switch (encounter.kind, String(parts[0])) {
        case (.gift, "item"), (.gift, "dear"):
            let id = (parts[0] == "dear" ? active.costlyItemIDs : active.itemIDs)[Int(parts[1])!]
            outcome.refinements = gain(id) ?? []
            outcome.itemID = id
        case (.spring, "heal"):
            outcome.healed = maxHealth - state.health
            state.health = maxHealth
        case (.spring, "absorb"):
            state.bonusMaxHealth += amount
            state.health += amount
            outcome.maxHealth = amount
        case (.tomb, "enter"):
            guard let guardian = tombGuardian, let reward = active.itemIDs.first else { throw RunError.unavailableOption }
            let report = BattleSimulator.run(backpack: state.backpack, content: content, pathID: state.pathID,
                                             modifiers: modifiers, health: state.health, enemyIDs: [guardian.id],
                                             round: state.round, strength: Double(amount) / 100, seed: battleSeed)
            state.lastBattle = report
            state.battleSeconds += report.seconds
            for id in report.consumed { _ = try? state.backpack.remove(id) }
            state.health = report.endHealth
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
        case (.library, "study"), (.library, "study2"):
            var left = recipesToLearn(knownRecipes: knownRecipes)
            if left.isEmpty {
                state.spiritStones += amount
                outcome.spiritStones = amount
            } else {
                for _ in 0..<(parts[0] == "study2" ? 2 : 1) where !left.isEmpty {
                    outcome.revealedRecipeIDs.append(left.remove(at: Int.random(in: 0..<left.count, using: &state.rng)).id)
                }
            }
        case (.gamble, "stake"):
            let stake = Int(parts[1])!
            let won = Int.random(in: 0..<100, using: &state.rng) < (encounter.winPercent ?? 50)
            state.spiritStones += won ? stake : -stake
            outcome.spiritStones = won ? stake : -stake
            outcome.won = won
        default:
            break // Walk on.
        }
        state.activeEncounter = nil
        state.roundsCleared = state.round
        state.spiritStones += income
        nextRound()
        return outcome
    }

    /// The Ancient Tomb's guardian: the Region's signature enemy.
    private var tombGuardian: EnemyDefinition? { region.flatMap { content.enemy($0.signatureEnemy) } }

    /// Recipes the Sect Library can teach: undiscovered, and craftable on this Run's Path.
    public func recipesToLearn(knownRecipes: Set<String>) -> [RecipeDefinition] {
        content.recipes.filter { !knownRecipes.contains($0.id) && isReachable($0.result) }
    }

    // MARK: Treasure Pavilion

    /// Evolved Items the Treasure Pavilion and the Ancient Tomb may offer (GDD 14k): ones this
    /// Run's Path can craft, except the last step of a Recipe chain, which must be crafted.
    public var evolvedForSale: [ItemDefinition] {
        content.items.filter { $0.isEvolved && !content.isLastStep($0.id) && isReachable($0.id) }
    }

    /// True if the Item can be had on this Run: a Base Item its shop offers, or an Evolved
    /// Item whose ingredients can all be had.
    public func isReachable(_ itemID: String, depth: Int = 0) -> Bool {
        guard depth <= ContentLibrary.maxRecipeDepth + 1, let def = content.item(itemID) else { return false }
        guard def.isEvolved else { return shopPool.contains { $0.id == itemID } }
        return content.recipe(making: itemID)?.ingredients.allSatisfy { isReachable($0, depth: depth + 1) } ?? false
    }

    public var pavilionOffers: [ShopOffer?] { state.pavilion ?? [] }

    /// Draws the Treasure Pavilion's offers after a Boss. It stays closed when nothing can be
    /// offered.
    private mutating func drawPavilion() {
        var pool = evolvedForSale
        var offers: [ShopOffer?] = []
        while offers.count < (content.balance.pavilionSize ?? 3), !pool.isEmpty {
            let item = pool.remove(at: Int.random(in: 0..<pool.count, using: &state.rng))
            offers.append(ShopOffer(itemID: item.id, price: content.price(of: item.id)))
        }
        state.pavilion = offers.isEmpty ? nil : offers
    }

    /// One of three Boons after a Boss; with none left, straight on to the next Round.
    private mutating func offerBoons() {
        let offers = rollBoons()
        if offers.isEmpty { nextRound() } else { state.phase = .breakthrough(offers: offers) }
    }

    private mutating func nextRound() {
        state.round += 1
        state.phase = .shop
        startRound()
    }

    /// True if the Item fits in a free Backpack spot or a free Storage Ring slot.
    private func hasRoom(for def: ItemDefinition) -> Bool {
        state.backpack.firstFit(footprint: def.footprint) != nil || storageHasRoom
    }

    /// Gives the player an Item for free: the first free Backpack spot, else the Storage Ring.
    /// Returns nil if there is no room anywhere.
    private mutating func gain(_ itemID: String) -> [RefinementEvent]? {
        guard let def = content.item(itemID) else { return nil }
        if let fit = state.backpack.firstFit(footprint: def.footprint) {
            try? state.backpack.place(PlacedItem(id: takeInstanceID(), itemID: def.id, footprint: def.footprint,
                                                 origin: fit.origin, rotation: fit.rotation))
        } else if storageHasRoom {
            state.storage = storage + [PlacedItem(id: takeInstanceID(), itemID: def.id, footprint: def.footprint, origin: Cell(0, 0))]
        } else {
            return nil
        }
        return refineAll()
    }

    /// Picks one of the offered Boons at a Breakthrough and starts the next Round.
    public mutating func chooseBoon(_ boonID: String) throws {
        guard case .breakthrough(let offers) = state.phase else { throw RunError.wrongPhase }
        guard offers.contains(boonID), content.boon(boonID) != nil else { throw RunError.unknownBoon }
        state.boonIDs.append(boonID)
        state.health = maxHealth
        nextRound()
    }

    // MARK: Ending and Endless

    /// Ends the Run and keeps every reward.
    public mutating func cashOut() throws {
        guard canCashOut else { throw RunError.cannotCashOut }
        state.phase = .cashedOut
    }

    /// After Boss 3: carries on into Endless at the next Round.
    public mutating func continueEndless() throws {
        guard state.phase == .victory else { throw RunError.wrongPhase }
        state.endless = true
        state.endlessRegionIDs = []
        state.endlessBossIDs = []
        nextRound()
    }

    // MARK: Internals

    private func checkOffer(_ slot: Int) throws -> (ShopOffer, ItemDefinition) {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard offers.indices.contains(slot), let offer = offers[slot] else { throw RunError.soldOut }
        guard state.spiritStones >= offer.price else { throw RunError.notEnoughSpiritStones }
        guard let def = content.item(offer.itemID) else { throw RunError.unknownItem }
        return (offer, def)
    }

    /// Pays for an offer. Buying from the Treasure Pavilion ends it and draws the ordinary
    /// shop (GDD 14n).
    private mutating func pay(_ offer: ShopOffer, slot: Int) {
        state.spiritStones -= offer.price
        if isPavilionOpen { closePavilion() } else { state.shop[slot] = nil }
    }

    /// Removes an owned Item from wherever it is.
    private mutating func takeOwned(_ id: Int) -> PlacedItem? {
        if let item = try? state.backpack.remove(id) { return item }
        guard let item = storage.first(where: { $0.id == id }) else { return nil }
        state.storage = storage.filter { $0.id != id }
        return item
    }

    private mutating func takeInstanceID() -> Int {
        defer { state.nextInstanceID += 1 }
        return state.nextInstanceID
    }

    private mutating func startRound() {
        state.rerollsThisRound = 0
        if content.roundInRegion(state.round) == 1 {
            planEndlessPass()
            planEncounter()
        }
        if isEncounterRound {
            // An Encounter Round has no shop: it opens straight into the Encounter (GDD 14n).
            state.upcomingEnemies = []
            try? enterEncounter()
            return
        }
        let groups = content.enemyGroups(round: state.round, regionIDs: regionIDs, encounterSpot: encounterSpot(state.round))
        state.upcomingEnemies = groups.isEmpty ? [] : groups[Int.random(in: 0..<groups.count, using: &state.rng)]
        if content.isEndless(round: state.round), content.isBossRound(state.round), let boss = endlessPassBoss {
            state.upcomingEnemies = [boss]
        }
        if state.pavilion != nil {
            // The Treasure Pavilion fills the shop; Sealed offers wait untouched and the
            // others are drawn when it closes (GDD 14n).
            state.shop = state.shop.map { $0?.isSealed == true ? $0 : nil }
        } else {
            rollShop()
        }
    }

    /// Which Endless pass the Round is in: 0 for the first, nil before Endless.
    private func endlessPass(_ round: Int) -> Int? {
        guard content.isEndless(round: round) else { return nil }
        return (round - 1) / content.roundsPerRegion - content.regionSlots.count
    }

    /// The Ascendant Boss ending this Round's Endless pass, for Runs from M22 on.
    private var endlessPassBoss: String? {
        let bosses = state.endlessBossIDs
        guard let pass = endlessPass(state.round), bosses.indices.contains(pass) else { return nil }
        return bosses[pass]
    }

    /// At the start of an Endless pass: a seeded random Region from every Region, never the one
    /// just left, and its Boss grown with another Region's Boss mechanic (GDD 14p).
    private mutating func planEndlessPass() {
        var ids = state.endlessRegionIDs
        guard let pass = endlessPass(state.round), ids.count == pass else { return }
        let previous = regionIDs.last
        let choices = content.regions.filter { $0.id != previous }
        guard !choices.isEmpty else { return }
        let region = choices[Int.random(in: 0..<choices.count, using: &state.rng)]
        ids.append(region.id)
        state.endlessRegionIDs = ids
        let others = Array(Set(content.regions.map(\.boss)).subtracting([region.boss])).sorted()
        let other = others.isEmpty ? region.boss : others[Int.random(in: 0..<others.count, using: &state.rng)]
        state.endlessBossIDs += [ContentLibrary.ascendantID(region.boss, with: other)]
    }

    /// The place in its Region of the Fortuitous Encounter in `round`'s Region pass, if planned.
    func encounterSpot(_ round: Int) -> Int? {
        let pass = (round - 1) / content.roundsPerRegion
        return state.encounterPlans.first { ($0.round - 1) / content.roundsPerRegion == pass }
            .map { content.roundInRegion($0.round) }
    }

    /// Plans the Fortuitous Encounter of the Region pass starting this Round: a seeded place in
    /// its Rounds 2 to 5 and a seeded kind. Kinds do not repeat until every one that has
    /// something to offer has come up once.
    private mutating func planEncounter() {
        let usable = content.encounters.filter { $0.kind != .tomb || (!evolvedForSale.isEmpty && tombGuardian != nil) }
        guard !usable.isEmpty else { return }
        var seen: Set<String> = []
        for plan in state.encounterPlans {
            if seen.count >= usable.count { seen = [] }
            seen.insert(plan.encounterID)
        }
        if seen.count >= usable.count { seen = [] }
        let candidates = usable.filter { !seen.contains($0.id) }
        let kind = candidates[Int.random(in: 0..<candidates.count, using: &state.rng)]
        let spots = content.encounterSpots
        let place = Int.random(in: spots, using: &state.rng)
        state.encounterPlans = state.encounterPlans + [EncounterPlan(round: state.round + place - 1, encounterID: kind.id)]
    }

    /// Base Items the shop may offer this Run: its Path's and the neutral ones, of those unlocked.
    private var shopPool: [ItemDefinition] {
        let allowed = state.itemPool.map(Set.init)
        return content.shopItems.filter {
            ($0.paths == nil || $0.paths!.contains(state.pathID)) && (allowed?.contains($0.id) ?? true)
        }
    }

    /// Each Base Item weighs its Tier's odds this Round (GDD 14k) times its Element's weight:
    /// the Region's favored Element weighs more (GDD section 9). Whole-number weights in
    /// tenths keep the roll exact.
    private var shopWeights: [Int] {
        let pool = shopPool
        let odds = (content.balance.tierOdds.last { $0.fromRound <= state.round } ?? content.balance.tierOdds[0]).weights
        let favored = region?.favoredElement
        let favoredWeight = Int(((content.balance.regionFavoredWeight ?? 1) * 10).rounded())
        let weights = pool.map { item -> Int in
            let tierWeight = odds.indices.contains(item.tier - 1) ? odds[item.tier - 1] : 0
            return tierWeight * (item.element == favored ? favoredWeight : 10)
        }
        // With no Item of a weighted Tier in the pool, every Item counts equally.
        return weights.allSatisfy { $0 == 0 } ? pool.map { $0.element == favored ? favoredWeight : 10 } : weights
    }

    /// Draws `count` Items with `draw`, different ones when the pool allows.
    private mutating func drawDistinct(_ count: Int, _ draw: (inout Run) -> String) -> [String] {
        var ids: [String] = []
        var attempts = 0
        while ids.count < count && attempts < count * 10 {
            attempts += 1
            let id = draw(&self)
            if !ids.contains(id) || attempts >= count * 5 { ids.append(id) }
        }
        return ids
    }

    /// Draws one Base Item the way the shop does, or one of `tier` only, weighted by Element.
    private mutating func drawShopItem(tier: Int? = nil) -> String {
        var pool = shopPool, weights = shopWeights
        if let tier {
            let keep = pool.indices.filter { pool[$0].tier == tier }
            let favored = Int(((content.balance.regionFavoredWeight ?? 1) * 10).rounded())
            pool = keep.map { pool[$0] }
            weights = pool.map { $0.element == region?.favoredElement ? favored : 10 }
        }
        var pick = Int.random(in: 0..<weights.reduce(0, +), using: &state.rng)
        var index = 0
        while pick >= weights[index] { pick -= weights[index]; index += 1 }
        return pool[index].id
    }

    private mutating func rollShop() {
        // Sealed offers keep their slot and price; only the other slots are drawn, in order.
        let previous = state.shop
        state.shop = (0..<content.balance.shopSize).map { slot in
            if slot < previous.count, let kept = previous[slot], kept.isSealed { return kept }
            let id = drawShopItem()
            return ShopOffer(itemID: id, price: content.price(of: id))
        }
    }

    private mutating func rollBoons() -> [String] {
        var pool = content.boons.filter { ($0.path == nil || $0.path == state.pathID) && !state.boonIDs.contains($0.id) }
        var offers: [String] = []
        while offers.count < 3, !pool.isEmpty {
            offers.append(pool.remove(at: Int.random(in: 0..<pool.count, using: &state.rng)).id)
        }
        return offers
    }

    /// Crafts every Recipe whose ingredients sit adjacent, repeating until nothing changes, so
    /// chains craft in one go (GDD section 5 and 14k). There is no copy Refinement (ADR 0006).
    private mutating func refineAll() -> [RefinementEvent] {
        var events: [RefinementEvent] = []
        while let event = refineRecipe() { events.append(event) }
        return events
    }

    /// Pairs of distinct instances that match a Recipe's Vessel and Reagent, in that order,
    /// oldest pair first. For a Recipe that takes two copies of one Item, each pair is listed
    /// once, with the copy placed first as the Vessel.
    static func pairs(_ recipe: RecipeDefinition, among items: [PlacedItem]) -> [(PlacedItem, PlacedItem)] {
        let same = recipe.ingredients[0] == recipe.ingredients[1]
        let firsts = items.filter { $0.itemID == recipe.ingredients[0] }
        let seconds = items.filter { $0.itemID == recipe.ingredients[1] }
        return firsts.flatMap { a in seconds.map { (a, $0) } }
            .filter { $0.0.id != $0.1.id && (!same || $0.0.id < $0.1.id) }
            .sorted { (min($0.0.id, $0.1.id), max($0.0.id, $0.1.id)) < (min($1.0.id, $1.1.id), max($1.0.id, $1.1.id)) }
    }

    /// Legally placed Backpack Items, oldest first: no Recipe fires through an overlap or from a
    /// locked cell, or from the Storage Ring.
    private var legalItems: [PlacedItem] {
        let illegal = Set(state.backpack.illegalItemIDs)
        return state.backpack.items.filter { !illegal.contains($0.id) }.sorted { $0.id < $1.id }
    }

    /// Adjacent pairs of a Recipe's ingredients among `items`.
    private func adjacentPairs(_ recipe: RecipeDefinition, among items: [PlacedItem]) -> [(PlacedItem, PlacedItem)] {
        Self.pairs(recipe, among: items).filter { state.backpack.areAdjacent($0.0, $0.1) }
    }

    /// Recipes whose ingredients are all among `itemIDs`, in content order.
    private func recipes(within itemIDs: Set<String>) -> [RecipeDefinition] {
        content.recipes.filter { itemIDs.contains($0.ingredients[0]) && itemIDs.contains($0.ingredients[1]) }
    }

    /// Crafts the first Recipe (in content order) whose Vessel and Reagent sit adjacent, using
    /// the oldest such pair. The result takes the Vessel's instance and lands on the Vessel's
    /// cells, growing into free cells (the Reagent's among them) if it is bigger; else any free
    /// spot, else the Storage Ring. With no room anywhere the Recipe waits and the pair shows a
    /// "no room" hint (GDD 14v, ADR 0008).
    private mutating func refineRecipe() -> RefinementEvent? {
        let items = legalItems
        for recipe in recipes(within: Set(items.map(\.itemID))) {
            guard let result = content.item(recipe.result) else { continue }
            for (vessel, reagent) in adjacentPairs(recipe, among: items) {
                var trial = state.backpack
                _ = try? trial.remove(vessel.id)
                _ = try? trial.remove(reagent.id)
                if let spot = Self.spot(for: result.footprint, covering: vessel, in: trial)
                    ?? trial.firstFit(footprint: result.footprint).map({ ($0.origin, $0.rotation) }) {
                    let evolved = PlacedItem(id: vessel.id, itemID: result.id, footprint: result.footprint,
                                             origin: spot.0, rotation: spot.1)
                    try! trial.place(evolved)
                    state.backpack = trial
                    return RefinementEvent(itemID: result.id, instanceID: vessel.id, recipeID: recipe.id)
                }
                guard storageHasRoom else { continue }
                state.backpack = trial
                state.storage = storage + [PlacedItem(id: vessel.id, itemID: result.id, footprint: result.footprint,
                                                      origin: Cell(0, 0))]
                return RefinementEvent(itemID: result.id, instanceID: vessel.id, recipeID: recipe.id, stored: true)
            }
        }
        return nil
    }

    /// A free spot for `footprint` on `item`'s cells: first one covering all of them (its own
    /// origin and rotation first, then the rest in reading order), then one covering its
    /// top-left cell.
    private static func spot(for footprint: [Cell], covering item: PlacedItem, in backpack: Backpack) -> (Cell, Int)? {
        let mine = Set(item.cells)
        var candidates = [(item.origin, item.rotation)]
        for rotation in 0..<4 {
            for cell in Footprint.rotate(footprint, quarterTurns: rotation) {
                for target in item.cells {
                    candidates.append((Cell(target.column - cell.column, target.row - cell.row), rotation))
                }
            }
        }
        let ordered = [candidates[0]] + candidates.dropFirst().sorted { ($0.0, $0.1) < ($1.0, $1.1) }
        let free = ordered.filter { backpack.canOccupy(PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1)) }
        return free.first { mine.isSubset(of: PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1)) }
            ?? free.first { PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1).contains(item.anchor) }
    }
}

// MARK: Saving

/// `run.json`: a versioned mid-Run save (GDD section 13).
public struct RunSave: Codable {
    public var schemaVersion: Int
    public var state: RunState

    public enum SaveError: Error { case unsupportedVersion(Int) }

    /// What a saved file holds.
    public enum Loaded {
        /// A Run that can carry on.
        case current(RunState)
        /// A Run saved under an older schema that cannot carry on. Its state is read only as far
        /// as rewards need (Rounds cleared, Bosses beaten), so it can be abandoned for partial
        /// rewards; nil if even that could not be read.
        case outdated(RunState?)
    }

    public static func encode(_ state: RunState) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(RunSave(schemaVersion: GameCore.runSchemaVersion, state: state))
    }

    /// Reads a save of the current schema only.
    public static func decode(_ data: Data) throws -> RunState {
        guard case .current(let state) = try load(data) else {
            throw SaveError.unsupportedVersion((try? JSONDecoder().decode(Version.self, from: data))?.schemaVersion ?? 0)
        }
        return state
    }

    /// Reads a save of any schema. A newer schema than this build knows throws.
    public static func load(_ data: Data) throws -> Loaded {
        let version = try JSONDecoder().decode(Version.self, from: data).schemaVersion
        if version == GameCore.runSchemaVersion {
            return .current(try JSONDecoder().decode(RunSave.self, from: data).state)
        }
        guard version < GameCore.runSchemaVersion else { throw SaveError.unsupportedVersion(version) }
        return .outdated(try? JSONDecoder().decode(RunSave.self, from: data).state)
    }

    private struct Version: Codable { var schemaVersion: Int }
}
