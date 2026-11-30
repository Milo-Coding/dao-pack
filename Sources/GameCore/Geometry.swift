/// One Backpack cell. Column 0 is the left edge, row 0 the top edge.
/// Encoded in JSON as `[column, row]`.
public struct Cell: Hashable, Codable, Sendable, Comparable {
    public var column: Int
    public var row: Int

    public init(_ column: Int, _ row: Int) {
        self.column = column
        self.row = row
    }

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        column = try container.decode(Int.self)
        row = try container.decode(Int.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(column)
        try container.encode(row)
    }

    /// Reading order: top to bottom, then left to right.
    public static func < (a: Cell, b: Cell) -> Bool {
        (a.row, a.column) < (b.row, b.column)
    }

    public func offset(by other: Cell) -> Cell { Cell(column + other.column, row + other.row) }

    public var orthogonalNeighbors: [Cell] {
        [Cell(column - 1, row), Cell(column + 1, row), Cell(column, row - 1), Cell(column, row + 1)]
    }
}

public enum Footprint {
    /// Rotates footprint cells clockwise by `quarterTurns` (0 to 3) and normalizes them
    /// so the bounding box starts at (0, 0). Result is sorted in reading order.
    public static func rotate(_ cells: [Cell], quarterTurns: Int) -> [Cell] {
        var result = cells
        for _ in 0..<((quarterTurns % 4 + 4) % 4) {
            result = result.map { Cell(-$0.row, $0.column) }
        }
        return normalize(result)
    }

    public static func normalize(_ cells: [Cell]) -> [Cell] {
        guard let minC = cells.map(\.column).min(), let minR = cells.map(\.row).min() else { return [] }
        return cells.map { Cell($0.column - minC, $0.row - minR) }.sorted()
    }

    /// A valid footprint has 1 to 6 distinct, orthogonally connected cells (GDD 14w).
    public static func isValid(_ cells: [Cell]) -> Bool {
        let set = Set(cells)
        guard (1...6).contains(cells.count), set.count == cells.count else { return false }
        var seen: Set<Cell> = [cells[0]]
        var frontier = [cells[0]]
        while let cell = frontier.popLast() {
            for n in cell.orthogonalNeighbors where set.contains(n) && !seen.contains(n) {
                seen.insert(n)
                frontier.append(n)
            }
        }
        return seen.count == set.count
    }
}
