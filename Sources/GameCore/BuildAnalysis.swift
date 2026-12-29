/// Run-wide modifiers from the chosen Sect, the Boons taken and the Cultivator's Innate.
public struct RunModifiers: Hashable, Sendable {
    public var maxHealth: Double = 0
    public var linePercentBonus: Double = 0
    public var clusterPercentBonus: Double = 0
    public var scrollRangeBonus: Int = 0
    public var headStartBonus: Double = 0
    /// Formation Sect: percent added to each pattern's bonus.
    public var patternBonus: [PatternKind: Double] = [:]
    public var typePower: [ItemType: Double] = [:]
    public var typeSpeed: [ItemType: Double] = [:]
    /// Added to the Type's damage effects, as a multiple of Qi.
    public var typeDamage: [ItemType: Double] = [:]
    public var freeRerolls: Int = 0
    public var income: Int = 0
    public var startShield: Double = 0
    /// Percent more power for each Element's Items (Innates, GDD 14y).
    public var elementPower: [Element: Double] = [:]
    /// Chances to put a Status on an enemy hit for damage (Innates, GDD 14y).
    public var hitStatuses: [HitStatus] = []
    /// Stacks of each Status on the front enemy when a battle starts (Innates, GDD 14y).
    public var openingStatuses: [StatusKind: Int] = [:]
    /// The Cultivator's Innate, as the debrief names it.
    public var innateName: String?
    /// The parts of `startShield` that come from a Boon or the Innate, for the debrief to credit.
    public var startShields: [StartShield] = []

    /// Shield at battle start from one named Boon, Innate or Pattern.
    public struct StartShield: Hashable, Sendable {
        public var name: String
        public var amount: Int
        public var isInnate = false
    }

    /// A chance on hit: `chance` percent to put `stacks` of `status` on the enemy hit, for Items
    /// of `element` or `type` only when either is set.
    public struct HitStatus: Hashable, Sendable {
        public var chance: Int
        public var status: StatusKind
        public var stacks: Int
        public var element: Element?
        public var type: ItemType?

        public func applies(to item: ItemDefinition) -> Bool {
            (element == nil || item.element == element) && (type == nil || item.type == type)
        }
    }

    public init() {}

    /// The Sect's Type boost, then every Boon's modifiers, then the Cultivator's Innate.
    public init(path: PathDefinition?, boons: [BoonDefinition], innate: InnateDefinition? = nil, balance: BalanceConfig) {
        if let path {
            typePower[path.boostedType, default: 0] += path.typePowerPercent ?? balance.pathTypePowerPercent
            typeSpeed[path.boostedType, default: 0] += balance.pathTypeSpeedPercent
        }
        innateName = innate?.name
        for modifier in boons.flatMap(\.modifiers) + (innate?.modifiers ?? []) { apply(modifier) }
        func creditShield(_ name: String, _ modifiers: [BoonModifier], isInnate: Bool = false) {
            for m in modifiers where m.kind == .startShield {
                startShields.append(StartShield(name: name, amount: Int(m.amount.rounded()), isInnate: isInnate))
            }
        }
        if let innate { creditShield(innate.name, innate.modifiers, isInnate: true) }
        for boon in boons { creditShield(boon.name, boon.modifiers) }
    }

    public mutating func apply(_ modifier: BoonModifier) {
        switch modifier.kind {
        case .maxHealth: maxHealth += modifier.amount
        case .linePercent: linePercentBonus += modifier.amount
        case .clusterPercent: clusterPercentBonus += modifier.amount
        case .scrollRange: scrollRangeBonus += Int(modifier.amount)
        case .headStart: headStartBonus += modifier.amount
        case .patternBonus: if let p = modifier.pattern { patternBonus[p, default: 0] += modifier.amount }
        case .typePower: if let t = modifier.type { typePower[t, default: 0] += modifier.amount }
        case .typeSpeed: if let t = modifier.type { typeSpeed[t, default: 0] += modifier.amount }
        case .typeDamage: if let t = modifier.type { typeDamage[t, default: 0] += modifier.amount }
        case .freeRerolls: freeRerolls += Int(modifier.amount)
        case .income: income += Int(modifier.amount)
        case .startShield: startShield += modifier.amount
        case .elementPower: if let e = modifier.element { elementPower[e, default: 0] += modifier.amount }
        case .hitStatus:
            if let status = modifier.status, let stacks = modifier.stacks {
                hitStatuses.append(HitStatus(chance: Int(modifier.amount.rounded()), status: status, stacks: stacks,
                                             element: modifier.element, type: modifier.type))
            }
        case .openingStatus:
            if let status = modifier.status { openingStatuses[status, default: 0] += Int(modifier.amount.rounded()) }
        case .startCells: break  // unlocked when the Run begins (ContentLibrary.forCultivator)
        }
    }
}

