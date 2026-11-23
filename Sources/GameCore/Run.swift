import Foundation

/// One Item offered in the shop.
public struct ShopOffer: Codable, Hashable, Sendable {
    public var itemID: String
    public var tier: Int
    public var price: Int
    /// Sealed by the player: kept through rerolls and new Rounds (GDD 14j). Optional so saves
    /// from before M11 still load.
    public var sealed: Bool?

    public init(itemID: String, tier: Int, price: Int, sealed: Bool? = nil) {
        self.itemID = itemID; self.tier = tier; self.price = price; self.sealed = sealed
    }

    public var isSealed: Bool { sealed ?? false }
}

public enum RunPhase: Codable, Hashable, Sendable {
    /// Shop and arrange.
    case shop
    /// Pick one of the offered Boon ids. Also follows each Endless Boss, without new cells.
    case breakthrough(offers: [String])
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
public struct RunState: Codable, Hashable, Sendable {
    public var seed: UInt64
    public var rng: SeededGenerator
    public var pathID: String
    public var round: Int
    public var phase: RunPhase
    public var health: Int
    public var spiritStones: Int
    public var backpack: Backpack
    /// Nil entries were bought this Round.
    public var shop: [ShopOffer?]
    public var rerollsThisRound: Int
    public var boonIDs: [String]
    /// Enemy ids for this Round's battle, picked at the start of the Round.
    public var upcomingEnemies: [String]
    public var nextInstanceID: Int
    public var lastBattle: BattleReport?
    /// Total battle seconds so far, used by the Simulator to estimate Run length.
    public var battleSeconds: Double
    /// Item ids the shop may offer, fixed when the Run starts. Nil means every Item.
    /// Optional so saves from before M5 still load.
    public var itemPool: [String]?
    /// Bosses beaten in this Run. Optional so saves from before M5 still load.
    public var bossesDefeated: Int?
    /// True once the Run has continued into Endless. Optional so saves from before M7 still load.
    public var endless: Bool?
    /// The last Round won. Optional so saves from before M7 still load.
    public var roundsCleared: Int?
    /// Items in the Storage Ring (GDD section 3). Optional so saves from before M8 still load.
    public var storage: [PlacedItem]?
    /// The Run's Region for each slot, picked when the Run starts (GDD section 2). Optional
    /// so saves from before M9 still load; they get the first Region of each slot.
    public var regionIDs: [String]?
    /// Backpack cells bought in the shop this Run. Optional so saves from before M9 still load.
    public var cellsBought: Int?
}

/// Refinement that happened as the result of an action.
public struct RefinementEvent: Hashable, Sendable {
    /// The Item that resulted: the same Item one Tier up, or a Recipe's evolved Item.
    public var itemID: String
    public var newTier: Int
    public var instanceID: Int
    /// Set when a Recipe made the Item.
    public var recipeID: String?
}

/// A Recipe whose two ingredients are both in the Backpack but not yet adjacent.
/// The app shows it as a hint (a "?" for undiscovered Recipes, GDD section 5).
public struct RecipeHint: Hashable, Sendable {
    public var recipeID: String
    /// One instance of each ingredient.
    public var instanceIDs: [Int]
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
        state.cellsBought = 0
        startRound()
    }

    public init(content: ContentLibrary, state: RunState) {
        self.content = content
        self.state = state
    }

    // MARK: Derived values

    public var path: PathDefinition? { content.path(state.pathID) }
    public var boons: [BoonDefinition] { state.boonIDs.compactMap(content.boon) }
    public var modifiers: RunModifiers { RunModifiers(path: path, boons: boons, balance: content.balance) }

    public var analysis: BuildAnalysis {
        BuildAnalysis(backpack: state.backpack, content: content, pathID: state.pathID, modifiers: modifiers)
    }

    public var maxHealth: Int { analysis.maxHealth }

    /// The Run's Region for each slot.
    public var regionIDs: [String] { state.regionIDs ?? content.defaultRegionIDs }

    /// The Region this Round belongs to.
    public var region: RegionDefinition? { content.region(round: state.round, regionIDs: regionIDs) }

    /// What the next bought cell costs.
    public var cellPrice: Int { content.cellPrice(bought: state.cellsBought ?? 0) }

