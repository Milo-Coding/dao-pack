/// The Learned Play Style's view of a Run (GDD 14aa, M46): what it may do, as two steps, and
/// what it sees, as numbers. The Simulator's step mode (`--env`) serves it to the trainer, and
/// the Learned Play Style reads the same numbers when it plays, so the encoding lives here once.
///
/// An action is two picks. First a **pick**: a shop offer, an owned Item, or a choice that
/// needs nothing more (Fight, reroll, an Encounter option, a Boon...). Then, for an offer, an
/// owned Item or a cell to buy, a **target**: a cell and rotation on the grid, the Storage
/// Ring, or selling it. Masks say which picks and targets the rules allow.

// MARK: The action layout

/// The sizes of the action and observation, fixed for a content library so one network fits
/// every Sect and Cultivator, and the vocabularies the observation indexes into.
public struct LearnedSpace: Sendable, Equatable {
    public let columns: Int
    public let rows: Int
    /// Shop or Treasure Pavilion offers.
    public let offerSlots: Int
    /// Owned Items: Backpack cells plus the largest Storage Ring any Cultivator has.
    public let ownedSlots: Int
    /// Fortuitous Encounter options, Walk on included.
    public let encounterSlots: Int
    public let boonSlots: Int

    public let itemIDs: [String]
    public let enemyIDs: [String]
    public let cultivatorIDs: [String]
    public let pathIDs: [String]
    public let boonIDs: [String]
    public let regionIDs: [String]
    public let encounterIDs: [String]

    public init(content: ContentLibrary) {
        let b = content.balance
        columns = b.backpackColumns
        rows = b.backpackRows
        offerSlots = max(b.shopSize, b.pavilionSize ?? 3)
        let storage = ([b.storageRingSlots ?? 3] + content.cultivators.map {
            content.forCultivator($0).balance.storageRingSlots ?? 3
        }).max() ?? 3
        ownedSlots = columns * rows + storage
        encounterSlots = 8
        boonSlots = 3
        itemIDs = content.items.map(\.id)
        enemyIDs = content.enemies.map(\.id)
        cultivatorIDs = content.cultivators.map(\.id)
        pathIDs = content.paths.map(\.id)
        boonIDs = content.boons.map(\.id)
        regionIDs = content.regions.map(\.id)
        encounterIDs = content.encounters.map(\.id)
    }

    public var cells: Int { columns * rows }

    // Picks, in this order.
    public var offerBase: Int { 0 }
    public var ownedBase: Int { offerBase + offerSlots }
    public var sealBase: Int { ownedBase + ownedSlots }
    public var rerollPick: Int { sealBase + offerSlots }
    public var buyCellPick: Int { rerollPick + 1 }
    public var fightPick: Int { buyCellPick + 1 }
    public var passPavilionPick: Int { fightPick + 1 }
    public var enterEncounterPick: Int { passPavilionPick + 1 }
    public var encounterBase: Int { enterEncounterPick + 1 }
    public var boonBase: Int { encounterBase + encounterSlots }
    public var pickCount: Int { boonBase + boonSlots }

    // Targets: every cell with each of 4 rotations, then the Storage Ring, then selling.
    public var storageTarget: Int { cells * 4 }
    public var sellTarget: Int { cells * 4 + 1 }
    public var targetCount: Int { cells * 4 + 2 }

    public func pick(_ index: Int) -> LearnedPick? {
        switch index {
        case offerBase..<ownedBase: return .offer(index - offerBase)
        case ownedBase..<sealBase: return .owned(index - ownedBase)
        case sealBase..<rerollPick: return .seal(index - sealBase)
        case rerollPick: return .reroll
        case buyCellPick: return .buyCell
        case fightPick: return .fight
        case passPavilionPick: return .passPavilion
        case enterEncounterPick: return .enterEncounter
        case encounterBase..<boonBase: return .encounterOption(index - encounterBase)
        case boonBase..<pickCount: return .boon(index - boonBase)
        default: return nil
        }
    }