/// One effect with all bonuses applied, ready for battle.
public struct ResolvedEffect: Hashable, Sendable {
    public var kind: EffectKind
    public var amount: Int
    public var tag: Tag?
    /// Fires at most this many times in one battle; nil for no limit.
    public var limit: Int?
    public var condition: EffectCondition? = nil
    /// Applies only on every Nth firing.
    public var every: Int? = nil
    /// Fires only when the battle starts, on an Item that otherwise fires on its cooldown.
    public var atBattleStart: Bool = false

    /// Fires at most once a battle: a limit of 1, or only at battle start.
    public var oncePerBattle: Bool { limit == 1 || atBattleStart }

    /// The share of a full battle's firings it keeps, for scoring: a limited effect counts
    /// about a quarter per allowed firing (tune), and the full value from 4 on.
    public var limitShare: Double {
        if atBattleStart { return 0.25 }
        guard let limit else { return 1 }
        return min(1, Double(limit) / 4)
    }

    /// The share of firings it applies on, for scoring: every Nth firing counts 1/N, and
    /// below half health about a third of the time (tune).
    public var expectedShare: Double {
        var share = 1.0
        if let every { share /= Double(every) }
        if condition == .belowHalf { share *= 0.35 }
        return share
    }
}

/// One Item's battle-ready numbers.
public struct ResolvedItem: Hashable, Sendable {
    public var placed: PlacedItem
    public var definition: ItemDefinition
    public var trigger: Trigger
    /// Battle ticks per firing at base speed; nil if it never fires on a cooldown.
    public var cooldownTicks: Int?
    public var speedPercent: Double
    public var powerPercent: Double
    public var effects: [ResolvedEffect]
    /// Number of other Items in this Item's row Line and column Line (Sword Sect).
    public var lineLength: Int
    /// Number of other Items in this Item's largest Cluster (Alchemy Sect).
    public var clusterSize: Int = 0
    /// Steps this Item's "adjacent" rules reach: 1, or more for Scrolls on the Mage Sect.
    public var range: Int = 1
    /// Percent of its cooldown already filled when the battle starts (Mage Sect).
    public var headStartPercent: Double = 0
    /// Enclosed by a Ring of Flags (Formation Sect).
    public var inRing: Bool = false
    /// An adjacent Item's Element counters this one, so its bonuses are reduced.
    public var countered: Bool

    /// Seconds between firings including speed bonuses.
    public var effectiveCooldownSeconds: Double? {
        cooldownTicks.map { Double($0) * BattleSimulator.tickSeconds * 100 / (100 + speedPercent) }
    }
}

