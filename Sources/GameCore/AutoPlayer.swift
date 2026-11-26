/// A simple build heuristic that plays whole Runs headlessly, for the Simulator and tests
/// (GDD section 13). Deterministic: it uses no randomness of its own.
public enum AutoPlayer {
    /// A rough value for a Backpack: damage, burn, shield and healing per second, plus health.
    public static func score(_ run: Run) -> Double {
        let analysis = run.analysis
        let byID = Dictionary(uniqueKeysWithValues: analysis.items.map { ($0.placed.id, $0) })
        // A decent player reads the Boss mechanic: burn against Mirror Skin may bounce back.
        let mirror = run.state.upcomingEnemies.compactMap { run.content.enemy($0)?.reflect }.first
        // Alchemy: a Pill also echoes, weaker, whenever a connected Pill fires.
        let echo = run.content.balance.chainEchoPercent / 100
        let chains = run.path?.gridRule == .clusters ? BattleSimulator.pillGroups(analysis.items, backpack: run.state.backpack) : [:]
        var total = 0.0
        for (index, item) in analysis.items.enumerated() {
            var value = effectValue(item, byID: byID, reach: analysis.reach)
            if let mirror, item.effects.contains(where: { $0.kind == .burn }) {
                value *= max(0, 1 - 2 * Double(mirror.burnPercent) / 100)
            }
            switch item.trigger {
            case .cooldown:
                // At most one echo per own cooldown.
                let ownRate = 1 / max(0.1, item.effectiveCooldownSeconds ?? 1)
                let triggers = chains[index]?.reduce(0.0) { sum, j in
                    sum + (analysis.items[j].effectiveCooldownSeconds.map { 1 / max(0.1, $0) } ?? 0)
                } ?? 0
                total += value * ownRate + value * echo * min(ownRate, triggers)
                // Mage head start: part of one extra firing in a battle of about 15 seconds.
                total += value * item.headStartPercent / 100 / 15
            case .battleStart:
                total += value / 15
            case .passive: break
            }
        }
        return total + Double(analysis.maxHealth) * 0.04 + Double(analysis.incomeBonus) * 0.6
            + Double(analysis.startShield) * 0.6 / 15
    }

    /// Like the battle, an Item fired by another Item does not fire its own neighbors in turn,
    /// so `allowTrigger` is false for those.
    static func effectValue(_ item: ResolvedItem, byID: [Int: ResolvedItem], reach: [Int: [Int]],
                            allowTrigger: Bool = true) -> Double {
        item.effects.reduce(0) { sum, e in
            switch e.kind {
            case .damage: return sum + Double(e.amount)
            case .damageAll: return sum + Double(e.amount) * 1.4
            case .burn: return sum + Double(e.amount * (e.amount + 1)) / 2
            case .shield, .heal: return sum + Double(e.amount) * 0.6
            // Rough values (tune): poison deals half its stacks a second for the rest of a
            // fight of about 15 s; stun, chill and weaken prevent some enemy damage.
            case .poison: return sum + Double(e.amount) * 0.5 * 5
            case .stun: return sum + Double(e.amount) / 10 * 4
            case .chill, .weaken: return sum + Double(e.amount * (e.amount + 1)) / 2 * 0.3
            case .triggerAdjacent:
                guard allowTrigger else { return sum }
                let fired = (reach[item.placed.id] ?? []).compactMap { byID[$0] }
                    .filter { $0.trigger == .cooldown && e.tag.map($0.definition.has) ?? false }
                let value = fired.reduce(0.0) { $0 + effectValue($1, byID: byID, reach: reach, allowTrigger: false) * 0.8 }
                return sum + (e.oncePerBattle ? value / 4 : value)
            }
        }
    }

    /// Plays one Run to the end. After Boss 3 it Cashes Out, or with `endless` carries on
    /// into Endless until the Cultivator falls. With `throughRound` it stops once that Round
    /// is played.
    public static func play(content: ContentLibrary, seed: UInt64, pathID: String = "sword", endless: Bool = false,
                            throughRound: Int? = nil) -> Run {
        var run = Run(content: content, seed: seed, pathID: pathID)
        while !run.isOver, throughRound.map({ run.state.round <= $0 }) ?? true {
            switch run.state.phase {
            case .shop:
                shopPavilion(&run)
                shopAndArrange(&run)
                if run.isEncounterRound { try? run.enterEncounter() } else { _ = try? run.fight() }
            case .encounter:
                resolveEncounter(&run)
            case .pavilion:
                break // only old saves; resuming one moves on to the Boons
            case .breakthrough(let offers):
                let best = offers.max { a, b in boonValue(run, a) < boonValue(run, b) } ?? offers[0]
                try? run.chooseBoon(best)
            case .victory:
                if endless { try? run.continueEndless() } else { try? run.cashOut() }
            case .defeat, .cashedOut:
                break
            }
        }
        return run
    }

