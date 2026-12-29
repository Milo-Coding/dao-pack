#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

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
    /// The Cultivator played (GDD 14y).
    public internal(set) var cultivatorID: String = ""
    /// The Rival of each Rival Round, in order, picked when the Run starts (GDD 14z, M43).
    public internal(set) var rivalIDs: [String] = []
    /// The Rival fought this Round, if it is a Rival Round.
    public internal(set) var upcomingRival: String?
    /// The guided first Run (GDD 14ab): its first Rounds' shops and enemies come from
    /// `tutorial.json` instead of the seed, until the player skips.
    public internal(set) var guided: Bool = false
    /// The Round in hand when the guided Run's scripting ended, so the Region Map still knows
    /// which earlier Rounds were scripted (and had no Rival). Nil if it never ended.
    public internal(set) var guidanceEndedRound: Int?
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
        // Saves from before M34 played the Sect's only Cultivator, now its Disciple.
        cultivatorID = try c.decodeIfPresent(String.self, forKey: .cultivatorID)
            ?? CultivatorDefinition.discipleID(path: pathID)
        // Saves from before M43 have no Rivals: their Rival Rounds are ordinary fights.
        rivalIDs = try c.decodeIfPresent([String].self, forKey: .rivalIDs) ?? []
        upcomingRival = try c.decodeIfPresent(String.self, forKey: .upcomingRival)
        guided = try c.decodeIfPresent(Bool.self, forKey: .guided) ?? false
        guidanceEndedRound = try c.decodeIfPresent(Int.self, forKey: .guidanceEndedRound)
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

/// The Run rules (GDD sections 2, 5, 7 and 9). The app and Simulator drive a Run only
/// through these methods.
public struct Run: Sendable {
    public let content: ContentLibrary
    public internal(set) var state: RunState
    /// What the player's actions did that counts beyond this Run, oldest first, until taken
    /// with `takeEvents()`. Not saved.
    public internal(set) var events: [RunEvent] = []
    /// Every action taken since `startRecording()`, oldest first, or nil when not recording
    /// (GDD 14aa, M46). Not saved.
    public internal(set) var actionLog: [RunAction]?

    // MARK: Start and resume

    /// `unlockedItemIDs` limits the shop to unlocked Items; nil offers every Item. A nil
    /// `cultivatorID` plays the Sect's Disciple. `guided` plays the tutorial's scripted Rounds
    /// (GDD 14ab), when the content has a tutorial for this Sect.
    public init(content: ContentLibrary, seed: UInt64, pathID: String = "sword", cultivatorID: String? = nil,
                unlockedItemIDs: Set<String>? = nil, guided: Bool = false) {
        let cultivatorID = cultivatorID ?? CultivatorDefinition.discipleID(path: pathID)
        let content = content.forCultivator(content.cultivator(cultivatorID))
        self.content = content
        let b = content.balance
        self.state = RunState(
            seed: seed, rng: SeededGenerator(seed: seed), pathID: pathID, round: 1, phase: .shop,
            health: b.baseMaxHealth, spiritStones: b.startingSpiritStones,
            backpack: Backpack(columns: b.backpackColumns, rows: b.backpackRows, unlocked: Set(b.startingCells)),
            shop: [], rerollsThisRound: 0, boonIDs: [], upcomingEnemies: [], nextInstanceID: 1,
            lastBattle: nil, battleSeconds: 0,
            itemPool: unlockedItemIDs.map { ids in content.shopItems.map(\.id).filter(ids.contains) },
            bossesDefeated: 0, cultivatorID: cultivatorID)
        // One Region per slot. The generator is only used when a slot has a choice.
        state.regionIDs = content.regionSlots.map { slot in
            slot.count == 1 ? slot[0].id : slot[state.rng.int(below: slot.count)].id
        }
        state.rivalIDs = Self.pickRivals(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID)
        placeIssuedItem()
        state.guided = guided && content.tutorial?.path == pathID
        startRound()
    }

    /// Puts the Sect's Issued Item in the Backpack (GDD 14ab). It is an ordinary Item from here
    /// on, and counts as found for the Collection Log.
    private mutating func placeIssuedItem() {
        guard let issued = path?.issuedItem, let def = content.item(issued.itemID) else { return }
        let instance = PlacedItem(id: state.nextInstanceID, itemID: def.id, footprint: def.footprint,
                                  origin: issued.origin, rotation: issued.rotation ?? 0)
        guard (try? state.backpack.place(instance)) != nil else { return }
        state.nextInstanceID += 1
        events.append(.found(itemID: def.id))
    }

