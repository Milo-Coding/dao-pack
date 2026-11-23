/// One Item placed in the Backpack.
public struct PlacedItem: Codable, Hashable, Identifiable, Sendable {
    /// Unique within a Run.
    public let id: Int
    public let itemID: String
    public var tier: Int
    /// The Item's unrotated footprint, copied from content when placed.
    public let footprint: [Cell]
    /// Top-left corner of the rotated footprint's bounding box.
    public var origin: Cell
    /// Clockwise quarter turns, 0 to 3.
    public var rotation: Int

    public init(id: Int, itemID: String, tier: Int, footprint: [Cell], origin: Cell, rotation: Int = 0) {
        self.id = id
        self.itemID = itemID
        self.tier = tier
        self.footprint = Footprint.normalize(footprint)
        self.origin = origin
        self.rotation = rotation
    }

    public var cells: [Cell] { PlacedItem.cells(footprint: footprint, origin: origin, rotation: rotation) }

    /// The top-left-most cell, used for reading order.
    public var anchor: Cell { cells.min()! }

    public static func cells(footprint: [Cell], origin: Cell, rotation: Int) -> [Cell] {
        Footprint.rotate(footprint, quarterTurns: rotation).map { $0.offset(by: origin) }
    }
}

public enum BackpackError: Error, Equatable {
    case blocked
    case notFound
    /// Part of the Item would fall outside the grid.
    case offGrid
}

/// The grid of cells in which the player places Items (GDD section 3).
public struct Backpack: Codable, Hashable, Sendable {
    public let columns: Int
    public let rows: Int
    public private(set) var unlocked: Set<Cell>
    public private(set) var items: [PlacedItem]

    public init(columns: Int, rows: Int, unlocked: Set<Cell>, items: [PlacedItem] = []) {
        self.columns = columns
        self.rows = rows
        self.unlocked = unlocked
        self.items = items
    }

    // MARK: Queries

    public func item(_ id: Int) -> PlacedItem? { items.first { $0.id == id } }

    public func occupant(at cell: Cell) -> PlacedItem? {
        items.first { $0.cells.contains(cell) }
    }

    public func isUnlocked(_ cell: Cell) -> Bool { unlocked.contains(cell) }

    /// True if every cell is unlocked and not covered by an Item outside `ignoring`.
    public func canOccupy(_ cells: [Cell], ignoring: Set<Int> = []) -> Bool {
        let taken = Set(items.filter { !ignoring.contains($0.id) }.flatMap(\.cells))
        return cells.allSatisfy { unlocked.contains($0) && !taken.contains($0) }
    }

    public func isOnGrid(_ cell: Cell) -> Bool {
        cell.column >= 0 && cell.column < columns && cell.row >= 0 && cell.row < rows
    }

    // MARK: Legal Arrangement (GDD section 3, ADR 0005)

    /// Items that overlap another Item or cover a locked cell, in reading order.
    public var illegalItemIDs: [Int] {
        let cellsByItem = items.map(\.cells)
        var count: [Cell: Int] = [:]
        for cells in cellsByItem { for cell in cells { count[cell, default: 0] += 1 } }
        var illegal: Set<Int> = []
        for (item, cells) in zip(items, cellsByItem)
        where cells.contains(where: { !unlocked.contains($0) || count[$0, default: 0] > 1 }) {
            illegal.insert(item.id)
        }
        guard !illegal.isEmpty else { return [] }
        return readingOrder.filter { illegal.contains($0.id) }.map(\.id)
    }

    /// No Items overlap and every Item sits wholly on unlocked cells. A battle can only
    /// start from a Legal Arrangement.
    public var isLegal: Bool {
        var taken: Set<Cell> = []
        for item in items {
            for cell in item.cells {
                guard unlocked.contains(cell), taken.insert(cell).inserted else { return false }
            }
        }
        return true
    }

    /// Items in reading order of their top-left cell (GDD section 4).
    public var readingOrder: [PlacedItem] {
        // Each anchor is worked out once, not on every comparison.
        zip(items.map(\.anchor), items).sorted { $0.0 < $1.0 }.map(\.1)
    }

    /// Orthogonal adjacency: any cells share an edge. Diagonals do not count.
    public func areAdjacent(_ a: PlacedItem, _ b: PlacedItem) -> Bool {
        guard a.id != b.id else { return false }
        let bCells = Set(b.cells)
        return a.cells.contains { cell in cell.orthogonalNeighbors.contains { bCells.contains($0) } }
    }