    /// A rough value for where the Run stands: the Backpack's score, plus health and Spirit
    /// Stones in hand.
    static func standing(_ run: Run) -> Double {
        score(run) + Double(run.state.health) * 0.08 + Double(run.state.spiritStones) * 0.3
    }

    /// Takes the Fortuitous Encounter option that leaves the Run standing best. It never
    /// gambles: a fair stake is worth nothing on average, and trying it here would peek at the
    /// Run's generator.
    public static func resolveEncounter(_ run: inout Run, knownRecipes: Set<String> = []) {
        var best: (run: Run, value: Double)?
        for option in run.encounterOptions(knownRecipes: knownRecipes)
        where option.unavailable == nil && !option.id.hasPrefix("stake:") {
            var copy = run
            guard (try? copy.chooseEncounterOption(option.id, knownRecipes: knownRecipes)) != nil else { continue }
            let value = copy.isOver ? -1_000 : standing(copy)
            if value > (best?.value ?? -.infinity) { best = (copy, value) }
        }
        if let best { run = best.run } else { _ = try? run.chooseEncounterOption("leave") }
    }

    /// Buys the one Treasure Pavilion Item most worth its price, or Passes (GDD 14n).
    public static func shopPavilion(_ run: inout Run) {
        guard run.isPavilionOpen else { return }
        let base = score(run)
        var best: (run: Run, gain: Double)?
        for (slot, offer) in run.offers.enumerated() {
            guard let offer, offer.price <= run.state.spiritStones else { continue }
            var copy = run
            guard (try? copy.buy(slot: slot)) != nil else { continue }
            let gain = (score(copy) - base) / Double(max(1, offer.price))
            if gain > 0.05, gain > (best?.gain ?? 0) { best = (copy, gain) }
        }
        if let best { run = best.run } else { try? run.passPavilion() }
    }

    public static func boonValue(_ run: Run, _ id: String) -> Double {
        var copy = run
        try? copy.chooseBoon(id)
        return score(copy) + (id == "spirit_vein" ? 1 : 0)
    }

    public static func shopAndArrange(_ run: inout Run) {
        var rerolls = 0
        while true {
            while buyBest(&run) {}
            guard rerolls < 3, run.state.spiritStones >= run.rerollCost + content(run).price(tier: 1) else { break }
            try? run.reroll()
            rerolls += 1
        }
        craftRecipes(&run)
        arrange(&run)
    }

    /// An expert who knows every Recipe (GDD 14k): moves one ingredient next to its partner
    /// when the craft raises the score, and always when the result leads on to a further
    /// Recipe, so chains get built.
    /// `only` limits the search to those Recipes, for pricing a single offer.
    public static func craftRecipes(_ run: inout Run, only: Set<String>? = nil, rounds: Int = 4) {
        for _ in 0..<rounds {
            guard run.state.phase == .shop else { return }
            var best: (run: Run, value: Double)?
            let floor = score(run) - 0.01
            for hint in run.recipeHints where !hint.noRoom && (only?.contains(hint.recipeID) ?? true) {
                guard let recipe = run.content.recipe(hint.recipeID) else { continue }
                let chainBonus = run.content.isLastStep(recipe.result) ? 0 : 5.0
                for (mover, anchor) in [(hint.instanceIDs[1], hint.instanceIDs[0]), (hint.instanceIDs[0], hint.instanceIDs[1])] {
                    guard let still = run.state.backpack.item(anchor), let moving = run.state.backpack.item(mover) else { continue }
                    // Sorted: Set order changes between runs, and ties go to the first target tried.
                    let targets = Set(still.cells.flatMap(\.orthogonalNeighbors)).filter(run.state.backpack.isOnGrid).sorted()
                    // Free cells only: a spot over another Item could only end illegal.
                    let backpack = run.state.backpack
                    let free = backpack.unlocked.subtracting(backpack.items.filter { $0.id != mover }.flatMap(\.cells))
                    for rotation in distinctRotations(moving.footprint) {
                        let shape = Footprint.rotate(moving.footprint, quarterTurns: rotation)
                        var tried: Set<Cell> = []
                        for target in targets {
                            for offset in shape {
                                let origin = Cell(target.column - offset.column, target.row - offset.row)
                                guard tried.insert(origin).inserted,
                                      shape.allSatisfy({ free.contains($0.offset(by: origin)) }) else { continue }
                                var copy = run
                                guard let events = try? copy.move(mover, to: origin, rotation: rotation),
                                      events.contains(where: { $0.recipeID == recipe.id }),
                                      copy.state.backpack.isLegal else { continue }
                                let value = score(copy) + chainBonus
                                if value > (best?.value ?? floor) { best = (copy, value) }
                            }
                        }
                    }
                }
            }
            guard let best else { return }
            run = best.run
        }
    }

