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

    /// Items in reading order of their top-left cell (GDD section 4).
    public var readingOrder: [PlacedItem] { items.sorted { $0.anchor < $1.anchor } }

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
        for row in 0..<rows {
            for column in 0..<columns {
                for rotation in 0..<4 {
                    let cells = PlacedItem.cells(footprint: footprint, origin: Cell(column, row), rotation: rotation)
                    if canOccupy(cells) { return (Cell(column, row), rotation) }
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

    /// Moves an Item. If the destination overlaps exactly one other Item, the two swap when
    /// both fit; otherwise the move is rejected (GDD section 3).
    public mutating func move(_ id: Int, to origin: Cell, rotation: Int? = nil) throws {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw BackpackError.notFound }
        var moved = items[index]
        let oldOrigin = moved.origin
        moved.origin = origin
        if let rotation { moved.rotation = (rotation % 4 + 4) % 4 }
        let newCells = moved.cells
        guard newCells.allSatisfy({ unlocked.contains($0) }) else { throw BackpackError.blocked }

        let others = items.filter { $0.id != id && !Set($0.cells).isDisjoint(with: newCells) }
        if others.isEmpty {
            items[index] = moved
            return
        }
        guard others.count == 1, var swapped = item(others[0].id) else { throw BackpackError.blocked }
        swapped.origin = oldOrigin
        let swappedCells = swapped.cells
        let rest = Set(items.filter { $0.id != id && $0.id != swapped.id }.flatMap(\.cells))
        guard swappedCells.allSatisfy({ unlocked.contains($0) && !rest.contains($0) }),
              Set(swappedCells).isDisjoint(with: newCells),
              rest.isDisjoint(with: newCells) else { throw BackpackError.blocked }
        items[index] = moved
        items[items.firstIndex { $0.id == swapped.id }!] = swapped
    }

    /// Rotates an Item 90 degrees clockwise in place, keeping its origin.
    public mutating func rotate(_ id: Int) throws {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw BackpackError.notFound }
        var rotated = items[index]
        rotated.rotation = (rotated.rotation + 1) % 4
        guard canOccupy(rotated.cells, ignoring: [id]) else { throw BackpackError.blocked }
        items[index] = rotated
    }

    public mutating func unlock(_ cells: [Cell]) {
        for cell in cells where cell.column >= 0 && cell.column < columns && cell.row >= 0 && cell.row < rows {
            unlocked.insert(cell)
        }
    }
}