/// Applies synergies, auras, Sect rules, Boons and Tiers to a Backpack (GDD sections 3 and 6).
/// Pure function of its inputs.
public struct BuildAnalysis: Sendable {
    public let items: [ResolvedItem]
    public let maxHealth: Int
    public let incomeBonus: Int
    public let startShield: Int
    /// What `startShield` is made of, for the debrief to credit.
    public let startShields: [RunModifiers.StartShield]
    /// Formation Sect: the Flag patterns this Backpack forms.
    public let patterns: PatternMatch
    /// For each Item, the Items its "adjacent" rules reach, in reading order: its neighbors,
    /// or every Item within range for a Scroll on the Mage Sect.
    public let reach: [Int: [Int]]
    /// For each Item with an aura, the Items its auras apply to, in reading order.
    public let auraTargets: [Int: [Int]]
    /// The Sect's grid rule (GDD section 6). Only this module works out what it does.
    public let gridRule: GridRule?
    /// The Type the grid rule singles out, where it singles one out: the Sect's boosted Type
    /// (Pills on Alchemy, Scrolls on Mage, Flags on Formation; ADR 0010). Nil on Sword, whose
    /// Lines go by any shared tag.
    public let ruleType: ItemType?
    /// Alchemy Sect: for each Pill that fires (by index into `items`), the other Pills
    /// connected to it through adjacent Pills, which fire with it.
    public let pillChains: [Int: [Int]]
    private let backpack: Backpack

    public func item(_ id: Int) -> ResolvedItem? { items.first { $0.placed.id == id } }