    public func index(of pick: LearnedPick) -> Int {
        switch pick {
        case .offer(let i): return offerBase + i
        case .owned(let i): return ownedBase + i
        case .seal(let i): return sealBase + i
        case .reroll: return rerollPick
        case .buyCell: return buyCellPick
        case .fight: return fightPick
        case .passPavilion: return passPavilionPick
        case .enterEncounter: return enterEncounterPick
        case .encounterOption(let i): return encounterBase + i
        case .boon(let i): return boonBase + i
        }
    }

    public func target(_ index: Int) -> LearnedTarget? {
        if index == storageTarget { return .storage }
        if index == sellTarget { return .sell }
        guard index >= 0, index < cells * 4 else { return nil }
        let cell = index / 4
        return .place(Cell(cell % columns, cell / columns), rotation: index % 4)
    }

    public func index(of target: LearnedTarget) -> Int {
        switch target {
        case .place(let cell, let rotation): return (cell.row * columns + cell.column) * 4 + rotation
        case .storage: return storageTarget
        case .sell: return sellTarget
        }
    }
}

/// The first step of an action.
public enum LearnedPick: Hashable, Sendable {
    case offer(Int)
    /// An owned Item: the Backpack's Items in reading order, then the Storage Ring's.
    case owned(Int)
    case seal(Int)
    case reroll
    case buyCell
    case fight
    case passPavilion
    case enterEncounter
    case encounterOption(Int)
    case boon(Int)

    /// Whether a target must follow.
    public var needsTarget: Bool {
        switch self {
        case .offer, .owned, .buyCell: return true
        default: return false
        }
    }
}

/// The second step: where an offer or owned Item goes, or which cell to buy (rotation 0).
public enum LearnedTarget: Hashable, Sendable {
    case place(Cell, rotation: Int)
    case storage
    case sell
}

public enum LearnedError: Error, Equatable {
    /// The pick or target is masked out.
    case masked
    case targetMissing
}

/// What one action did.
public struct LearnedStep: Hashable, Sendable {
    public var reward: Double
    /// The Run ended: defeat, or Boss 3 beaten (no Endless, GDD 14aa).
    public var done: Bool
    public var won: Bool
}

// MARK: The environment

/// One Run as the Learned Play Style plays it.
public struct LearnedEnvironment: Sendable {
    /// At most this many shop actions per Round, after which only Fight stays open (GDD 14aa).
    public static let defaultShopActionCap = 30
    /// The reward for each Round survived; winning the Run adds 1 (GDD 14aa).
    public static let defaultRoundReward = 0.02

    public let space: LearnedSpace
    /// Settable inside `GameCore` only so tests can lay out an exact Backpack.
    public internal(set) var run: Run
    /// Nil for no cap, as when replaying another player's actions.
    public let shopActionCap: Int?
    public let roundReward: Double
    /// Shop actions taken this Round.
    public private(set) var shopActions = 0
    private var countedRound: Int

    public init(content: ContentLibrary, seed: UInt64, pathID: String = "sword", cultivatorID: String? = nil,
                space: LearnedSpace? = nil, shopActionCap: Int? = LearnedEnvironment.defaultShopActionCap,
                roundReward: Double = LearnedEnvironment.defaultRoundReward) {
        self.space = space ?? LearnedSpace(content: content)
        self.run = Run(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID)
        self.shopActionCap = shopActionCap
        self.roundReward = roundReward
        self.countedRound = run.state.round
    }

    public var isDone: Bool { run.isOver || run.state.phase == .victory }

    /// True once the shop has used up its actions: only Fight, or clearing an illegal
    /// arrangement by selling or storing, stays open.
    public var capReached: Bool {
        guard let cap = shopActionCap, run.state.phase == .shop else { return false }
        return shopActions >= cap
    }

    /// Owned Items in pick order: the Backpack in reading order, then the Storage Ring.
    public var owned: [PlacedItem] { run.state.backpack.readingOrder + run.storage }

    // MARK: Masks

