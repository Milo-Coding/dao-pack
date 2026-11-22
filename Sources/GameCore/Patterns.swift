/// Formation Path Flag patterns (GDD sections 6 and 14f). Pure geometry over the Backpack:
/// which patterns the Flags currently form. Numbers live in `patterns.json`.
public enum PatternKind: String, Codable, Sendable, CaseIterable {
    /// Flags corner to corner in a diagonal line. Every Item fires faster.
    case diagonal
    /// Flags on every side of one Item. That Item gains power.
    case ring
    /// Flags placed left-right symmetric across the unlocked region. Start each battle with shield.
    case mirror
}

/// What the Flags in a Backpack form. Each pattern counts at most once.
public struct PatternMatch: Hashable, Sendable {
    public var diagonal = false
    /// The enclosed Item (first in reading order), if any.
    public var ringItem: Int?
    public var mirror = false

    public var active: [PatternKind] {
        [diagonal ? .diagonal : nil, ringItem != nil ? .ring : nil, mirror ? .mirror : nil].compactMap { $0 }
    }

    /// `minDiagonal` is how many Flags a diagonal needs; `minMirror` how many a mirror needs.
    public static func detect(_ backpack: Backpack, isFlag: (PlacedItem) -> Bool,
                              minDiagonal: Int = 3, minMirror: Int = 2) -> PatternMatch {
        let flags = backpack.readingOrder.filter(isFlag)
        var owner: [Cell: Int] = [:]
        for flag in flags { for cell in flag.cells { owner[cell] = flag.id } }
        var match = PatternMatch()

        // Diagonal: consecutive Flag cells along a diagonal, counting distinct Flags.
        outer: for start in owner.keys.sorted() {
            for step in [Cell(1, 1), Cell(1, -1)] {
                var ids: Set<Int> = []
                var cell = start
                while let id = owner[cell] {
                    ids.insert(id)
                    cell = cell.offset(by: step)
                }
                if ids.count >= minDiagonal { match.diagonal = true; break outer }
            }
        }

        // Ring: a non-Flag Item whose every orthogonal neighbor cell holds a Flag.
        // Backpack edges and locked cells do not count as walls.
        for item in backpack.readingOrder where !isFlag(item) {
            let mine = Set(item.cells)
            let around = Set(item.cells.flatMap(\.orthogonalNeighbors)).subtracting(mine)
            if !around.isEmpty, around.allSatisfy({ owner[$0] != nil }) {
                match.ringItem = item.id
                break
            }
        }

        // Mirror: every Flag cell has a Flag cell at its mirror image across the center of
        // the unlocked region.
        if flags.count >= minMirror, let minC = backpack.unlocked.map(\.column).min(),
           let maxC = backpack.unlocked.map(\.column).max() {
            match.mirror = owner.keys.allSatisfy { owner[Cell(minC + maxC - $0.column, $0.row)] != nil }
        }
        return match
    }
}