    public init(backpack: Backpack, content: ContentLibrary, pathID: String, modifiers: RunModifiers) {
        let balance = content.balance
        let placed = backpack.readingOrder
        let defs = Dictionary(uniqueKeysWithValues: placed.compactMap { p in content.item(p.itemID).map { (p.id, $0) } })
        let path = content.path(pathID)
        let gridRule = path?.gridRule
        let ruleType: ItemType? = gridRule == .lines ? nil : path?.boostedType
        let usesLines = gridRule == .lines
        let rowLines = usesLines ? Self.lineSizes(placed, defs: defs, horizontal: true) : [:]
        let columnLines = usesLines ? Self.lineSizes(placed, defs: defs, horizontal: false) : [:]
        let clusters = gridRule == .clusters ? Self.clusterSizes(placed, defs: defs) : [:]

        // Precompute geometry once; this runs thousands of times per simulated Run.
        let cells = Dictionary(uniqueKeysWithValues: placed.map { ($0.id, $0.cells) })
        let rows = cells.mapValues { Set($0.map(\.row)) }
        let columns = cells.mapValues { Set($0.map(\.column)) }
        var owner: [Cell: Int] = [:]
        // In reading order, not the dictionary's: in an illegal arrangement two Items share a
        // cell, and the dictionary's order changes from process to process (M46 step 4).
        for item in placed { for c in cells[item.id]! { owner[c] = item.id } }
        var adjacent: [Int: Set<Int>] = [:]
        for (id, list) in cells {
            for c in list {
                for n in c.orthogonalNeighbors {
                    if let other = owner[n], other != id { adjacent[id, default: []].insert(other) }
                }
            }
        }

        // Mage Sect: a Scroll's "adjacent" rules reach every Item within range, except a
        // Scroll that fires other Items (Echo Scroll), which keeps plain adjacency (GDD 14n).
        let ranged = gridRule == .range
        let range = balance.scrollRange + modifiers.scrollRangeBonus
        func usesRange(_ def: ItemDefinition?) -> Bool {
            guard let def, def.type == ruleType else { return false }
            return !Self.keepsPlainAdjacency(def)
        }
        var reachSets = adjacent
        if ranged {
            for item in placed where usesRange(defs[item.id]) {
                let mine = cells[item.id]!
                reachSets[item.id] = Set(placed.filter { other in
                    other.id != item.id && mine.contains { a in
                        cells[other.id]!.contains { b in abs(a.column - b.column) + abs(a.row - b.row) <= range }
                    }
                }.map(\.id))
            }
        }
        // Formation Sect: fixed bonuses for Flag patterns. Not earned, so never halved.
        let patternMatch = gridRule == .patterns
            ? PatternMatch.detect(backpack, isFlag: { defs[$0.id]?.type == ruleType },
                                  minDiagonal: content.pattern(.diagonal)?.minFlags ?? 3,
                                  minMirror: content.pattern(.mirror)?.minFlags ?? 2)
            : PatternMatch()
        func patternAmount(_ kind: PatternKind) -> Double {
            (content.pattern(kind)?.amount ?? 0) * (1 + (modifiers.patternBonus[kind] ?? 0) / 100)
        }

        // Mage Sect head start: measured from the top-left corner of the unlocked region.
        let corner = Cell(backpack.unlocked.map(\.column).min() ?? 0, backpack.unlocked.map(\.row).min() ?? 0)

        func matches(_ a: PlacedItem, _ b: PlacedItem, _ relation: Relation) -> Bool {
            guard a.id != b.id else { return false }
            switch relation {
            case .adjacent: return reachSets[a.id]?.contains(b.id) ?? false
            case .sameRow: return !rows[a.id]!.isDisjoint(with: rows[b.id]!)
            case .sameColumn: return !columns[a.id]!.isDisjoint(with: columns[b.id]!)
            case .corner: return false
            }
        }

        // Collect bonuses per Item. Bonuses from synergies, auras and Lines are "earned"
        // and halved when countered; Sect and Boon bonuses are not.
        var earned: [Int: [BonusStat: Double]] = [:]
        var baseBonuses: [Int: [BonusStat: Double]] = [:]
        var cultivatorMaxHealth = Double(balance.baseMaxHealth) + modifiers.maxHealth
        var income = modifiers.income
        var auraTargets: [Int: [Int]] = [:]

        for item in placed {
            guard let def = defs[item.id] else { continue }
            var base = [BonusStat: Double]()
            for bonus in def.bonuses ?? [] { base[bonus.stat, default: 0] += bonus.amount }
            if patternMatch.diagonal { base[.speed, default: 0] += patternAmount(.diagonal) }
            if patternMatch.ringItem == item.id { base[.power, default: 0] += patternAmount(.ring) }
            baseBonuses[item.id] = base
            for synergy in def.synergies ?? [] {
                let count: Int
                if synergy.relation == .corner {
                    count = backpack.isInCorner(item) ? 1 : 0
                } else if let tag = synergy.tag {
                    let n = placed.filter { other in
                        other.id != item.id && (defs[other.id]?.has(tag) ?? false) && matches(item, other, synergy.relation)
                    }.count
                    count = (synergy.perMatch ?? false) ? n : min(n, 1)
                } else {
                    count = 0
                }
                guard count > 0 else { continue }
                earned[item.id, default: [:]][synergy.bonus.stat, default: 0] += synergy.bonus.amount * Double(count)
            }
            for aura in def.auras ?? [] {
                for other in placed where other.id != item.id && (defs[other.id]?.has(aura.tag) ?? false)
                    && matches(item, other, aura.relation) {
                    earned[other.id, default: [:]][aura.bonus.stat, default: 0] += aura.bonus.amount
                    if !(auraTargets[item.id]?.contains(other.id) ?? false) { auraTargets[item.id, default: []].append(other.id) }
                }
            }
            if usesLines {
                let length = (rowLines[item.id] ?? 1) - 1 + (columnLines[item.id] ?? 1) - 1
                if length > 0 {
                    earned[item.id, default: [:]][.power, default: 0] +=
                        (balance.linePercent + modifiers.linePercentBonus) * Double(length)
                }
            }
            if let size = clusters[item.id], size > 1 {
                earned[item.id, default: [:]][.power, default: 0] +=
                    (balance.clusterPercent + modifiers.clusterPercentBonus) * Double(size - 1)
            }
        }

        // Every Item's bonuses first, so maximum health is known before heals are resolved.
        var allBonuses: [Int: [BonusStat: Double]] = [:]
        var counteredItems: Set<Int> = []
        for item in placed {
            guard let def = defs[item.id] else { continue }
            let countered = (adjacent[item.id] ?? []).contains { n in
                defs[n].map { $0.element.counters(def.element) } ?? false
            }
            if countered { counteredItems.insert(item.id) }
            var bonuses = earned[item.id] ?? [:]
            if countered {
                for key in bonuses.keys { bonuses[key]! *= balance.counteredBonusFactor }
            }
            bonuses.merge(baseBonuses[item.id] ?? [:], uniquingKeysWith: +)
            // Cultivator-wide stats come from the Item's own bonuses, never from effects.
            cultivatorMaxHealth += bonuses[.maxHealth] ?? 0
            income += Int((bonuses[.income] ?? 0).rounded())
            allBonuses[item.id] = bonuses
        }
        let finalMaxHealth = max(1, Int(cultivatorMaxHealth.rounded()))
        /// What one multiple of each stat is worth (GDD 14v).
        func statValue(_ stat: CultivatorStat?) -> Double {
            switch stat {
            case .qi?: return balance.qi
            case .defense?: return balance.defense
            case .maxHealth?: return Double(finalMaxHealth)
            case nil: return 1
            }
        }

        var resolved: [ResolvedItem] = []
        for item in placed {
            guard let def = defs[item.id] else { continue }
            let countered = counteredItems.contains(item.id)
            let bonuses = allBonuses[item.id] ?? [:]

            let power = (bonuses[.power] ?? 0) + (modifiers.typePower[def.type] ?? 0) + (modifiers.elementPower[def.element] ?? 0)
            let speed = min(balance.maxSpeedPercent, (bonuses[.speed] ?? 0) + (modifiers.typeSpeed[def.type] ?? 0))
            let typeDamage = modifiers.typeDamage[def.type] ?? 0

            let effects = def.effects.map { effect -> ResolvedEffect in
                var flat = 0.0
                switch effect.kind {
                case .damage, .damageAll: flat = (bonuses[.damage] ?? 0) + typeDamage
                case .shield: flat = bonuses[.shield] ?? 0
                case .heal: flat = bonuses[.heal] ?? 0
                case .burn: flat = bonuses[.burn] ?? 0
                case .triggerAdjacent, .poison, .stun, .chill, .weaken: flat = 0
                }
                // Stat-scaled kinds: the amount and the bonuses are multiples of the stat.
                let base = ((effect.amount ?? 0) + flat) * statValue(effect.kind.scalingStat)
                let amount = effect.kind == .triggerAdjacent ? 0 : max(0, Int((base * (1 + power / 100)).rounded()))
                return ResolvedEffect(kind: effect.kind, amount: amount, tag: effect.tag,
                                      limit: effect.limit,
                                      condition: effect.condition, every: effect.every,
                                      atBattleStart: effect.trigger == .battleStart && def.trigger == .cooldown)
            }

            let ticks = def.trigger == .cooldown
                ? max(1, Int(((def.cooldown ?? 1) / BattleSimulator.tickSeconds).rounded()))
                : nil
            var headStart = 0.0
            if ranged, ticks != nil {
                let steps = cells[item.id]!.map { abs($0.column - corner.column) + abs($0.row - corner.row) }.min() ?? 0
                headStart = max(0, min(100, balance.headStartPercent + modifiers.headStartBonus
                                       - balance.headStartFalloffPercent * Double(steps)))
            }
            resolved.append(ResolvedItem(
                placed: item, definition: def, trigger: def.trigger, cooldownTicks: ticks,
                speedPercent: speed, powerPercent: power, effects: effects,
                lineLength: (rowLines[item.id] ?? 1) - 1 + (columnLines[item.id] ?? 1) - 1,
                clusterSize: max(0, (clusters[item.id] ?? 1) - 1),
                range: ranged && usesRange(def) ? range : 1,
                headStartPercent: headStart, inRing: patternMatch.ringItem == item.id, countered: countered))
        }

        self.items = resolved
        self.maxHealth = finalMaxHealth
        self.incomeBonus = income
        self.startShield = Int((modifiers.startShield + (patternMatch.mirror ? patternAmount(.mirror) : 0)).rounded())
        self.startShields = modifiers.startShields + (patternMatch.mirror
            ? [.init(name: content.pattern(.mirror)?.name ?? "Mirror", amount: Int(patternAmount(.mirror).rounded()))] : [])
        self.patterns = patternMatch
        let order = Dictionary(uniqueKeysWithValues: placed.enumerated().map { ($1.id, $0) })
        self.reach = reachSets.mapValues { $0.sorted { order[$0]! < order[$1]! } }
        self.auraTargets = auraTargets
        self.gridRule = gridRule
        self.ruleType = ruleType
        self.pillChains = gridRule == .clusters && ruleType != nil
            ? Self.pillGroups(resolved, backpack: backpack, type: ruleType!) : [:]
        self.backpack = backpack
    }