    public func neighbors(of item: PlacedItem) -> [PlacedItem] {
        readingOrder.filter { areAdjacent(item, $0) }
    }

    public func shareRow(_ a: PlacedItem, _ b: PlacedItem) -> Bool {
        a.id != b.id && !Set(a.cells.map(\.row)).isDisjoint(with: b.cells.map(\.row))
    }

    public func shareColumn(_ a: PlacedItem, _ b: PlacedItem) -> Bool {
        a.id != b.id && !Set(a.cells.map(\.column)).isDisjoint(with: b.cells.map(\.column))
    }

    /// True if the Item covers a corner of the unlocked region: a cell missing an unlocked
    /// neighbor both horizontally and vertically.
    public func isInCorner(_ item: PlacedItem) -> Bool {
        item.cells.contains { c in
            let horizontalEdge = !unlocked.contains(Cell(c.column - 1, c.row)) || !unlocked.contains(Cell(c.column + 1, c.row))
            let verticalEdge = !unlocked.contains(Cell(c.column, c.row - 1)) || !unlocked.contains(Cell(c.column, c.row + 1))
            return horizontalEdge && verticalEdge
        }
    }

    /// First origin and rotation where the footprint fits, scanning in reading order.
    public func firstFit(footprint: [Cell]) -> (origin: Cell, rotation: Int)? {
        // Worked out once rather than for each of the many origins and rotations tried.
        let free = unlocked.subtracting(items.flatMap(\.cells))
        let shapes = (0..<4).map { Footprint.rotate(footprint, quarterTurns: $0) }
        for row in 0..<rows {
            for column in 0..<columns {
                for rotation in 0..<4 {
                    let origin = Cell(column, row)
                    if shapes[rotation].allSatisfy({ free.contains($0.offset(by: origin)) }) { return (origin, rotation) }
                }
            }
        }
        return nil
    }

    // MARK: Mutations

    public mutating func place(_ item: PlacedItem) throws {
        guard canOccupy(item.cells) else { throw BackpackError.blocked }
        items.append(item)
    }

    @discardableResult
    public mutating func remove(_ id: Int) throws -> PlacedItem {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw BackpackError.notFound }
        return items.remove(at: index)
    }

    /// Places an Item anywhere on the grid, even over another Item or on locked cells
    /// (free arrangement, ADR 0005). Only cells off the grid are refused.
    public mutating func placeFreely(_ item: PlacedItem) throws {
        guard item.cells.allSatisfy(isOnGrid) else { throw BackpackError.offGrid }
        items.append(item)
    }

    /// Moves an Item anywhere on the grid. The result may overlap other Items or cover
    /// locked cells; `isLegal` says whether a battle can start (GDD section 3, ADR 0005).
    public mutating func move(_ id: Int, to origin: Cell, rotation: Int? = nil) throws {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw BackpackError.notFound }
        var moved = items[index]
        moved.origin = origin
        if let rotation { moved.rotation = (rotation % 4 + 4) % 4 }
        guard moved.cells.allSatisfy(isOnGrid) else { throw BackpackError.offGrid }
        // The Item moved last is drawn on top when Items overlap. Rules use reading order,
        // never this order.
        items.remove(at: index)
        items.append(moved)
    }

    /// Rotates an Item 90 degrees clockwise, keeping its origin. If that would push it off
    /// the grid, it shifts back inside. The result may be illegal, like any free move.
    public mutating func rotate(_ id: Int) throws {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw BackpackError.notFound }
        var rotated = items[index]
        rotated.rotation = (rotated.rotation + 1) % 4
        let cells = rotated.cells
        let maxC = cells.map(\.column).max()!, maxR = cells.map(\.row).max()!
        rotated.origin = Cell(rotated.origin.column - max(0, maxC - (columns - 1)),
                              rotated.origin.row - max(0, maxR - (rows - 1)))
        guard rotated.cells.allSatisfy(isOnGrid) else { throw BackpackError.offGrid }
        items[index] = rotated
    }

    /// Changes an Item's Tier where it stands (Tier Refinement).
    public mutating func setTier(_ id: Int, _ tier: Int) throws {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw BackpackError.notFound }
        items[index].tier = tier
    }

    public mutating func unlock(_ cells: [Cell]) {
        for cell in cells where cell.column >= 0 && cell.column < columns && cell.row >= 0 && cell.row < rows {
            unlocked.insert(cell)
        }
    }
}