    /// Locked cells that can be bought now: buyable cells touching an unlocked cell.
    public var buyableCells: [Cell] {
        let backpack = state.backpack
        return (content.balance.buyableCells ?? []).filter { cell in
            !backpack.isUnlocked(cell) && cell.orthogonalNeighbors.contains(where: backpack.isUnlocked)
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

    public var isEndless: Bool { state.endless ?? false }

    /// True once Boss 3 is beaten, whatever happens in Endless after.
    public var hasWon: Bool { roundsCleared >= content.balance.rounds }

    /// The last Round won.
    public var roundsCleared: Int {
        if let cleared = state.roundsCleared { return cleared }
        switch state.phase {
        case .victory, .breakthrough: return state.round
        default: return max(0, state.round - 1)
        }
    }

    /// Cash Out is offered after Boss 3 and after any Endless Round (GDD section 2).
    public var canCashOut: Bool {
        switch state.phase {
        case .victory: return true
        case .shop, .breakthrough: return isEndless
        case .defeat, .cashedOut: return false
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

    /// Recipes whose ingredients are both owned but not adjacent, in content order.
    public var recipeHints: [RecipeHint] {
        let items = state.backpack.items.sorted { $0.id < $1.id }
        return content.recipes.compactMap { recipe in
            guard let a = items.first(where: { $0.itemID == recipe.ingredients[0] }),
                  let b = items.first(where: { $0.itemID == recipe.ingredients[1] }) else { return nil }
            return RecipeHint(recipeID: recipe.id, instanceIDs: [a.id, b.id])
        }
    }

    /// Items in the Storage Ring, oldest first.
    public var storage: [PlacedItem] { state.storage ?? [] }

    public var storageSlots: Int { content.balance.storageRingSlots ?? 3 }

    public var storageHasRoom: Bool { storage.count < storageSlots }

    /// True if the battle can start: the Backpack is a Legal Arrangement (GDD section 3).
    public var canFight: Bool { state.phase == .shop && state.backpack.isLegal }

    /// An owned Item, in the Backpack or the Storage Ring.
    public func ownedItem(_ id: Int) -> PlacedItem? { state.backpack.item(id) ?? storage.first { $0.id == id } }

    // MARK: Shop

    /// False when every shop slot holds a Sealed offer: there is nothing to reroll.
    public var canReroll: Bool {
        !(state.shop.count == content.balance.shopSize && state.shop.allSatisfy { $0?.isSealed ?? false })
    }

    /// Seals or unseals a shop offer (GDD 14j). Free and unlimited.
    public mutating func toggleSeal(slot: Int) throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard state.shop.indices.contains(slot), let offer = state.shop[slot] else { throw RunError.soldOut }
        state.shop[slot]?.sealed = offer.isSealed ? nil : true
    }

    public mutating func reroll() throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard canReroll else { throw RunError.allSealed }
        let cost = rerollCost
        guard state.spiritStones >= cost else { throw RunError.notEnoughSpiritStones }
        state.spiritStones -= cost
        state.rerollsThisRound += 1
        rollShop()
    }

    /// Buys a shop offer and places it in the first free spot it fits, else in the Storage
    /// Ring. If neither has room but it completes a set of three, it is Refined straight away.
    /// Used by the AutoPlayer; the app buys by dragging (`buy(slot:at:rotation:)`).
    @discardableResult
    public mutating func buy(slot: Int) throws -> [RefinementEvent] {
        let (offer, def) = try checkOffer(slot)
        if let fit = state.backpack.firstFit(footprint: def.footprint) {
            return try buy(slot: slot, at: fit.origin, rotation: fit.rotation)
        }
        if storageHasRoom || completesSet(offer) { return try buyToStorage(slot: slot) }
        throw RunError.noRoom
    }

    /// Buys a shop offer dropped on the Backpack at `origin` with `rotation`. Like any free
    /// move it may land over another Item or on locked cells (GDD section 3, ADR 0005).
    @discardableResult
    public mutating func buy(slot: Int, at origin: Cell, rotation: Int = 0) throws -> [RefinementEvent] {
        let (offer, def) = try checkOffer(slot)
        let instance = PlacedItem(id: state.nextInstanceID, itemID: def.id, tier: offer.tier, footprint: def.footprint,
                                  origin: origin, rotation: (rotation % 4 + 4) % 4)
        do { try state.backpack.placeFreely(instance) } catch { throw RunError.offGrid }
        state.nextInstanceID += 1
        pay(offer, slot: slot)
        return refineAll()
    }

    /// Buys a shop offer into the Storage Ring. If the ring is full but the offer completes
    /// a set of three, it is Refined straight away.
    @discardableResult
    public mutating func buyToStorage(slot: Int, rotation: Int = 0) throws -> [RefinementEvent] {
        let (offer, def) = try checkOffer(slot)
        if !storageHasRoom {
            guard completesSet(offer) else { throw RunError.storageFull }
            pay(offer, slot: slot)
            let copies = ownedItems.filter { $0.itemID == offer.itemID && $0.tier == offer.tier }.sorted { $0.id < $1.id }
            return [refine(keeping: copies[0], removing: [copies[1].id])] + refineAll()
        }
        let instance = PlacedItem(id: takeInstanceID(), itemID: def.id, tier: offer.tier, footprint: def.footprint,
                                  origin: Cell(0, 0), rotation: (rotation % 4 + 4) % 4)
        state.storage = storage + [instance]
        pay(offer, slot: slot)
        return refineAll()
    }

    /// Sells an Item from the Backpack or the Storage Ring for half its cost.
    public mutating func sell(_ instanceID: Int) throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard let item = takeOwned(instanceID) else { throw RunError.unknownItem }
        state.spiritStones += content.sellValue(of: item.itemID, tier: item.tier)
    }

    public func sellValue(of instanceID: Int) -> Int {
        guard let item = ownedItem(instanceID) else { return 0 }
        return content.sellValue(of: item.itemID, tier: item.tier)
    }

    /// Buys a locked cell of the Backpack (GDD section 9). It stays unlocked for the Run.
    public mutating func buyCell(_ cell: Cell) throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard buyableCells.contains(cell) else { throw RunError.cellNotForSale }
        let price = cellPrice
        guard state.spiritStones >= price else { throw RunError.notEnoughSpiritStones }
        state.spiritStones -= price
        state.cellsBought = (state.cellsBought ?? 0) + 1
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
            state.storage![index].rotation = (state.storage![index].rotation + 1) % 4
            return []
        }
        do { try state.backpack.rotate(instanceID) } catch { throw RunError.unknownItem }
        return refineAll()
    }

    /// Moves an Item from the Backpack into a free Storage Ring slot.
    public mutating func store(_ instanceID: Int) throws {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard state.backpack.item(instanceID) != nil else { throw RunError.unknownItem }
        guard storageHasRoom else { throw RunError.storageFull }
        let item = try! state.backpack.remove(instanceID)
        state.storage = storage + [item]
    }

    // MARK: Battle

    /// Fights this Round's enemies and advances the Run.
    @discardableResult
    public mutating func fight() throws -> BattleReport {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard state.backpack.isLegal else { throw RunError.illegalArrangement }
        let report = BattleSimulator.run(backpack: state.backpack, content: content, pathID: state.pathID,
                                         modifiers: modifiers, health: state.health,
                                         enemyIDs: state.upcomingEnemies, round: state.round)
        state.lastBattle = report
        state.battleSeconds += report.seconds
        for id in report.consumed { _ = try? state.backpack.remove(id) }
        state.health = report.endHealth

        guard report.outcome == .victory else {
            state.phase = .defeat
            return report
        }
        if state.upcomingEnemies.contains(where: { content.enemy($0)?.boss ?? false }) {
            state.bossesDefeated = (state.bossesDefeated ?? 0) + 1
        }
        let max = maxHealth
        state.health = min(max, state.health + Int((Double(max) * content.balance.winHealPercent / 100).rounded()))
        state.spiritStones += income

        state.roundsCleared = state.round

        if state.round == content.balance.rounds && !isEndless {
            state.phase = .victory
        } else if content.endlessBoss(round: state.round, regionIDs: regionIDs) != nil {
            // An Endless Boss: a full heal and a Boon, but no cells are left to unlock.
            state.health = maxHealth
            let offers = rollBoons()
            if offers.isEmpty {
                state.round += 1
                startRound()
            } else {
                state.phase = .breakthrough(offers: offers)
            }
        } else if let index = content.balance.breakthroughRounds.firstIndex(of: state.round) {
            state.backpack.unlock(content.balance.breakthroughUnlocks[index])
            state.health = maxHealth
            state.phase = .breakthrough(offers: rollBoons())
        } else {
            state.round += 1
            startRound()
        }
        return report
    }

    /// Picks one of the offered Boons at a Breakthrough and starts the next Round.
    public mutating func chooseBoon(_ boonID: String) throws {
        guard case .breakthrough(let offers) = state.phase else { throw RunError.wrongPhase }
        guard offers.contains(boonID), content.boon(boonID) != nil else { throw RunError.unknownBoon }
        state.boonIDs.append(boonID)
        state.health = maxHealth
        state.round += 1
        state.phase = .shop
        startRound()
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
        state.round += 1
        state.phase = .shop
        startRound()
    }

    // MARK: Internals

    /// Every Item the player owns: the Backpack's, then the Storage Ring's.
    private var ownedItems: [PlacedItem] { state.backpack.items + storage }

    private func checkOffer(_ slot: Int) throws -> (ShopOffer, ItemDefinition) {
        guard state.phase == .shop else { throw RunError.wrongPhase }
        guard state.shop.indices.contains(slot), let offer = state.shop[slot] else { throw RunError.soldOut }
        guard state.spiritStones >= offer.price else { throw RunError.notEnoughSpiritStones }
        guard let def = content.item(offer.itemID) else { throw RunError.unknownItem }
        return (offer, def)
    }

    /// Two owned copies of the offer at its Tier, so buying it Refines a set of three.
    private func completesSet(_ offer: ShopOffer) -> Bool {
        offer.tier < ContentLibrary.maxTier
            && ownedItems.filter { $0.itemID == offer.itemID && $0.tier == offer.tier }.count >= 2
    }

    private mutating func pay(_ offer: ShopOffer, slot: Int) {
        state.spiritStones -= offer.price
        state.shop[slot] = nil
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
        let groups = content.encounterGroups(round: state.round, regionIDs: regionIDs)
        state.upcomingEnemies = groups[Int.random(in: 0..<groups.count, using: &state.rng)]
        rollShop()
    }

    private mutating func rollShop() {
        let allowed = state.itemPool.map(Set.init)
        let pool = content.shopItems.filter {
            ($0.paths == nil || $0.paths!.contains(state.pathID)) && (allowed?.contains($0.id) ?? true)
        }
        let odds = content.balance.tierOdds.last { $0.fromRound <= state.round } ?? content.balance.tierOdds[0]
        let total = odds.weights.reduce(0, +)
        // The Region's favored Element weighs more (GDD section 9). Whole-number weights in
        // tenths keep the roll exact.
        let favored = region?.favoredElement
        let favoredWeight = Int(((content.balance.regionFavoredWeight ?? 1) * 10).rounded())
        let weights = pool.map { $0.element == favored ? favoredWeight : 10 }
        let weightTotal = weights.reduce(0, +)
        // Sealed offers keep their slot, Tier and price; only the other slots are drawn, in
        // order, so a Run with no Seals draws exactly as before.
        let previous = state.shop
        state.shop = (0..<content.balance.shopSize).map { slot in
            if slot < previous.count, let kept = previous[slot], kept.isSealed { return kept }
            var pick = Int.random(in: 0..<weightTotal, using: &state.rng)
            var index = 0
            while pick >= weights[index] { pick -= weights[index]; index += 1 }
            let item = pool[index]
            var roll = Int.random(in: 0..<total, using: &state.rng)
            var tier = 1
            for (i, weight) in odds.weights.enumerated() {
                if roll < weight { tier = i + 1; break }
                roll -= weight
            }
            tier = min(tier, ContentLibrary.maxTier - 1) // Tier 3 never appears in the shop.
            return ShopOffer(itemID: item.id, tier: tier, price: content.price(of: item.id, tier: tier))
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

    /// Refines every set of three identical Items of the same Tier, wherever they are, then
    /// every pair of adjacent Recipe ingredients, repeating until nothing changes (GDD section 5).
    private mutating func refineAll() -> [RefinementEvent] {
        var events: [RefinementEvent] = []
        while true {
            let groups = Dictionary(grouping: ownedItems.filter { $0.tier < ContentLibrary.maxTier }) {
                "\($0.itemID)#\($0.tier)"
            }
            if let set = groups.values.filter({ $0.count >= 3 }).min(by: { $0[0].id < $1[0].id }) {
                let sorted = set.sorted { $0.id < $1.id }
                events.append(refine(keeping: sorted[0], removing: [sorted[1].id, sorted[2].id]))
            } else if let event = refineRecipe() {
                events.append(event)
            } else {
                break
            }
        }
        return events
    }

    /// Crafts the first Recipe (in content order) whose ingredients sit adjacent, using the
    /// oldest such pair. The evolved Item is one Tier above the higher ingredient, at least
    /// Tier 2 and at most Tier 3. It covers the older ingredient's cell if it can, else the
    /// other's, else the first spot it fits; with no room the ingredients stay as they are.
    /// Only legally placed Items count: no Recipe fires through an overlap or a locked cell.
    private mutating func refineRecipe() -> RefinementEvent? {
        let illegal = Set(state.backpack.illegalItemIDs)
        let items = state.backpack.items.filter { !illegal.contains($0.id) }.sorted { $0.id < $1.id }
        for recipe in content.recipes {
            guard let result = content.item(recipe.result) else { continue }
            let firsts = items.filter { $0.itemID == recipe.ingredients[0] }
            let seconds = items.filter { $0.itemID == recipe.ingredients[1] }
            let pairs = firsts.flatMap { a in seconds.map { (a, $0) } }
                .filter { state.backpack.areAdjacent($0.0, $0.1) }
                .sorted { (min($0.0.id, $0.1.id), max($0.0.id, $0.1.id)) < (min($1.0.id, $1.1.id), max($1.0.id, $1.1.id)) }
            for (a, b) in pairs {
                let (older, newer) = a.id < b.id ? (a, b) : (b, a)
                var trial = state.backpack
                _ = try? trial.remove(older.id)
                _ = try? trial.remove(newer.id)
                guard let spot = Self.spot(for: result.footprint, covering: older, in: trial)
                        ?? Self.spot(for: result.footprint, covering: newer, in: trial)
                        ?? trial.firstFit(footprint: result.footprint).map({ ($0.origin, $0.rotation) }) else { continue }
                let tier = min(ContentLibrary.maxTier, max(2, max(a.tier, b.tier) + 1))
                let evolved = PlacedItem(id: older.id, itemID: result.id, tier: tier, footprint: result.footprint,
                                         origin: spot.0, rotation: spot.1)
                try! trial.place(evolved)
                state.backpack = trial
                return RefinementEvent(itemID: result.id, newTier: tier, instanceID: older.id, recipeID: recipe.id)
            }
        }
        return nil
    }

    /// A free spot for `footprint` that covers `item`'s top-left cell: its own origin and
    /// rotation first, then any other, in reading order.
    private static func spot(for footprint: [Cell], covering item: PlacedItem, in backpack: Backpack) -> (Cell, Int)? {
        let anchor = item.anchor
        var candidates = [(item.origin, item.rotation)]
        for rotation in 0..<4 {
            for cell in Footprint.rotate(footprint, quarterTurns: rotation) {
                candidates.append((Cell(anchor.column - cell.column, anchor.row - cell.row), rotation))
            }
        }
        let ordered = [candidates[0]] + candidates.dropFirst().sorted { ($0.0, $0.1) < ($1.0, $1.1) }
        return ordered.first { backpack.canOccupy(PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1)) }
    }

    /// The kept Item moves up one Tier where it stands, in the Backpack or the Storage Ring;
    /// the others are removed.
    private mutating func refine(keeping kept: PlacedItem, removing: [Int]) -> RefinementEvent {
        for id in removing { _ = takeOwned(id) }
        let tier = kept.tier + 1
        if let index = storage.firstIndex(where: { $0.id == kept.id }) {
            state.storage![index].tier = tier
        } else {
            try? state.backpack.setTier(kept.id, tier)
        }
        return RefinementEvent(itemID: kept.itemID, newTier: tier, instanceID: kept.id)
    }
}

// MARK: Saving

/// `run.json`: a versioned mid-Run save (GDD section 13).
public struct RunSave: Codable {
    public var schemaVersion: Int
    public var state: RunState

    public enum SaveError: Error { case unsupportedVersion(Int) }

    public static func encode(_ state: RunState) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(RunSave(schemaVersion: GameCore.saveSchemaVersion, state: state))
    }

    public static func decode(_ data: Data) throws -> RunState {
        let save = try JSONDecoder().decode(RunSave.self, from: data)
        guard save.schemaVersion == GameCore.saveSchemaVersion else {
            throw SaveError.unsupportedVersion(save.schemaVersion)
        }
        return save.state
    }
}