    /// A Mage Scroll that fires other Items keeps plain adjacency instead of Range, so Echo
    /// Scroll does not fire half the Backpack (GDD 14n).
    static func keepsPlainAdjacency(_ def: ItemDefinition) -> Bool {
        def.effects.contains { $0.kind == .triggerAdjacent }
    }

    /// The Items the Sect's grid rule ties to this one, for the selection highlight:
    /// its Line or Cluster partners both ways, and on Formation, the Flags Ringing it or the
    /// Ringed Item its Flag helps. `byAdjacency` is true when the rule grows by touching
    /// Items, so an empty cell next to this one is where a partner could go.
    public func gridPartners(of id: Int) -> (outgoing: Set<Int>, incoming: Set<Int>, byAdjacency: Bool) {
        guard let me = item(id) else { return ([], [], false) }
        let placed = items.map(\.placed)
        let defs = Dictionary(uniqueKeysWithValues: items.map { ($0.placed.id, $0.definition) })
        switch gridRule {
        case .lines:
            let partners = Self.linePartners(of: me.placed, items: placed, defs: defs)
            return (partners, partners, true)
        case .clusters:
            let partners = Self.clusterPartners(of: me.placed, items: placed, defs: defs)
            return (partners, partners, true)
        case .patterns:
            let ring = patterns.ringItem
            if ring == id, let ringed = backpack.item(id) {
                let flags = backpack.neighbors(of: ringed).filter { defs[$0.id]?.type == ruleType }.map(\.id)
                return ([], Set(flags), false)
            }
            if me.definition.type == ruleType, let ring, let ringed = backpack.item(ring), backpack.areAdjacent(me.placed, ringed) {
                return ([ring], [], false)
            }
            return ([], [], false)
        case .range, nil:
            return ([], [], false)
        }
    }

