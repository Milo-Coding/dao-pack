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
        let chains = analysis.pillChains
        var total = 0.0
        let weights = Weights(run.content)
        for (index, item) in analysis.items.enumerated() {
            var value = effectValue(item, byID: byID, reach: analysis.reach, weights: weights)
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
                            weights: Weights, allowTrigger: Bool = true) -> Double {
        item.effects.reduce(0) { sum, e in
            switch e.kind {
            case .triggerAdjacent:
                guard allowTrigger else { return sum }
                let fired = (reach[item.placed.id] ?? []).compactMap { byID[$0] }
                    .filter { $0.trigger == .cooldown && e.tag.map($0.definition.has) ?? false }
                let value = fired.reduce(0.0) { $0 + effectValue($1, byID: byID, reach: reach, weights: weights, allowTrigger: false) * 0.8 }
                return sum + value * e.limitShare * e.expectedShare
            default:
                return sum + weights.value(e.kind, amount: e.amount) * e.expectedShare
            }
        }
    }

    /// The kinds `score()` values, in the order `scoreParts` lists them.
    public static let weightedKinds: [EffectKind] = [.damage, .damageAll, .burn, .shield, .heal, .poison, .stun, .chill, .weaken]

    /// Rough values (tune), used when `balance.json` has no fitted weight: burn and chill
    /// count their stacks' total, poison deals half its stacks a second for the rest of a
    /// fight of about 15 s, and stun, chill and weaken prevent some enemy damage.
    public static let defaultWeights: [EffectKind: Double] = [
        .damage: 1, .damageAll: 1.4, .burn: 1, .shield: 0.6, .heal: 0.6, .poison: 2.5, .stun: 4, .chill: 0.3, .weaken: 0.3,
    ]

    /// Each kind's weight, from `balance.json` or the defaults.
    struct Weights {
        let byKind: [EffectKind: Double]

        init(_ content: ContentLibrary) {
            var w = AutoPlayer.defaultWeights
            for (name, value) in content.balance.autoPlayerWeights ?? [:] {
                if let kind = EffectKind(rawValue: name) { w[kind] = value }
            }
            byKind = w
        }

        /// One effect's raw amount, before its weight: burn, chill and weaken count stack
        /// totals, stun counts seconds.
        static func raw(_ kind: EffectKind, amount: Int) -> Double {
            switch kind {
            case .burn, .chill, .weaken: return Double(amount * (amount + 1)) / 2
            case .stun: return Double(amount) / 10
            case .triggerAdjacent: return 0
            default: return Double(amount)
            }
        }

        func value(_ kind: EffectKind, amount: Int) -> Double { Weights.raw(kind, amount: amount) * (byKind[kind] ?? 0) }
    }

    /// What `score()` adds up for each kind in `weightedKinds`, before the weights, so the
    /// Simulator can fit them to measured Worth (M26f). The weighted sum of these plus the
    /// Backpack's health, income and starting shield terms is the score.
    public static func scoreParts(_ run: Run) -> [Double] {
        let analysis = run.analysis
        let byID = Dictionary(uniqueKeysWithValues: analysis.items.map { ($0.placed.id, $0) })
        let mirror = run.state.upcomingEnemies.compactMap { run.content.enemy($0)?.reflect }.first
        let echo = run.content.balance.chainEchoPercent / 100
        let chains = analysis.pillChains
        var parts = Array(repeating: 0.0, count: weightedKinds.count)
        /// Raw amounts by kind for one firing, with fired neighbors counted at 0.8.
        func raw(_ item: ResolvedItem, allowTrigger: Bool) -> [Double] {
            var out = Array(repeating: 0.0, count: weightedKinds.count)
            for e in item.effects {
                if e.kind == .triggerAdjacent {
                    guard allowTrigger else { continue }
                    let fired = (analysis.reach[item.placed.id] ?? []).compactMap { byID[$0] }
                        .filter { $0.trigger == .cooldown && e.tag.map($0.definition.has) ?? false }
                    for f in fired {
                        for (k, v) in raw(f, allowTrigger: false).enumerated() { out[k] += v * 0.8 * e.limitShare * e.expectedShare }
                    }
                } else if let k = weightedKinds.firstIndex(of: e.kind) {
                    out[k] += Weights.raw(e.kind, amount: e.amount) * e.expectedShare
                }
            }
            return out
        }
        for (index, item) in analysis.items.enumerated() {
            var value = raw(item, allowTrigger: true)
            if let mirror, item.effects.contains(where: { $0.kind == .burn }) {
                value = value.map { $0 * max(0, 1 - 2 * Double(mirror.burnPercent) / 100) }
            }
            let rate: Double
            switch item.trigger {
            case .cooldown:
                let ownRate = 1 / max(0.1, item.effectiveCooldownSeconds ?? 1)
                let triggers = chains[index]?.reduce(0.0) { sum, j in
                    sum + (analysis.items[j].effectiveCooldownSeconds.map { 1 / max(0.1, $0) } ?? 0)
                } ?? 0
                rate = ownRate + echo * min(ownRate, triggers) + item.headStartPercent / 100 / 15
            case .battleStart: rate = 1.0 / 15
            case .passive: rate = 0
            }
            for k in parts.indices { parts[k] += value[k] * rate }
        }
        return parts
    }

    /// The part of `score()` that is not an effect: health, income and starting shield.
    public static func scoreRest(_ run: Run) -> Double {
        let analysis = run.analysis
        return Double(analysis.maxHealth) * 0.04 + Double(analysis.incomeBonus) * 0.6 + Double(analysis.startShield) * 0.6 / 15
    }

    /// Plays one Run to the end. After Boss 3 it Cashes Out, or with `endless` carries on
    /// into Endless until the Cultivator falls. With `throughRound` it stops once that Round
    /// is played.
    public static func play(content: ContentLibrary, seed: UInt64, pathID: String = "sword", cultivatorID: String? = nil,
                            endless: Bool = false, throughRound: Int? = nil, style: PlayStyle = .expert) -> Run {
        var observer = NoObserver()
        return play(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID, endless: endless,
                    throughRound: throughRound, style: style, observer: &observer)
    }

    /// Plays one Run to the end, telling `observer` what happens (GDD 14x).
    /// - `cultivatorID`: who plays; nil plays the Sect's Disciple.
    /// - `unlockedItemIDs`: limits the shop, as for a player who has not unlocked every Item.
    /// - `freezeAfter`: after this Round, stop shopping and arranging: Pass the Treasure
    ///   Pavilion, Walk on from every Encounter, and fight with the Backpack as it stands.
    /// - `recordActions`: keep every action taken in the returned Run's `actionLog` (M46).
    public static func play<Observer: AutoPlayObserver>(
        content: ContentLibrary, seed: UInt64, pathID: String = "sword", cultivatorID: String? = nil, endless: Bool = false,
        throughRound: Int? = nil, style: PlayStyle = .expert, unlockedItemIDs: Set<String>? = nil,
        freezeAfter: Int? = nil, recordActions: Bool = false, observer: inout Observer
    ) -> Run {
        var run = Run(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID, unlockedItemIDs: unlockedItemIDs)
        if recordActions { run.startRecording() }
        var style = style
        while !run.isOver, throughRound.map({ run.state.round <= $0 }) ?? true {
            let frozen = freezeAfter.map { run.state.round > $0 } ?? false
            switch run.state.phase {
            case .shop:
                if frozen {
                    if run.isPavilionOpen { try? run.passPavilion() }
                } else {
                    updateFavorites(run, &style)
                    if run.isPavilionOpen {
                        let before = run
                        shopPavilion(&run)
                        observer.didVisitPavilion(before: before, after: run)
                    }
                    shopAndArrange(&run, style: style)
                }
                if run.isEncounterRound { try? run.enterEncounter(); continue }
                let round = run.state.round
                observer.willFight(run)
                if let report = try? run.fight() { observer.didFight(report, round: round, shopped: !frozen) }
            case .encounter:
                if frozen {
                    _ = try? run.chooseEncounterOption(.walkOn)
                } else {
                    let before = run
                    let choice = resolveEncounter(&run)
                    observer.didChoose(choice, before: before)
                }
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
    /// Returns the choice taken.
    @discardableResult
    public static func resolveEncounter(_ run: inout Run, knownRecipes: Set<String> = []) -> EncounterChoice {
        var best: (run: Run, choice: EncounterChoice, value: Double)?
        for option in run.encounterOptions(knownRecipes: knownRecipes) where option.blocked == nil {
            if case .stake = option.choice { continue }
            var copy = run
            guard (try? copy.chooseEncounterOption(option.choice, knownRecipes: knownRecipes)) != nil else { continue }
            let value = copy.isOver ? -1_000 : standing(copy)
            if value > (best?.value ?? -.infinity) { best = (copy, option.choice, value) }
        }
        if let best { run = best.run; return best.choice }
        _ = try? run.chooseEncounterOption(.walkOn)
        return .walkOn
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

    public static func shopAndArrange(_ run: inout Run, style: PlayStyle = .expert) {
        var rerolls = 0
        let fixed = Set(style.favorites)
        // Test battles in this shop: the battle's inputs other than the Backpack stay the same.
        var battles: [Backpack: Double] = [:]
        while true {
            while buyBest(&run, style: style, battles: &battles) {}
            guard rerolls < style.rerolls,
                  run.state.spiritStones >= run.rerollCost + content(run).price(tier: 1) * style.rerollReserveTiers else { break }
            try? run.reroll()
            rerolls += 1
        }
        seal(&run, style: style)
        if style.craftsRecipes { craftRecipes(&run, fixed: fixed) }
        arrange(&run, passes: style.arrangePasses, fixed: fixed)
    }

    /// Favorites (GDD 14r): at the first shop after a Boss, the held Item with the highest
    /// Worth per cell takes the place of the weakest held favorite when it has
    /// `favoriteSwapFactor` times its Worth per cell. One swap per Boss.
    public static func updateFavorites(_ run: Run, _ style: inout PlayStyle) {
        guard !style.favorites.isEmpty, run.state.phase == .shop, run.state.round > 1,
              run.content.roundInRegion(run.state.round) == 1, !run.isEncounterRound else { return }
        let worth = worthPerCell(run)
        let held = style.favorites.filter { worth[$0] != nil }
        guard let weakest = held.min(by: { worth[$0]! < worth[$1]! }),
              let best = worth.filter({ !style.favorites.contains($0.key) }).max(by: { ($0.value, $1.key) < ($1.value, $0.key) }),
              best.value > 0, best.value >= worth[weakest]! * style.favoriteSwapFactor else { return }
        style.favorites[style.favorites.firstIndex(of: weakest)!] = best.key
    }

    /// How well a battle went: enemy health taken off plus the Cultivator's health left, so an
    /// Item that kills faster or keeps the Cultivator alive both count (GDD 14q).
    public static func battleValue(_ report: BattleReport) -> Double {
        let left = report.events.last?.enemyHealth ?? report.enemies.map(\.maxHealth)
        let removed = zip(report.enemies, left).reduce(0) { $0 + $1.0.maxHealth - max(0, $1.1) }
        return Double(removed + report.endHealth)
    }

    /// Each held Item's Worth per cell in the coming battle, by Item id (the best copy).
    public static func worthPerCell(_ run: Run) -> [String: Double] {
        let full = battleValue(run.trialFight(run.state.backpack))
        var worth: [String: Double] = [:]
        for placed in run.state.backpack.items {
            let value = worthLost(run, full: full, without: [placed.id]) / Double(max(1, placed.footprint.count))
            worth[placed.itemID] = max(worth[placed.itemID] ?? -.infinity, value)
        }
        return worth
    }

    /// What the coming battle loses when these Items are taken out of the Backpack: its
    /// `battleValue` with them (`full`) minus without them (GDD 14q).
    public static func worthLost(_ run: Run, full: Double, without ids: [Int]) -> Double {
        var without = run.state.backpack
        for id in ids { _ = try? without.remove(id) }
        return full - battleValue(run.trialFight(without))
    }

    /// An expert who knows every Recipe (GDD 14k): moves one ingredient next to its partner
    /// when the craft raises the score, and always when the result leads on to a further
    /// Recipe, so chains get built.
    /// `only` limits the search to those Recipes, for pricing a single offer.
    /// Items whose id is in `fixed` are never the one moved.
    public static func craftRecipes(_ run: inout Run, only: Set<String>? = nil, rounds: Int = 4, fixed: Set<String> = []) {
        for _ in 0..<rounds {
            guard run.state.phase == .shop else { return }
            var best: (run: Run, value: Double)?
            let floor = score(run) - 0.01
            for hint in run.recipeHints where !hint.noRoom && (only?.contains(hint.recipeID) ?? true) {
                guard let recipe = run.content.recipe(hint.recipeID) else { continue }
                let chainBonus = run.content.isLastStep(recipe.result) ? 0 : 5.0
                for (mover, anchor) in [(hint.instanceIDs[1], hint.instanceIDs[0]), (hint.instanceIDs[0], hint.instanceIDs[1])] {
                    guard let still = run.state.backpack.item(anchor), let moving = run.state.backpack.item(mover),
                          !fixed.contains(moving.itemID) else { continue }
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
    /// With `style.testBattles`, the best few buys by score each fight the next battle, and the
    /// one that does best there is bought, ties going to the higher score (GDD 14r, M26d).
    /// `battles` caches test battle values by Backpack for the current shop.
    static func buyBest(_ run: inout Run, style: PlayStyle = .expert) -> Bool {
        var battles: [Backpack: Double] = [:]
        return buyBest(&run, style: style, battles: &battles)
    }

    static func buyBest(_ run: inout Run, style: PlayStyle, battles: inout [Backpack: Double]) -> Bool {
        let base = score(run)
        var best: (run: Run, gain: Double, cost: Int)?
        var shortlist: [(run: Run, gain: Double, cost: Int)] = []
        var bestFavorite: (run: Run, gain: Double)?
        var ranked: [(run: Run, gain: Double)] = []
        let fixed = Set(style.favorites)
        for slot in run.offers.indices {
            guard let offer = run.offers[slot], offer.price <= run.state.spiritStones,
                  allowed(offer.itemID, run: run, style: style) else { continue }
            var candidates: [(run: Run, cost: Int)] = []
            var direct = run
            let bought = (try? direct.buy(slot: slot)) != nil
            // An offer that completes a Recipe pair is worth what the craft makes.
            let completes = Set(run.recipesCompleted(byBuying: offer.itemID))
            if bought, style.craftsRecipes, !completes.isEmpty { craftRecipes(&direct, only: completes, rounds: 1, fixed: fixed) }
            if bought { candidates.append((direct, offer.price)) }
            // A buy that only lands in the Storage Ring does nothing in battle, so also try
            // making room in the Backpack.
            if !bought || direct.storage.count > run.storage.count {
                // Selling each Base Item; Evolved Items took a Recipe to make.
                for item in run.state.backpack.items where !(run.content.item(item.itemID)?.isEvolved ?? true) && !fixed.contains(item.itemID) {
                    var copy = run
                    try? copy.sell(item.id)
                    if (try? copy.buy(slot: slot)) != nil, copy.storage.count <= run.storage.count {
                        candidates.append((copy, offer.price))
                    }
                }
                // Buying a cell: worth it when the cell plus the Item beat other offers per Spirit Stone.
                let cellCost = run.cellPrice
                if offer.price + cellCost <= run.state.spiritStones, run.state.round >= style.cellsFromRound {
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
                var gain = (score(candidate.run) - base) / Double(max(1, candidate.cost))
                if candidate.cost > offer.price { gain *= style.cellGainFactor }
                if style.innateGainFactor != 1, gain > 0, innateBoosts(offer.itemID, run: run) { gain *= style.innateGainFactor }
                // A favorite that reaches the Backpack beats any other offer.
                if fixed.contains(offer.itemID), candidate.run.storage.count <= run.storage.count {
                    if gain > (bestFavorite?.gain ?? -.infinity) { bestFavorite = (candidate.run, gain) }
                    continue
                }
                guard gain > style.minGainPerStone else { continue }
                if style.topBuys > 1 { ranked.append((candidate.run, gain)) }
                if style.cheapestFirst {
                    if best == nil || candidate.cost < best!.cost || (candidate.cost == best!.cost && gain > best!.gain) {
                        best = (candidate.run, gain, candidate.cost)
                    }
                } else if gain > (best?.gain ?? 0) {
                    best = (candidate.run, gain, candidate.cost)
                }
                if style.testBattles, !style.cheapestFirst { shortlist.append((candidate.run, gain, candidate.cost)) }
            }
        }
        if let bestFavorite { run = bestFavorite.run; return true }
        guard let best else { return false }
        if style.topBuys > 1 {
            // Stable: equal gains keep the order they were tried in.
            let top = ranked.enumerated().sorted { ($0.element.gain, $1.offset) > ($1.element.gain, $0.offset) }
                .prefix(style.topBuys).map(\.element.run)
            var hash = SeededGenerator(seed: style.buySeed ^ UInt64(run.state.round) << 32 ^ UInt64(run.state.spiritStones) << 16
                                       ^ UInt64(run.state.rerollsThisRound) << 8 ^ UInt64(run.state.backpack.items.count))
            run = top[Int(hash.next() % UInt64(top.count))]
            return true
        }
        guard style.testBattles, !style.cheapestFirst, run.hasOpponent, shortlist.count > 1 else {
            run = best.run
            return true
        }
        func value(_ r: Run) -> Double {
            if let known = battles[r.state.backpack] { return known }
            let v = battleValue(r.trialFight(r.state.backpack))
            battles[r.state.backpack] = v
            return v
        }
        let now = value(run)
        // Stable: equal gains keep the order the offers were tried in.
        let top = shortlist.enumerated().sorted { ($0.element.gain, $1.offset) > ($1.element.gain, $0.offset) }
            .prefix(style.testBattleShortlist).map(\.element)
        var pick = top[0]
        var pickGain = (value(pick.run) - now) / Double(max(1, pick.cost))
        for c in top.dropFirst() {
            let g = (value(c.run) - now) / Double(max(1, c.cost))
            if g > pickGain { pick = c; pickGain = g }
        }
        run = pick.run
        return true
    }

    /// Seals (GDD 14z, M41): at the end of the shop, Seals an offer still in it that completes a
    /// Recipe and can be afforded next Round, and unseals each Sealed offer that no longer
    /// does. At most `maxSeals` are kept, the best first. Measured with the Simulator, Sealing
    /// anything else (good offers it cannot afford yet) made Expert lose more, since a Sealed
    /// slot is one fewer fresh offer.
    static func seal(_ run: inout Run, style: PlayStyle) {
        guard style.seals, !run.isPavilionOpen else { return }
        let base = score(run)
        var wanted: [(slot: Int, gain: Double)] = []
        for slot in run.offers.indices {
            if let gain = sealGain(run, slot: slot, base: base, style: style) { wanted.append((slot, gain)) }
        }
        let keep = Set(wanted.sorted { ($0.gain, $1.slot) > ($1.gain, $0.slot) }.prefix(style.maxSeals).map(\.slot))
        for slot in run.offers.indices {
            guard let offer = run.offers[slot], offer.isSealed != keep.contains(slot) else { continue }
            try? run.toggleSeal(slot: slot)
        }
    }

    /// What an offer would add per Spirit Stone if it were bought now with Spirit Stones to
    /// spare, when it is worth Sealing: it reaches the Backpack and completes a Recipe.
    static func sealGain(_ run: Run, slot: Int, base: Double, style: PlayStyle) -> Double? {
        guard let offer = run.offers[slot], allowed(offer.itemID, run: run, style: style),
              offer.price <= run.state.spiritStones + run.income else { return nil }
        var rich = run
        rich.state.spiritStones += offer.price
        guard (try? rich.buy(slot: slot)) != nil, rich.storage.count <= run.storage.count else { return nil }
        let completes = Set(run.recipesCompleted(byBuying: offer.itemID))
        guard style.craftsRecipes, !completes.isEmpty else { return nil }
        craftRecipes(&rich, only: completes, rounds: 1, fixed: Set(style.favorites))
        let gain = (score(rich) - base) / Double(max(1, offer.price))
        return gain > 0 ? gain : nil
    }

    /// Whether the Cultivator's Innate boosts `itemID`: an Element or Type boost for its Element
    /// or Type, or a chance on hit that its hits can roll. Opening Statuses and Innates for
    /// every Item favor nothing.
    public static func innateBoosts(_ itemID: String, run: Run) -> Bool {
        guard let item = run.content.item(itemID), let innate = run.cultivator?.innate else { return false }
        return innate.modifiers.contains { m in
            switch m.kind {
            case .elementPower: return m.element == item.element
            case .typePower, .typeSpeed, .typeDamage: return m.type == item.type
            case .hitStatus:
                guard m.element != nil || m.type != nil else { return false }
                let hits = item.effects.contains { $0.kind == .damage || $0.kind == .damageAll }
                return hits && (m.element == nil || m.element == item.element) && (m.type == nil || m.type == item.type)
            default: return false
            }
        }
    }

    /// Whether `style` would consider buying `itemID` at all.
    static func allowed(_ itemID: String, run: Run, style: PlayStyle) -> Bool {
        guard let item = run.content.item(itemID) else { return false }
        if let after = style.skipsTierOneAfterRound, run.state.round > after, item.tier == 1,
           !style.favorites.contains(itemID) { return false }
        guard style.pathOnly else { return true }
        if item.paths?.contains(run.state.pathID) ?? false { return true }
        // A Recipe partner of something it holds.
        let held = Set(run.state.backpack.items.map(\.itemID) + run.storage.map(\.itemID))
        return run.content.recipes.contains { recipe in
            guard let i = recipe.ingredients.firstIndex(of: itemID) else { return false }
            return held.contains(recipe.ingredients[1 - i])
        }
    }

    static func distinctRotations(_ footprint: [Cell]) -> [Int] {
        var seen: Set<[Cell]> = []
        return (0..<4).filter { seen.insert(Footprint.rotate(footprint, quarterTurns: $0)).inserted }
    }

    /// Moves each Item to its best spot, one at a time.
    /// Items whose id is in `fixed` stay where they are.
    static func arrange(_ run: inout Run, passes: Int = 2, fixed: Set<String> = []) {
        let backpack = run.state.backpack
        for _ in 0..<passes {
            var improved = false
            for item in run.state.backpack.readingOrder {
                // An earlier move may have Refined this Item away.
                guard run.state.backpack.item(item.id) != nil, !fixed.contains(item.itemID) else { continue }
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
                for other in run.state.backpack.items where other.id != item.id && !fixed.contains(other.itemID) {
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

/// What `AutoPlayer.play` tells whoever watches a Run, such as the Simulator counting what
/// happened (GDD 14x). Every call has an empty default.
public protocol AutoPlayObserver {
    /// Before each battle, with the Run as it will fight.
    mutating func willFight(_ run: Run)
    /// After each battle in `round`. `shopped` is false once the Backpack is frozen.
    mutating func didFight(_ report: BattleReport, round: Int, shopped: Bool)
    /// After a Fortuitous Encounter: the choice taken, and the Run as it was before.
    mutating func didChoose(_ choice: EncounterChoice, before: Run)
    /// After a visit to the Treasure Pavilion: the Run before and after it.
    mutating func didVisitPavilion(before: Run, after: Run)
}

public extension AutoPlayObserver {
    mutating func willFight(_ run: Run) {}
    mutating func didFight(_ report: BattleReport, round: Int, shopped: Bool) {}
    mutating func didChoose(_ choice: EncounterChoice, before: Run) {}
    mutating func didVisitPavilion(before: Run, after: Run) {}
}

/// Watches nothing.
public struct NoObserver: AutoPlayObserver {
    public init() {}
}
