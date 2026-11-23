import Foundation

/// The pixel art for Items, enemies and Cultivators (GDD section 12), loaded from
/// `Content/sprites.json`. Plain data: GameCore only loads and validates it, the app draws it.
///
/// Each sprite is rows of characters. "." is transparent; every other character is a key into
/// `palette`, whose values are "rrggbb" hex colors, as in `cosmetics.json`. Characters are
/// `size` x `size`. An Item's sprite fits its unrotated footprint at `size` pixels per cell,
/// with every pixel outside the footprint's cells transparent (docs/SPRITES.md section 2).
public struct SpriteSheet: Codable, Hashable, Sendable {
    public var size: Int
    public var palette: [String: String]
    public var sprites: [String: [String]]

    public init(size: Int, palette: [String: String], sprites: [String: [String]]) {
        self.size = size
        self.palette = palette
        self.sprites = sprites
    }

    public static let transparent: Character = "."

    /// The sprite id for a Path's Cultivator.
    public static func cultivatorID(path: String) -> String { "cultivator_\(path)" }

    public func sprite(_ id: String) -> [String]? { sprites[id] }

    public static func load(from directory: URL) throws -> SpriteSheet {
        let url = directory.appendingPathComponent("sprites.json")
        guard let data = try? Data(contentsOf: url) else { throw ContentError.missingFile("sprites.json") }
        return try JSONDecoder().decode(SpriteSheet.self, from: data)
    }

    /// Every problem found: missing sprites for Items, enemies or Path Cultivators, wrong
    /// sizes, unknown colors. Empty means the sheet is valid.
    public func validate(against content: ContentLibrary) -> [String] {
        var problems: [String] = []
        for (key, hex) in palette {
            if key.count != 1 || key == String(Self.transparent) { problems.append("Palette key \(key) must be one character other than .") }
            if hex.count != 6 || UInt32(hex, radix: 16) == nil {
                problems.append("Palette \(key): \(hex) is not rrggbb")
            }
        }
        let needed = content.items.map(\.id) + content.enemies.map(\.id) + content.paths.map { Self.cultivatorID(path: $0.id) }
        for id in needed where sprites[id] == nil { problems.append("No sprite for \(id)") }
        let items = Dictionary(content.items.map { ($0.id, $0.footprint) }, uniquingKeysWith: { a, _ in a })
        for (id, rows) in sprites.sorted(by: { $0.key < $1.key }) {
            if let footprint = items[id] {
                problems += footprintProblems(id: id, rows: rows, footprint: footprint)
            } else if rows.count != size || rows.contains(where: { $0.count != size }) {
                problems.append("\(id): must be \(size)x\(size)")
            }
            let unknown = Set(rows.joined()).filter { $0 != Self.transparent && palette[String($0)] == nil }
            if !unknown.isEmpty { problems.append("\(id): unknown colors \(String(unknown.sorted()))") }
        }
        return problems
    }

    /// The sprite size in pixels for a footprint: `size` pixels per cell of its bounding box.
    public func pixelSize(of footprint: [Cell]) -> (width: Int, height: Int) {
        let cells = Footprint.normalize(footprint)
        let columns = (cells.map(\.column).max() ?? 0) + 1, rows = (cells.map(\.row).max() ?? 0) + 1
        return (columns * size, rows * size)
    }

    private func footprintProblems(id: String, rows: [String], footprint: [Cell]) -> [String] {
        let (width, height) = pixelSize(of: footprint)
        guard rows.count == height, rows.allSatisfy({ $0.count == width }) else {
            return ["\(id): must be \(width)x\(height) to fit its footprint"]
        }
        let cells = Set(Footprint.normalize(footprint))
        for (y, row) in rows.enumerated() {
            for (x, ch) in row.enumerated() where ch != Self.transparent && !cells.contains(Cell(x / size, y / size)) {
                return ["\(id): pixels outside its footprint must be transparent"]
            }
        }
        return []
    }
}