    public func pickMask() -> [Bool] {
        var mask = Array(repeating: false, count: space.pickCount)
        guard !isDone else { return mask }
        let state = run.state
        switch state.phase {
        case .shop:
            if run.canFight { mask[space.fightPick] = true }
            if run.canEnterEncounter { mask[space.enterEncounterPick] = true }
            let owned = self.owned
            if capReached {
                // Only what clears an illegal arrangement, so a Fight is always reachable.
                let illegal = Set(state.backpack.illegalItemIDs)
                for (k, item) in owned.prefix(space.ownedSlots).enumerated() where illegal.contains(item.id) {
                    mask[space.ownedBase + k] = true
                }
                return mask
            }
            for (slot, offer) in run.offers.prefix(space.offerSlots).enumerated() {
                if let offer, offer.price <= state.spiritStones { mask[space.offerBase + slot] = true }
            }
            for k in 0..<min(owned.count, space.ownedSlots) { mask[space.ownedBase + k] = true }
            if !run.isPavilionOpen {
                for (slot, offer) in state.shop.prefix(space.offerSlots).enumerated() where offer != nil {
                    mask[space.sealBase + slot] = true
                }
                if run.canReroll, state.spiritStones >= run.rerollCost { mask[space.rerollPick] = true }
            }
            if run.canAffordCell, !run.buyableCells.isEmpty { mask[space.buyCellPick] = true }
            if run.isPavilionOpen { mask[space.passPavilionPick] = true }
        case .encounter:
            for (i, option) in run.encounterOptions().prefix(space.encounterSlots).enumerated() where option.blocked == nil {
                mask[space.encounterBase + i] = true
            }
        case .breakthrough(let offers):
            for i in 0..<min(offers.count, space.boonSlots) { mask[space.boonBase + i] = true }
        case .pavilion, .victory, .defeat, .cashedOut:
            break
        }
        return mask
    }

    /// The targets open after `pick`, all false if it needs none or is masked.
    public func targetMask(pick index: Int) -> [Bool] {
        var mask = Array(repeating: false, count: space.targetCount)
        guard let pick = space.pick(index), pick.needsTarget, pickMask()[index] else { return mask }
        switch pick {
        case .offer(let slot):
            guard let offer = run.offers[slot], let def = run.content.item(offer.itemID) else { return mask }
            markPlacements(def.footprint, in: &mask, except: nil)
            if run.storageHasRoom { mask[space.storageTarget] = true }
        case .owned(let k):
            let item = owned[k]
            let inBackpack = run.state.backpack.item(item.id) != nil
            if !capReached {
                markPlacements(item.footprint, in: &mask, except: inBackpack ? (item.origin, item.rotation) : nil)
            }
            if inBackpack, run.storageHasRoom { mask[space.storageTarget] = true }
            mask[space.sellTarget] = true
        case .buyCell:
            for cell in run.buyableCells { mask[space.index(of: .place(cell, rotation: 0))] = true }
        default:
            break
        }
        return mask
    }

    /// Every origin and rotation where the shape lies wholly on the grid, locked or taken
    /// cells included (ADR 0005), except where the Item already sits.
    private func markPlacements(_ footprint: [Cell], in mask: inout [Bool], except current: (Cell, Int)?) {
        for rotation in 0..<4 {
            let shape = Footprint.rotate(footprint, quarterTurns: rotation)
            let width = (shape.map(\.column).max() ?? 0) + 1
            let height = (shape.map(\.row).max() ?? 0) + 1
            guard width <= space.columns, height <= space.rows else { continue }
            for row in 0...(space.rows - height) {
                for column in 0...(space.columns - width) {
                    let origin = Cell(column, row)
                    if let current, current.0 == origin, current.1 == rotation { continue }
                    mask[space.index(of: .place(origin, rotation: rotation))] = true
                }
            }
        }
    }

    // MARK: Acting

