/// The text and worked example shown in a Sect's details sheet on Sect Select (GDD 14j).
public struct PathDetails: Codable, Hashable, Sendable {
    /// How the grid rule works, a few sentences.
    public var rule: String
    /// What the boosted Type gets on this Sect.
    public var boostedType: String
    /// 2 or 3 short tips.
    public var tips: [String]
    public var example: PathExample

    public init(rule: String, boostedType: String, tips: [String], example: PathExample) {
        self.rule = rule; self.boostedType = boostedType; self.tips = tips; self.example = example
    }
}

/// A small Backpack that shows a Sect's grid rule at work, drawn on the starting cells.
public struct PathExample: Codable, Hashable, Sendable {
    public var caption: String
    public var items: [ExampleItem]

    public init(caption: String, items: [ExampleItem]) { self.caption = caption; self.items = items }
}

public struct ExampleItem: Codable, Hashable, Sendable {
    public var itemID: String
    /// Top-left corner of the rotated footprint's bounding box.
    public var origin: Cell
    public var rotation: Int?

    public init(itemID: String, origin: Cell, rotation: Int? = nil) {
        self.itemID = itemID; self.origin = origin; self.rotation = rotation
    }
}

/// A Sect's example Backpack with its rule worked out, ready to draw.
public struct PathShowcase: Sendable {
    public let backpack: Backpack
    public let analysis: BuildAnalysis
    /// Items the Sect's rule acts on: a Line, a Cluster, a Scroll's distant reach or the Flags
    /// of a Pattern.
    public let highlighted: Set<Int>
    /// Mage Sect: how much of each Item's cooldown is charged when a battle starts (0 to 1).
    public let headStart: [Int: Double]
    /// Empty when the example shows its rule; otherwise what is missing.
    public let problems: [String]
}

/// Everything the Stats tab shows. The same for every Sect today (GDD 14j); a per-Sect
/// override would change only this.
public struct PathStartingStats: Hashable, Sendable {
    public var maxHealth: Int
    public var spiritStones: Int
    public var storageRingSlots: Int
    public var freeRerollsPerRound: Int
    public var columns: Int
    public var rows: Int
    public var startingCells: Set<Cell>
    /// Cells each Breakthrough adds, in order.
    public var breakthroughCells: [Set<Cell>]
    /// Locked cells that can be bought in the shop during the Run (GDD section 9), corners included.
    public var buyableCells: Set<Cell>
    /// Buyable cells that go on sale only after each Breakthrough, in Breakthrough order (the corners).
    public var buyableAfterBreakthrough: [Set<Cell>]
}

extension ContentLibrary {
    public func startingStats(pathID: String) -> PathStartingStats {
        let b = balance
        let modifiers = RunModifiers(path: path(pathID), boons: [], balance: b)
        return PathStartingStats(
            maxHealth: b.baseMaxHealth + Int(modifiers.maxHealth),
            spiritStones: b.startingSpiritStones,
            storageRingSlots: b.storageRingSlots ?? 0,
            freeRerollsPerRound: b.freeRerollsPerRound + modifiers.freeRerolls,
            columns: b.backpackColumns, rows: b.backpackRows,
            startingCells: Set(b.startingCells),
            breakthroughCells: b.breakthroughUnlocks.map(Set.init),
            // A Cultivator's free start cells (`startCells`) are no longer for sale.
            buyableCells: Set(b.buyableCells ?? []).subtracting(b.startingCells),
            buyableAfterBreakthrough: (b.buyableAfterBreakthrough ?? []).map(Set.init))
    }

    /// The Sect's example Backpack and what its rule does there. Nil if the Sect has no details.
    public func showcase(pathID: String) -> PathShowcase? {
        guard let path = path(pathID), let example = path.details?.example else { return nil }
        let b = balance
        var problems: [String] = []
        var placed: [PlacedItem] = []
        for (index, entry) in example.items.enumerated() {
            guard let def = item(entry.itemID) else {
                problems.append("\(path.id) example: unknown Item \(entry.itemID)")
                continue
            }
            placed.append(PlacedItem(id: index + 1, itemID: def.id, footprint: def.footprint,
                                     origin: entry.origin, rotation: entry.rotation ?? 0))
        }
        let backpack = Backpack(columns: b.backpackColumns, rows: b.backpackRows,
                                unlocked: Set(b.startingCells), items: placed)
        if !backpack.isLegal { problems.append("\(path.id) example: not a Legal Arrangement on the starting cells") }
        let analysis = BuildAnalysis(backpack: backpack, content: self, pathID: path.id,
                                     modifiers: RunModifiers(path: path, boons: [], balance: b))
        var highlighted: Set<Int> = []
        var headStart: [Int: Double] = [:]
        switch path.gridRule {
        case .lines:
            highlighted = Set(analysis.items.filter { $0.lineLength > 0 }.map(\.placed.id))
            if highlighted.isEmpty { problems.append("\(path.id) example: forms no Line") }
        case .clusters:
            highlighted = Set(analysis.items.filter { $0.clusterSize > 0 }.map(\.placed.id))
            if highlighted.isEmpty { problems.append("\(path.id) example: forms no Cluster") }
            if analysis.pillChains.isEmpty { problems.append("\(path.id) example: no Pill echoes another") }
        case .range:
            for item in analysis.items where item.range > 1 {
                let distant = (analysis.reach[item.placed.id] ?? []).filter { other in
                    guard let o = backpack.item(other) else { return false }
                    return !backpack.areAdjacent(item.placed, o)
                }
                if !distant.isEmpty { highlighted.insert(item.placed.id); highlighted.formUnion(distant) }
            }
            if highlighted.isEmpty { problems.append("\(path.id) example: no Scroll reaches a distant Item") }
            for item in analysis.items where item.headStartPercent > 0 { headStart[item.placed.id] = item.headStartPercent / 100 }
            if headStart.isEmpty { problems.append("\(path.id) example: no Item has a Head Start") }
        case .patterns:
            if analysis.patterns.active.isEmpty { problems.append("\(path.id) example: forms no Pattern") }
            highlighted = Set(analysis.items.filter { $0.definition.type == analysis.ruleType }.map(\.placed.id))
            if let ring = analysis.patterns.ringItem { highlighted.insert(ring) }
        }
        return PathShowcase(backpack: backpack, analysis: analysis, highlighted: highlighted,
                            headStart: headStart, problems: problems)
    }

    /// Problems with the Sect details: missing text, or an example that does not show its rule.
    func validatePathDetails() -> [String] {
        var problems: [String] = []
        for path in paths where path.playable {
            guard let details = path.details else { problems.append("\(path.id): needs details"); continue }
            if details.rule.isEmpty || details.boostedType.isEmpty { problems.append("\(path.id): empty details text") }
            if !(2...3).contains(details.tips.count) { problems.append("\(path.id): needs 2 or 3 tips") }
            if details.example.items.isEmpty { problems.append("\(path.id): example needs Items") }
            for entry in details.example.items {
                guard let def = item(entry.itemID) else { continue }
                if def.isEvolved { problems.append("\(path.id) example: \(def.id) is evolved") }
                if let only = def.paths, !only.contains(path.id) {
                    problems.append("\(path.id) example: \(def.id) is not sold on this Sect")
                }
            }
            problems += showcase(pathID: path.id)?.problems ?? []
        }
        return problems
    }
}