    /// Alchemy Sect: for each Item of `type` that fires (not passive), the indices of the
    /// others connected to it through adjacent ones, in reading order.
    static func pillGroups(_ items: [ResolvedItem], backpack: Backpack, type: ItemType) -> [Int: [Int]] {
        let pills = items.indices.filter { items[$0].definition.type == type && items[$0].trigger != .passive }
        // The Pills on each cell, so a neighbor is a lookup instead of a check of every pair.
        // A cell can hold more than one Item in an illegal arrangement (ADR 0005).
        let cells = Dictionary(uniqueKeysWithValues: pills.map { ($0, items[$0].placed.cells) })
        var onCell: [Cell: [Int]] = [:]
        for i in pills { for cell in cells[i]! { onCell[cell, default: []].append(i) } }
        var groups: [Int: [Int]] = [:]
        var seen: Set<Int> = []
        for start in pills where !seen.contains(start) {
            var group: [Int] = []
            var queue = [start]
            seen.insert(start)
            while let i = queue.popLast() {
                group.append(i)
                var next: Set<Int> = []
                for cell in cells[i]! {
                    for n in cell.orthogonalNeighbors { for j in onCell[n] ?? [] where j != i && items[j].placed.id != items[i].placed.id { next.insert(j) } }
                }
                // In index order, as the pairwise check visited them.
                for j in next.sorted() where !seen.contains(j) {
                    seen.insert(j)
                    queue.append(j)
                }
            }
            for i in group where group.count > 1 { groups[i] = group.filter { $0 != i }.sorted() }
        }
        return groups
    }

    /// Sword Sect: the other Items in this Item's row Line and column Line.
    static func linePartners(of me: PlacedItem, items: [PlacedItem], defs: [Int: ItemDefinition]) -> Set<Int> {
        var result: Set<Int> = []
        for horizontal in [true, false] {
            let roots = BuildAnalysis.lineRoots(items, defs: defs, horizontal: horizontal)
            guard let mine = roots[me.id] else { continue }
            for (other, root) in roots where other != me.id && root == mine { result.insert(other) }
        }
        return result
    }

