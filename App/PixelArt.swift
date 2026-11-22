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
}

/// One sprite, scaled to fit with hard pixel edges. Shows nothing if the id has no sprite.
struct PixelSprite: View {
    let id: String
    /// Mirror left to right, so enemies face the Cultivator.
    var flipped = false

    var body: some View {
        if let rows = PixelArt.sheet?.sprite(id) {
            let size = rows.count
            Canvas { context, canvas in
                let px = min(canvas.width, canvas.height) / CGFloat(size)
                let ox = (canvas.width - px * CGFloat(size)) / 2
                let oy = (canvas.height - px * CGFloat(size)) / 2
                for (y, row) in rows.enumerated() {
                    for (x, ch) in row.enumerated() where ch != SpriteSheet.transparent {
                        guard let color = PixelArt.colors[String(ch)] else { continue }
                        let column = flipped ? size - 1 - x : x
                        // A hair of overlap hides seams between pixels at fractional scales.
                        let rect = CGRect(x: ox + CGFloat(column) * px, y: oy + CGFloat(y) * px,
                                          width: px + 0.5, height: px + 0.5)
                        context.fill(Path(rect), with: .color(color))
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
        }
    }
}

/// An Item's sprite, or its Element and Type symbols if it has none.
struct ItemIcon: View {
    let def: ItemDefinition

    var body: some View {
        if PixelArt.has(def.id) {
            PixelSprite(id: def.id)
        } else {
            HStack(spacing: 2) {
                Image(systemName: Theme.symbol(def.element))
                Image(systemName: Theme.symbol(def.type))
            }
        }
    }
}
