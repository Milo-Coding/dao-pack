#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// One of the looks every Cultivator and enemy sprite must have (docs/SPRITES.md section 1).
public enum Pose: String, CaseIterable, Codable, Sendable {
    case idleShop = "idle_shop"
    case idle, attack, cast, hit, afflicted, slain, victory

    /// What the app shows when this Pose has no frames. `idle` has none: it must exist.
    public var fallback: Pose? {
        switch self {
        case .idle: return nil
        case .cast: return .attack
        case .idleShop, .attack, .hit, .afflicted, .slain, .victory: return .idle
        }
    }

    /// Whether the Pose's frames loop. `slain` plays once and holds its last frame, so a
    /// fallen character does not fall again and again (GDD 14ab).
    public var loops: Bool { self != .slain }

    /// The frame to show `elapsed` seconds after the Pose began, at `fps` frames a second.
    public func frameIndex(elapsed: Double, fps: Double, count: Int) -> Int {
        guard count > 1 else { return 0 }
        let step = max(0, Int(elapsed * fps))
        return loops ? step % count : min(step, count - 1)
    }

    /// The Poses a content test requires. A fallback does not count.
    public static func required(cultivator: Bool) -> [Pose] {
        let shared: [Pose] = [.idle, .attack, .hit, .afflicted, .slain, .victory]
        return cultivator ? [.idleShop] + shared : shared
    }

    /// The Pose to show when several apply at once:
    /// slain > victory > hit > attack or cast > afflicted > idle.
    public static func showing(slain: Bool, victory: Bool, hit: Bool, acting: Pose?, afflicted: Bool,
                               resting: Pose = .idle) -> Pose {
        if slain { return .slain }
        if victory { return .victory }
        if hit { return .hit }
        if let acting { return acting }
        if afflicted { return .afflicted }
        return resting
    }
}

/// The pixel art for Items, enemies and Cultivators (GDD section 12), loaded from
/// `Content/sprites.json`. Plain data: GameCore only loads and validates it, the app draws it.
///
/// `sprites` holds the single-frame sprites (Items). `characters` holds each Cultivator's and
/// enemy's Poses, each a list of frames. Each frame or sprite is rows of characters. "." is transparent; every other character is a key into
/// `palette`, whose values are "rrggbb" hex colors, as in `cosmetics.json`. Characters are
/// `size` x `size`. An Item's sprite fits its unrotated footprint at `size` pixels per cell,
/// with every pixel outside the footprint's cells transparent (docs/SPRITES.md section 2).
public struct SpriteSheet: Codable, Hashable, Sendable {
    /// The file format version. Version 2 added `characters` with their Poses.
    public static let currentVersion = 2

    public var version: Int
    public var size: Int
    public var palette: [String: String]
    public var sprites: [String: [String]]
    /// Character id, then Pose name (`Pose.rawValue`), then frames, each a list of rows.
    public var characters: [String: [String: [[String]]]]

    public init(version: Int = SpriteSheet.currentVersion, size: Int, palette: [String: String],
                sprites: [String: [String]], characters: [String: [String: [[String]]]] = [:]) {
        self.version = version
        self.size = size
        self.palette = palette
        self.sprites = sprites
        self.characters = characters
    }

    public static let transparent: Character = "."

    /// The effect sprite played over an Item when it fires an effect of this kind.
    public static func effectSpriteID(_ kind: EffectKind) -> String {
        switch kind {
        case .damage: return "fx_damage"
        case .damageAll: return "fx_damage_all"
        case .heal: return "fx_heal"
        case .shield: return "fx_shield"
        case .burn: return "fx_burn"
        case .triggerAdjacent: return "fx_trigger"
        case .poison: return "fx_poison"
        case .stun: return "fx_stun"
        case .chill: return "fx_chill"
        case .weaken: return "fx_weaken"
        }
    }

    /// Harmful Statuses, drawn as an overlay on a character in its afflicted Pose.
    public static let harmfulStatuses = StatusKind.allCases.map(\.rawValue)
    /// Statuses shown as a badge under a health bar.
    public static let badgeStatuses = harmfulStatuses + ["shield", "armor"]

    /// Drawn on a Sealed shop offer (GDD 14j).
    public static let sealSpriteID = "ui_seal"

    /// The shared effect sprites a content test requires (docs/SPRITES.md section 3).
    public static var requiredEffectSprites: [String] {
        harmfulStatuses.map { "status_\($0)" } + badgeStatuses.map { "badge_\($0)" } + EffectKind.allCases.map(effectSpriteID)
            + [sealSpriteID]
    }

    /// The sprite id for a Sect's Cultivator.
    public static func cultivatorID(path: String) -> String { "cultivator_\(path)" }

    public func sprite(_ id: String) -> [String]? { sprites[id] }

    /// A character's frames for a Pose, following fallbacks when it has none.
    public func frames(character id: String, pose: Pose) -> [[String]]? {
        guard let poses = characters[id] else { return nil }
        var current: Pose? = pose
        while let p = current {
            if let frames = poses[p.rawValue], !frames.isEmpty { return frames }
            current = p.fallback
        }
        return nil
    }

    public static func load(from directory: URL) throws -> SpriteSheet {
        let url = directory.appendingPathComponent("sprites.json")
        guard let data = try? Data(contentsOf: url) else { throw ContentError.missingFile("sprites.json") }
        return try JSONDecoder().decode(SpriteSheet.self, from: data)
    }

    /// Every problem found: missing sprites for Items, missing characters or required Poses for
    /// enemies and Sect Cultivators, wrong sizes, unknown colors. Empty means the sheet is valid.
    public func validate(against content: ContentLibrary) -> [String] {
        var problems: [String] = []
        if version != Self.currentVersion { problems.append("sprites.json version \(version) is not \(Self.currentVersion)") }
        for (key, hex) in palette {
            if key.count != 1 || key == String(Self.transparent) { problems.append("Palette key \(key) must be one character other than .") }
            if hex.count != 6 || UInt32(hex, radix: 16) == nil {
                problems.append("Palette \(key): \(hex) is not rrggbb")
            }
        }
        for id in content.items.map(\.id) + Self.requiredEffectSprites where sprites[id] == nil {
            problems.append("No sprite for \(id)")
        }
        let cultivators = content.paths.map { Self.cultivatorID(path: $0.id) }
        for (id, cultivator) in content.enemies.map({ ($0.id, false) }) + cultivators.map({ ($0, true) }) {
            guard let poses = characters[id] else { problems.append("No sprite for \(id)"); continue }
            for pose in Pose.required(cultivator: cultivator) where (poses[pose.rawValue] ?? []).isEmpty {
                problems.append("\(id): no \(pose.rawValue) Pose")
            }
        }
        for (id, poses) in characters.sorted(by: { $0.key < $1.key }) {
            for (name, frames) in poses.sorted(by: { $0.key < $1.key }) {
                if Pose(rawValue: name) == nil { problems.append("\(id): unknown Pose \(name)") }
                for rows in frames {
                    if rows.count != size || rows.contains(where: { $0.count != size }) {
                        problems.append("\(id) \(name): must be \(size)x\(size)")
                    }
                    let unknown = Set(rows.joined()).filter { $0 != Self.transparent && palette[String($0)] == nil }
                    if !unknown.isEmpty { problems.append("\(id) \(name): unknown colors \(String(unknown.sorted()))") }
                }
            }
        }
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