    static func content(_ run: Run) -> ContentLibrary { run.content }

    /// Buys the offer that raises the score most per Spirit Stone, selling a weak Item or
    /// buying a Backpack cell to make room if that helps. Returns false when nothing is worth
    /// buying.
    static func buyBest(_ run: inout Run) -> Bool {
        let base = score(run)
        var best: (run: Run, gain: Double)?
        for slot in run.offers.indices {
            guard let offer = run.offers[slot], offer.price <= run.state.spiritStones else { continue }
            var candidates: [(run: Run, cost: Int)] = []
            var direct = run
            let bought = (try? direct.buy(slot: slot)) != nil
            // An offer that completes a Recipe pair is worth what the craft makes.
            let completes = Set(run.recipesCompleted(byBuying: offer.itemID))
            if bought, !completes.isEmpty { craftRecipes(&direct, only: completes, rounds: 1) }
            if bought { candidates.append((direct, offer.price)) }
            // A buy that only lands in the Storage Ring does nothing in battle, so also try
            // making room in the Backpack.
            if !bought || direct.storage.count > run.storage.count {
                // Selling each Base Item; Evolved Items took a Recipe to make.
                for item in run.state.backpack.items where !(run.content.item(item.itemID)?.isEvolved ?? true) {
                    var copy = run
                    try? copy.sell(item.id)
                    if (try? copy.buy(slot: slot)) != nil, copy.storage.count <= run.storage.count {
                        candidates.append((copy, offer.price))
                    }
                }
                // Buying a cell: worth it when the cell plus the Item beat other offers per Spirit Stone.
                let cellCost = run.cellPrice
                if offer.price + cellCost <= run.state.spiritStones {
                    for cell in run.buyableCells {
                        var copy = run
                        guard (try? copy.buyCell(cell)) != nil else { continue }
                        if (try? copy.buy(slot: slot)) != nil, copy.storage.count <= run.storage.count {
                            candidates.append((copy, offer.price + cellCost))
                        }
                    }
                }
            }
            for candidate in candidates {
                let gain = (score(candidate.run) - base) / Double(max(1, candidate.cost))
                if gain > 0.05, gain > (best?.gain ?? 0) { best = (candidate.run, gain) }
            }
        }
        guard let best else { return false }
        run = best.run
        return true
    }

    static func distinctRotations(_ footprint: [Cell]) -> [Int] {
        var seen: Set<[Cell]> = []
        return (0..<4).filter { seen.insert(Footprint.rotate(footprint, quarterTurns: $0)).inserted }
    }

    /// Moves each Item to its best spot, one at a time.
    static func arrange(_ run: inout Run, passes: Int = 2) {
        let backpack = run.state.backpack
        for _ in 0..<passes {
            var improved = false
            for item in run.state.backpack.readingOrder {
                // An earlier move may have Refined this Item away.
                guard run.state.backpack.item(item.id) != nil else { continue }
                var bestScore = score(run)
                var bestRun: Run?
                // From a Legal Arrangement, a spot over another Item or a locked cell can only
                // end illegal, so skip it before paying for a copy, a move and Refinement.
                let current = run.state.backpack
                let free: Set<Cell>? = current.isLegal
                    ? current.unlocked.subtracting(current.items.filter { $0.id != item.id }.flatMap(\.cells))
                    : nil
                let rotations = distinctRotations(item.footprint).map { ($0, Footprint.rotate(item.footprint, quarterTurns: $0)) }
                for row in 0..<backpack.rows {
                    for column in 0..<backpack.columns {
                        for (rotation, shape) in rotations {
                            if let free, !shape.allSatisfy({ free.contains($0.offset(by: Cell(column, row))) }) { continue }
                            var copy = run
                            // Free moves may overlap; the AutoPlayer only keeps Legal Arrangements.
                            guard (try? copy.move(item.id, to: Cell(column, row), rotation: rotation)) != nil,
                                  copy.state.backpack.isLegal else { continue }
                            let s = score(copy)
                            if s > bestScore + 0.001 { bestScore = s; bestRun = copy }
                        }
                    }
                }
                // Swapping with another Item, which free moves no longer do on their own.
                for other in run.state.backpack.items where other.id != item.id {
                    var copy = run
                    guard let mine = copy.state.backpack.item(item.id),
                          (try? copy.move(item.id, to: other.origin)) != nil,
                          (try? copy.move(other.id, to: mine.origin)) != nil,
                          copy.state.backpack.isLegal else { continue }
                    let s = score(copy)
                    if s > bestScore + 0.001 { bestScore = s; bestRun = copy }
                }
                if let bestRun { run = bestRun; improved = true }
            }
            if !improved { break }
        }
    }
}
