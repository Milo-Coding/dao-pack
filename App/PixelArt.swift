import GameCore
import SwiftUI

/// Draws the pixel art in `Content/sprites.json` (GDD section 12). The sheet is set once by
/// AppModel; views ask for sprites by Item, enemy or Cultivator id.
enum PixelArt {
    static var sheet: SpriteSheet? {
        didSet { colors = sheet.map { $0.palette.mapValues { Color(hex: $0) } } ?? [:] }
    }
    private(set) static var colors: [String: Color] = [:]

    static func has(_ id: String) -> Bool { sheet?.sprite(id) != nil }

    static func hasCharacter(_ id: String) -> Bool { sheet?.frames(character: id, pose: .idle) != nil }
}

/// One sprite, scaled to fit with hard pixel edges. Shows nothing if the id has no sprite.
/// Item sprites can be any footprint size (SPRITES.md section 2), so the aspect ratio follows
/// the sprite, turned with the Item.
struct PixelSprite: View {
    let rows: [String]?
    /// Mirror left to right, so enemies face the Cultivator.
    var flipped = false
    /// Clockwise quarter turns, matching `Footprint.rotate`.
    var quarterTurns = 0

    /// An Item's sprite.
    init(id: String, flipped: Bool = false, quarterTurns: Int = 0) {
        rows = PixelArt.sheet?.sprite(id)
        self.flipped = flipped
        self.quarterTurns = quarterTurns
    }

    /// A Cultivator's or enemy's sprite in a Pose, or its fallback (SPRITES.md section 1).
    init(character id: String, pose: Pose = .idle, flipped: Bool = false) {
        rows = PixelArt.sheet?.frames(character: id, pose: pose)?.first
        self.flipped = flipped
    }

    var body: some View {
        if let rows, let first = rows.first {
            let pixels = rows.map(Array.init)
            let turns = (quarterTurns % 4 + 4) % 4
            let srcW = first.count, srcH = rows.count
            let w = turns % 2 == 0 ? srcW : srcH, h = turns % 2 == 0 ? srcH : srcW
            Canvas { context, canvas in
                let px = min(canvas.width / CGFloat(w), canvas.height / CGFloat(h))
                let ox = (canvas.width - px * CGFloat(w)) / 2
                let oy = (canvas.height - px * CGFloat(h)) / 2
                for (y, row) in pixels.enumerated() {
                    for (x, ch) in row.enumerated() where ch != SpriteSheet.transparent {
                        guard let color = PixelArt.colors[String(ch)] else { continue }
                        var (tx, ty) = (x, y)
                        // Each clockwise turn maps (x, y) to (height - 1 - y, x), as for footprint cells.
                        var curH = srcH, curW = srcW
                        for _ in 0..<turns {
                            (tx, ty) = (curH - 1 - ty, tx)
                            swap(&curW, &curH)
                        }
                        let column = flipped ? w - 1 - tx : tx
                        // A hair of overlap hides seams between pixels at fractional scales.
                        let rect = CGRect(x: ox + CGFloat(column) * px, y: oy + CGFloat(ty) * px,
                                          width: px + 0.5, height: px + 0.5)
                        context.fill(Path(rect), with: .color(color))
                    }
                }
            }
            .aspectRatio(CGFloat(w) / CGFloat(h), contentMode: .fit)
            .accessibilityHidden(true)
        }
    }
}

/// An Item's sprite, or its Element and Type symbols if it has none.
struct ItemIcon: View {
    let def: ItemDefinition
    /// Clockwise quarter turns, for an Item being rotated before it is bought.
    var quarterTurns = 0

    var body: some View {
        if PixelArt.has(def.id) {
            PixelSprite(id: def.id, quarterTurns: quarterTurns)
        } else {
            HStack(spacing: 2) {
                Image(systemName: Theme.symbol(def.element))
                Image(systemName: Theme.symbol(def.type))
            }
        }
    }
}