    /// The Run action a pick and target stand for, or nil if they make none.
    public func action(pick index: Int, target targetIndex: Int?) -> RunAction? {
        guard let pick = space.pick(index) else { return nil }
        let target = targetIndex.flatMap(space.target)
        switch pick {
        case .offer(let slot):
            switch target {
            case .place(let cell, let rotation): return .buy(slot: slot, origin: cell, rotation: rotation)
            case .storage: return .buyToStorage(slot: slot, rotation: 0)
            default: return nil
            }
        case .owned(let k):
            let owned = self.owned
            guard owned.indices.contains(k) else { return nil }
            let id = owned[k].id
            switch target {
            case .place(let cell, let rotation): return .move(instanceID: id, origin: cell, rotation: rotation)
            case .storage: return .store(instanceID: id)
            case .sell: return .sell(instanceID: id)
            case nil: return nil
            }
        case .buyCell:
            if case .place(let cell, 0) = target { return .buyCell(cell) }
            return nil
        case .seal(let slot): return .toggleSeal(slot: slot)
        case .reroll: return .reroll
        case .fight: return .fight
        case .passPavilion: return .passPavilion
        case .enterEncounter: return .enterEncounter
        case .encounterOption(let i):
            let options = run.encounterOptions()
            return options.indices.contains(i) ? .chooseEncounterOption(options[i].choice, knownRecipes: []) : nil
        case .boon(let i):
            guard case .breakthrough(let offers) = run.state.phase, offers.indices.contains(i) else { return nil }
            return .chooseBoon(offers[i])
        }
    }

    /// The pick and target that take `action` now, or nil if it has none (Rotate, which moving
    /// with a rotation replaces, and the Endless choices).
    public func encode(_ action: RunAction) -> (pick: Int, target: Int?)? {
        let owned = self.owned
        func ownedPick(_ id: Int) -> Int? { owned.firstIndex { $0.id == id }.map { space.index(of: .owned($0)) } }
        switch action {
        case .buy(let slot, let origin, let rotation):
            return (space.index(of: .offer(slot)), space.index(of: .place(origin, rotation: rotation)))
        case .buyToStorage(let slot, let rotation):
            return rotation == 0 ? (space.index(of: .offer(slot)), space.storageTarget) : nil
        case .sell(let id): return ownedPick(id).map { ($0, space.sellTarget) }
        case .store(let id): return ownedPick(id).map { ($0, space.storageTarget) }
        case .move(let id, let origin, let rotation):
            guard let pick = ownedPick(id), let item = owned.first(where: { $0.id == id }) else { return nil }
            return (pick, space.index(of: .place(origin, rotation: rotation ?? item.rotation)))
        case .buyCell(let cell): return (space.buyCellPick, space.index(of: .place(cell, rotation: 0)))
        case .toggleSeal(let slot): return (space.index(of: .seal(slot)), nil)
        case .reroll: return (space.rerollPick, nil)
        case .fight: return (space.fightPick, nil)
        case .passPavilion: return (space.passPavilionPick, nil)
        case .enterEncounter: return (space.enterEncounterPick, nil)
        case .chooseEncounterOption(let choice, let known):
            guard known.isEmpty, let i = run.encounterOptions().firstIndex(where: { $0.choice == choice }) else { return nil }
            return (space.index(of: .encounterOption(i)), nil)
        case .chooseBoon(let id):
            guard case .breakthrough(let offers) = run.state.phase, let i = offers.firstIndex(of: id) else { return nil }
            return (space.index(of: .boon(i)), nil)
        case .rotate, .cashOut, .continueEndless:
            return nil
        }
    }

    /// Takes one action. Throws `LearnedError.masked` for a pick or target the masks shut,
    /// leaving the Run unchanged.
    @discardableResult
    public mutating func step(pick: Int, target: Int? = nil) throws -> LearnedStep {
        guard pick >= 0, pick < space.pickCount, pickMask()[pick], let picked = space.pick(pick) else { throw LearnedError.masked }
        if picked.needsTarget {
            guard let target else { throw LearnedError.targetMissing }
            guard target >= 0, target < space.targetCount, targetMask(pick: pick)[target] else { throw LearnedError.masked }
        }
        guard let action = action(pick: pick, target: picked.needsTarget ? target : nil) else { throw LearnedError.masked }
        let clearedBefore = run.roundsCleared
        let wonBefore = run.hasWon
        let wasShop = run.state.phase == .shop
        try run.apply(action)
        if wasShop, action != .fight, action != .enterEncounter { shopActions += 1 }
        if run.state.round != countedRound {
            shopActions = 0
            countedRound = run.state.round
        }
        var reward = Double(run.roundsCleared - clearedBefore) * roundReward
        if run.hasWon, !wonBefore { reward += 1 }
        return LearnedStep(reward: reward, done: isDone, won: run.hasWon)
    }
}
