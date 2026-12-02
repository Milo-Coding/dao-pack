/// What a selected Item's rules touch, for the selection highlight (GDD section 11 and 14i).
/// Pure geometry and tags over the Backpack, like `BuildAnalysis`; the app only draws it.
public struct SelectionReach: Hashable, Sendable {
    /// Items this Item's rules boost or fire: its auras' targets, the Items its "fire adjacent"
    /// effects reach, its Line and Cluster partners, and the Item its Flag helps Ring.
    public var outgoing: [Int] = []
    /// Items boosting this one right now: its synergies' partners, auras that reach it, Items
    /// that fire it, its Line and Cluster partners, and the Flags Ringing it.
    public var incoming: [Int] = []
    /// Adjacent Items whose Element counters this one.
    public var countering: [Int] = []
    /// Empty unlocked cells within reach of this Item's rules: where a partner could go.
    public var emptyCells: Set<Cell> = []

    public init() {}

    public init(selected id: Int, backpack: Backpack, analysis: BuildAnalysis, content: ContentLibrary, pathID: String) {
        guard let me = backpack.item(id), let myDef = content.item(me.itemID) else { return }
        let items = backpack.readingOrder
        let defs = Dictionary(uniqueKeysWithValues: items.compactMap { p in content.item(p.itemID).map { (p.id, $0) } })
        let myCells = me.cells
        let myRows = Set(myCells.map(\.row)), myColumns = Set(myCells.map(\.column))
        let range = analysis.item(id)?.range ?? 1

        func reaches(_ a: PlacedItem, _ b: PlacedItem) -> Bool { analysis.reach[a.id]?.contains(b.id) ?? false }
        func matches(_ a: PlacedItem, _ b: PlacedItem, _ relation: Relation) -> Bool {
            guard a.id != b.id else { return false }
            switch relation {
            case .adjacent: return reaches(a, b)
            case .sameRow: return backpack.shareRow(a, b)
            case .sameColumn: return backpack.shareColumn(a, b)
            case .corner: return false
            }
        }

        var outgoing: Set<Int> = [], incoming: Set<Int> = []
        var relations: Set<Relation> = []

        // This Item's own rules.
        for aura in myDef.auras ?? [] {
            relations.insert(aura.relation)
            for other in items where (defs[other.id]?.has(aura.tag) ?? false) && matches(me, other, aura.relation) {
                outgoing.insert(other.id)
            }
        }
        for synergy in myDef.synergies ?? [] where synergy.relation != .corner {
            relations.insert(synergy.relation)
            guard let tag = synergy.tag else { continue }
            for other in items where (defs[other.id]?.has(tag) ?? false) && matches(me, other, synergy.relation) {
                incoming.insert(other.id)
            }
        }
        for effect in myDef.effects where effect.kind == .triggerAdjacent {
            relations.insert(.adjacent)
            guard let tag = effect.tag else { continue }
            for other in items where (defs[other.id]?.has(tag) ?? false) && reaches(me, other) {
                outgoing.insert(other.id)
            }
        }

        // Other Items' rules that reach this one.
        for other in items where other.id != id {
            guard let def = defs[other.id] else { continue }
            if (def.auras ?? []).contains(where: { myDef.has($0.tag) && matches(other, me, $0.relation) }) {
                incoming.insert(other.id)
            }
            if def.effects.contains(where: { $0.kind == .triggerAdjacent && ($0.tag.map(myDef.has) ?? false) })
                && reaches(other, me) {
                incoming.insert(other.id)
            }
        }

        // The Sect's grid rule.
        let grid = analysis.gridPartners(of: id)
        outgoing.formUnion(grid.outgoing)
        incoming.formUnion(grid.incoming)
        if grid.byAdjacency { relations.insert(.adjacent) }

        let order = Dictionary(uniqueKeysWithValues: items.enumerated().map { ($1.id, $0) })
        func sorted(_ ids: Set<Int>) -> [Int] { ids.subtracting([id]).sorted { order[$0]! < order[$1]! } }
        self.outgoing = sorted(outgoing)
        self.incoming = sorted(incoming)
        self.countering = backpack.neighbors(of: me).filter { defs[$0.id]?.element.counters(myDef.element) ?? false }.map(\.id)

        // Empty cells a partner could fill.
        let occupied = Set(items.flatMap(\.cells))
        var cells: Set<Cell> = []
        for cell in backpack.unlocked where !occupied.contains(cell) {
            let steps = myCells.map { abs($0.column - cell.column) + abs($0.row - cell.row) }.min() ?? .max
            if relations.contains(.adjacent), steps <= range { cells.insert(cell) }
            if relations.contains(.sameRow), myRows.contains(cell.row) { cells.insert(cell) }
            if relations.contains(.sameColumn), myColumns.contains(cell.column) { cells.insert(cell) }
        }
        self.emptyCells = cells
    }
}

extension Run {
    /// What the Item's rules touch, for the selection highlight. Works on any arrangement,
    /// legal or not.
    public func reach(of instanceID: Int) -> SelectionReach {
        SelectionReach(selected: instanceID, backpack: state.backpack, analysis: analysis, content: content, pathID: state.pathID)
    }
}