    public init(content: ContentLibrary, state: RunState) {
        self.content = content.forCultivator(content.cultivator(state.cultivatorID))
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
    /// The Cultivator played. Nil only for content without Cultivators (some tests).
    public var cultivator: CultivatorDefinition? { content.cultivator(state.cultivatorID) }
    public var boons: [BoonDefinition] { state.boonIDs.compactMap(content.boon) }
    public var modifiers: RunModifiers {
        var m = RunModifiers(path: path, boons: boons, innate: cultivator?.innate, balance: content.balance)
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



    /// Recipes whose ingredients are both in the Backpack but not crafted (`Refinement.hints`).
    public var recipeHints: [RecipeHint] { Refinement.hints(in: state.backpack, content: content) }

    /// Recipes the player would own both ingredients of after buying `itemID`. The shop marks
    /// such offers.
    public func recipesCompleted(byBuying itemID: String) -> [String] {
        Refinement.recipesCompleted(byBuying: itemID, owned: state.backpack.items + storage, content: content)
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

    /// True if the offer in `slot` is still there and the player has the Spirit Stones for it.
    public func canAfford(slot: Int) -> Bool {
        guard offers.indices.contains(slot), let offer = offers[slot] else { return false }
        return state.spiritStones >= offer.price
    }

    /// True if the player has the Spirit Stones for the next Backpack cell.
    public var canAffordCell: Bool { state.spiritStones >= cellPrice }

    /// How much more the cell after the next one costs.
    public var cellPriceRise: Int { content.cellPrice(bought: state.cellsBought + 1) - cellPrice }

    /// False when every shop slot holds a Sealed offer, or while the Treasure Pavilion is open
    /// (its button is Pass instead).
    public var canReroll: Bool {
        !isPavilionOpen && !(state.shop.count == content.balance.shopSize && state.shop.allSatisfy { $0?.isSealed ?? false })
    }

    /// Turns down the Treasure Pavilion and draws the ordinary shop. Free, and not a reroll.
    public mutating func passPavilion() throws {
        guard isPavilionOpen else { throw RunError.wrongPhase }
        record(.passPavilion)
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
        record(.toggleSeal(slot: slot))
        state.shop[slot]?.sealed = !offer.isSealed
    }

    public mutating func reroll() throws {
        guard state.phase == .shop, !isPavilionOpen else { throw RunError.wrongPhase }
        guard canReroll else { throw RunError.allSealed }
        let cost = rerollCost
        guard state.spiritStones >= cost else { throw RunError.notEnoughSpiritStones }
        record(.reroll)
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
        record(.buy(slot: slot, origin: origin, rotation: instance.rotation))
        state.nextInstanceID += 1
        pay(offer, slot: slot)
        return refineAll()
    }

    /// Buys a shop offer into the Storage Ring.
    @discardableResult
    public mutating func buyToStorage(slot: Int, rotation: Int = 0) throws -> [RefinementEvent] {
        let (offer, def) = try checkOffer(slot)
        guard storageHasRoom else { throw RunError.storageFull }
        record(.buyToStorage(slot: slot, rotation: (rotation % 4 + 4) % 4))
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
        record(.sell(instanceID: instanceID))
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
        record(.buyCell(cell))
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
            record(.move(instanceID: instanceID, origin: origin, rotation: rotation))
            state.storage = storage.filter { $0.id != instanceID }
            return refineAll()
        }
        do { try state.backpack.move(instanceID, to: origin, rotation: rotation) } catch BackpackError.offGrid {
            throw RunError.offGrid
        } catch { throw RunError.unknownItem }
        record(.move(instanceID: instanceID, origin: origin, rotation: rotation))
        return refineAll()
    }

    /// Rotates an Item 90 degrees clockwise, in the Backpack or the Storage Ring.
    @discardableResult
    public mutating func rotate(_ instanceID: Int) throws -> [RefinementEvent] {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        if let index = storage.firstIndex(where: { $0.id == instanceID }) {
            record(.rotate(instanceID: instanceID))
            state.storage[index].rotation = (state.storage[index].rotation + 1) % 4
            return []
        }
        do { try state.backpack.rotate(instanceID) } catch { throw RunError.unknownItem }
        record(.rotate(instanceID: instanceID))
        return refineAll()
    }

    /// Moves an Item from the Backpack into a free Storage Ring slot. Returns any Refinements,
    /// since the freed cells may make room for a waiting Recipe's result.
    @discardableResult
    public mutating func store(_ instanceID: Int) throws -> [RefinementEvent] {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard state.backpack.item(instanceID) != nil else { throw RunError.unknownItem }
        guard storageHasRoom else { throw RunError.storageFull }
        record(.store(instanceID: instanceID))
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
        record(.fight)
        let report = battle(state.upcomingEnemies, rival: upcomingRivalLoadout)

        guard report.outcome == .victory else {
            state.phase = .defeat
            return report
        }
        if let rival = state.upcomingRival { events.append(.beatRival(cultivatorID: rival)) }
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

    /// Fights `enemyIDs` with the Backpack as it stands and keeps what the battle did: its
    /// report and length, the single-use Items spent and the health left. The caller decides
    /// what winning or losing leads to.
    mutating func battle(_ enemyIDs: [String], strength: Double = 1, rival: RivalLoadout? = nil) -> BattleReport {
        let report = BattleSimulator.run(backpack: state.backpack, content: content, pathID: state.pathID,
                                         modifiers: modifiers, health: state.health, enemyIDs: enemyIDs,
                                         round: state.round, strength: strength, seed: battleSeed, rival: rival)
        state.lastBattle = report
        state.battleSeconds += report.seconds
        for id in report.consumed { _ = try? state.backpack.remove(id) }
        state.health = report.endHealth
        return report
    }

    /// Seeds a battle's own generator from the Run's seed and the Round, so the Run's generator
    /// is untouched and the same Backpack, enemy and seed give the same result (GDD 14n).
    var battleSeed: UInt64 { state.seed &+ UInt64(state.round) &* 0x9E37_79B9_7F4A_7C15 }

    /// The coming battle fought with another Backpack, changing nothing. The Simulator uses it
    /// to measure what each Item adds, by fighting once without it.
    public func trialFight(_ backpack: Backpack) -> BattleReport {
        BattleSimulator.run(backpack: backpack, content: content, pathID: state.pathID, modifiers: modifiers,
                            health: state.health, enemyIDs: state.upcomingEnemies, round: state.round, seed: battleSeed,
                            rival: upcomingRivalLoadout)
    }

    /// The coming battle fought against `rival` in place of this Round's opponent, changing
    /// nothing. The Simulator uses it to measure a Rival Backpack.
    public func trialFight(_ backpack: Backpack, rival: RivalLoadout) -> BattleReport {
        BattleSimulator.run(backpack: backpack, content: content, pathID: state.pathID, modifiers: modifiers,
                            health: state.health, enemyIDs: [], round: state.round, seed: battleSeed, rival: rival)
    }

    /// A Sect Disciple dressed as a disciple of one of the Sects other than the player's,
    /// picked from the seed, the Round and its place, so the Run's generator is untouched
    /// (GDD 14z, M43). Any other enemy is returned as it is.
    func dressed(_ enemyID: String, index: Int) -> String {
        guard content.enemy(enemyID)?.sectLooks == true, !enemyID.contains("@") else { return enemyID }
        let others = content.paths.map(\.id).filter { $0 != state.pathID }.sorted()
        guard !others.isEmpty else { return enemyID }
        var pick = SeededGenerator(seed: state.seed ^ 0x5345_4354_0000_0000 ^ UInt64(state.round) << 8 ^ UInt64(index))
        return ContentLibrary.sectDiscipleID(enemyID, sect: others[Int(pick.next() % UInt64(others.count))])
    }

    // MARK: Rivals (GDD 14z, M43)

    /// Different Cultivators of the player's Sect, one per Rival Round, in a seeded order with
    /// no repeats while there are enough. Drawn on a generator of their own, so the shop and
    /// the enemies are drawn as they were before Rivals.
    static func pickRivals(content: ContentLibrary, seed: UInt64, pathID: String, cultivatorID: String) -> [String] {
        let others = content.cultivators(path: pathID).map(\.id).filter { $0 != cultivatorID }
        guard !others.isEmpty, !content.rivalRounds.isEmpty else { return [] }
        var rng = SeededGenerator(seed: seed ^ 0x5249_5641_4C53_0000)
        var pool: [String] = []
        return content.rivalRounds.map { _ in
            if pool.isEmpty { pool = others }
            return pool.remove(at: rng.int(below: pool.count))
        }
    }

    /// The Rival of this Round, if it is a Rival Round of a Run that has Rivals. Never in Endless.
    var rivalThisRound: String? {
        guard !content.isEndless(round: state.round), let index = content.rivalRounds.firstIndex(of: state.round),
              state.rivalIDs.indices.contains(index) else { return nil }
        return state.rivalIDs[index]
    }

    /// The coming Rival and the Backpack they fight with. A Rival with no Backpack in the
    /// content fights empty-handed.
    public var upcomingRivalLoadout: RivalLoadout? {
        guard let id = state.upcomingRival else { return nil }
        let backpack = content.rival(id, round: state.round)?.backpack
            ?? Backpack(columns: content.balance.backpackColumns, rows: content.balance.backpackRows, unlocked: [])
        return RivalLoadout(cultivatorID: id, backpack: backpack)
    }

    /// Whether this Round has a battle to fight: enemies or a Rival.
    public var hasOpponent: Bool { !state.upcomingEnemies.isEmpty || state.upcomingRival != nil }

    /// This Run with another Backpack, for measuring what-ifs. Nothing else changes and no
    /// Refinement settles, so it is not a move the player could make.
    public func trying(_ backpack: Backpack) -> Run {
        var copy = self
        copy.state.backpack = backpack
        return copy
    }

    // MARK: Treasure Pavilion

    /// Evolved Items the Treasure Pavilion and the Ancient Tomb may offer (GDD 14k): ones this
    /// Run's Sect can craft, except the last step of a Recipe chain, which must be crafted.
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
            let item = pool.remove(at: state.rng.int(below: pool.count))
            offers.append(ShopOffer(itemID: item.id, price: content.price(of: item.id)))
        }
        state.pavilion = offers.isEmpty ? nil : offers
    }

    /// One of three Boons after a Boss; with none left, straight on to the next Round.
    private mutating func offerBoons() {
        let offers = rollBoons()
        if offers.isEmpty { nextRound() } else { state.phase = .breakthrough(offers: offers) }
    }

    mutating func nextRound() {
        state.round += 1
        state.phase = .shop
        startRound()
    }

    /// True if the Item fits in a free Backpack spot or a free Storage Ring slot.
    func hasRoom(for def: ItemDefinition) -> Bool {
        state.backpack.firstFit(footprint: def.footprint) != nil || storageHasRoom
    }

    /// Gives the player an Item for free: the first free Backpack spot, else the Storage Ring.
    /// Returns nil if there is no room anywhere.
    mutating func gain(_ itemID: String) -> [RefinementEvent]? {
        guard let def = content.item(itemID) else { return nil }
        if let fit = state.backpack.firstFit(footprint: def.footprint) {
            try? state.backpack.place(PlacedItem(id: takeInstanceID(), itemID: def.id, footprint: def.footprint,
                                                 origin: fit.origin, rotation: fit.rotation))
        } else if storageHasRoom {
            state.storage = storage + [PlacedItem(id: takeInstanceID(), itemID: def.id, footprint: def.footprint, origin: Cell(0, 0))]
        } else {
            return nil
        }
        events.append(.found(itemID: itemID))
        return refineAll()
    }

    /// Picks one of the offered Boons at a Breakthrough and starts the next Round.
    public mutating func chooseBoon(_ boonID: String) throws {
        guard case .breakthrough(let offers) = state.phase else { throw RunError.wrongPhase }
        guard offers.contains(boonID), content.boon(boonID) != nil else { throw RunError.unknownBoon }
        record(.chooseBoon(boonID))
        state.boonIDs.append(boonID)
        state.health = maxHealth
        nextRound()
    }

    // MARK: Ending and Endless

    /// Ends the Run and keeps every reward.
    public mutating func cashOut() throws {
        guard canCashOut else { throw RunError.cannotCashOut }
        record(.cashOut)
        state.phase = .cashedOut
    }

    /// After Boss 3: carries on into Endless at the next Round.
    public mutating func continueEndless() throws {
        guard state.phase == .victory else { throw RunError.wrongPhase }
        record(.continueEndless)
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
        events.append(.bought(itemID: offer.itemID))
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
        state.upcomingRival = nil
        if content.roundInRegion(state.round) == 1 {
            planEndlessPass()
            planEncounter()
        }
        if isEncounterRound {
            // An Encounter Round has no shop: it opens straight into the Encounter (GDD 14n).
            state.upcomingEnemies = []
            try? beginEncounter()
            return
        }
        if let scripted = scriptedRound {
            // A scripted Round of the guided Run: its own shop and enemies, no Rival, and
            // nothing drawn from the seed (GDD 14ab).
            state.upcomingEnemies = scripted.enemies.enumerated().map { dressed($1, index: $0) }
            state.shop = scripted.shop.map { ShopOffer(itemID: $0, price: content.price(of: $0)) }
            return
        }
        state.upcomingRival = rivalThisRound
        let groups = state.upcomingRival != nil ? [[]]
            : content.enemyGroups(round: state.round, regionIDs: regionIDs, encounterSpot: encounterSpot(state.round))
        state.upcomingEnemies = state.upcomingRival != nil || groups.isEmpty
            ? [] : groups[state.rng.int(below: groups.count)]
        if content.isEndless(round: state.round), content.isBossRound(state.round), let boss = endlessPassBoss {
            state.upcomingEnemies = [boss]
        }
        state.upcomingEnemies = state.upcomingEnemies.enumerated().map { dressed($1, index: $0) }
        if state.pavilion != nil {
            // The Treasure Pavilion fills the shop; Sealed offers wait untouched and the
            // others are drawn when it closes (GDD 14n).
            state.shop = state.shop.map { $0?.isSealed == true ? $0 : nil }
        } else {
            rollShop()
        }
    }

    /// This Round's script, while the guided Run is on and the Round is one of its scripted Rounds.
    public var scriptedRound: TutorialRound? {
        guard state.guided, !isEncounterRound else { return nil }
        return content.tutorial?.round(state.round)
    }

    /// Ends the guided Run's scripting: later Rounds play on the seed as usual (GDD 14ab). The
    /// Round in hand keeps its shop and enemies.
    public mutating func endGuidance() {
        if state.guided { state.guidanceEndedRound = state.round }
        state.guided = false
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
        let region = choices[state.rng.int(below: choices.count)]
        ids.append(region.id)
        state.endlessRegionIDs = ids
        let others = Array(Set(content.regions.map(\.boss)).subtracting([region.boss])).sorted()
        let other = others.isEmpty ? region.boss : others[state.rng.int(below: others.count)]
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
        let kind = candidates[state.rng.int(below: candidates.count)]
        // Never on the Rival's place (GDD 14z, M43). Saves from before M43 have no Rivals.
        let rival = state.rivalIDs.isEmpty ? nil : content.rivalSpot(round: state.round)
        let spots = content.encounterSpots.filter { $0 != rival }
        let place = spots[state.rng.int(below: spots.count)]
        state.encounterPlans = state.encounterPlans + [EncounterPlan(round: state.round + place - 1, encounterID: kind.id)]
    }

    /// Base Items the shop may offer this Run: its Sect's and the neutral ones, of those unlocked.
    var shopPool: [ItemDefinition] {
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

    /// Up to `count` different Base Items, drawn like the shop. Fewer when the pool runs out.
    mutating func drawShopItems(_ count: Int, tier: Int? = nil) -> [String] {
        var ids: [String] = []
        while ids.count < count, let id = drawShopItem(tier: tier, excluding: Set(ids)) { ids.append(id) }
        return ids
    }

    /// Draws one Base Item the way the shop does, or one of `tier` only, weighted by Element.
    /// Nil when every Item that could come up is excluded.
    mutating func drawShopItem(tier: Int? = nil, excluding: Set<String> = []) -> String? {
        var pool = shopPool, weights = shopWeights
        if let tier {
            let favored = Int(((content.balance.regionFavoredWeight ?? 1) * 10).rounded())
            pool = pool.filter { $0.tier == tier }
            weights = pool.map { $0.element == region?.favoredElement ? favored : 10 }
        }
        for i in pool.indices where excluding.contains(pool[i].id) { weights[i] = 0 }
        let total = weights.reduce(0, +)
        guard total > 0 else { return nil }
        var pick = state.rng.int(below: total)
        var index = 0
        while pick >= weights[index] { pick -= weights[index]; index += 1 }
        return pool[index].id
    }

    private mutating func rollShop() {
        // Sealed offers keep their slot and price; only the other slots are drawn, in order.
        let previous = state.shop
        state.shop = (0..<content.balance.shopSize).map { slot in
            if slot < previous.count, let kept = previous[slot], kept.isSealed { return kept }
            guard let id = drawShopItem() else { return nil }
            return ShopOffer(itemID: id, price: content.price(of: id))
        }
    }

    private mutating func rollBoons() -> [String] {
        var pool = content.boons.filter { ($0.path == nil || $0.path == state.pathID) && !state.boonIDs.contains($0.id) }
        var offers: [String] = []
        while offers.count < 3, !pool.isEmpty {
            offers.append(pool.remove(at: state.rng.int(below: pool.count)).id)
        }
        return offers
    }

    /// Every action that changes what the player owns or where it sits ends here, so chains
    /// craft in one go (GDD section 5 and 14k).
    private mutating func refineAll() -> [RefinementEvent] {
        let crafted = Refinement.settle(&state.backpack, storage: &state.storage, storageSlots: storageSlots, content: content)
        events += crafted.map(RunEvent.refined)
        return crafted
    }

    /// Hands over the events gathered since the last call, and forgets them.
    public mutating func takeEvents() -> [RunEvent] {
        defer { events = [] }
        return events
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