    /// Alchemy Sect: the other Items in this Item's largest Cluster.
    static func clusterPartners(of me: PlacedItem, items: [PlacedItem], defs: [Int: ItemDefinition]) -> Set<Int> {
        guard let myDef = defs[me.id] else { return [] }
        let owner = Dictionary(items.flatMap { item in item.cells.map { ($0, item.id) } }, uniquingKeysWith: { a, _ in a })
        let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        var best: Set<Int> = []
        for tag in myDef.tags {
            var group: Set<Int> = [me.id]
            var queue = [me]
            while let item = queue.popLast() {
                for cell in item.cells {
                    for n in cell.orthogonalNeighbors {
                        guard let other = owner[n], !group.contains(other), defs[other]?.has(tag) ?? false,
                              let next = byID[other] else { continue }
                        group.insert(other)
                        queue.append(next)
                    }
                }
            }
            if group.count > best.count { best = group }
        }
        best.remove(me.id)
        return best
    }

    /// Alchemy Sect Clusters: for each tag, the orthogonally connected groups of Items that
    /// all have that tag. Returns the size of each Item's largest Cluster (1 if alone).
    static func clusterSizes(_ items: [PlacedItem], defs: [Int: ItemDefinition]) -> [Int: Int] {
        // Each Item's cells once: they are recomputed from the footprint on every read.
        let cellsOf = Dictionary(items.map { ($0.id, $0.cells) }, uniquingKeysWith: { a, _ in a })
        let owner = Dictionary(items.flatMap { item in cellsOf[item.id]!.map { ($0, item.id) } }, uniquingKeysWith: { a, _ in a })
        var best = Dictionary(uniqueKeysWithValues: items.map { ($0.id, 1) })
        let tags = Set(items.compactMap { defs[$0.id] }.flatMap(\.tags))
        for tag in tags {
            var seen: Set<Int> = []
            for start in items where defs[start.id]?.has(tag) ?? false && !seen.contains(start.id) {
                var group: [Int] = []
                var queue = [start.id]
                seen.insert(start.id)
                while let id = queue.popLast() {
                    group.append(id)
                    for cell in cellsOf[id]! {
                        for n in cell.orthogonalNeighbors {
                            guard let other = owner[n], !seen.contains(other), defs[other]?.has(tag) ?? false else { continue }
                            seen.insert(other)
                            queue.append(other)
                        }
                    }
                }
                for id in group { best[id] = max(best[id]!, group.count) }
            }
        }
        return best
    }

    /// Sword Sect Lines: chains of Items that touch side by side along a row (or column)
    /// and share a tag with the neighbor they touch. Returns the chain size for each Item.
    static func lineSizes(_ items: [PlacedItem], defs: [Int: ItemDefinition], horizontal: Bool) -> [Int: Int] {
        let roots = lineRoots(items, defs: defs, horizontal: horizontal)
        var sizes: [Int: Int] = [:]
        for root in roots.values { sizes[root, default: 0] += 1 }
        return roots.mapValues { sizes[$0]! }
    }

    /// Sword Sect Lines: for each Item, an id shared by every Item in the same Line.
    static func lineRoots(_ items: [PlacedItem], defs: [Int: ItemDefinition], horizontal: Bool) -> [Int: Int] {
        var parent = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0.id) })
        func find(_ x: Int) -> Int {
            var x = x
            while parent[x]! != x { x = parent[x]! }
            return x
        }
        let owner = Dictionary(items.flatMap { item in item.cells.map { ($0, item.id) } }, uniquingKeysWith: { a, _ in a })
        for item in items {
            guard let def = defs[item.id] else { continue }
            for cell in item.cells {
                let next = horizontal ? Cell(cell.column + 1, cell.row) : Cell(cell.column, cell.row + 1)
                guard let otherID = owner[next], otherID != item.id, let otherDef = defs[otherID] else { continue }
                if def.tags.contains(where: otherDef.has) {
                    parent[find(item.id)] = find(otherID)
                }
            }
        }
        return Dictionary(uniqueKeysWithValues: items.map { ($0.id, find($0.id)) })
    }
}
