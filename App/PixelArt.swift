import GameCore
import SwiftUI
import UIKit

/// Draws the pixel art in `Content/sprites.json` (GDD section 12). The sheet is set once by
/// AppModel; views ask for sprites by Item, enemy or Cultivator id.
enum PixelArt {
    static var sheet: SpriteSheet? {
        didSet { colors = sheet.map { $0.palette.mapValues { Color(hex: $0) } } ?? [:] }
    }
    private(set) static var colors: [String: Color] = [:]

    static func has(_ id: String) -> Bool { sheet?.sprite(id) != nil || sheets?.items[id] != nil || sheets?.effects[id] != nil }

    static func hasCharacter(_ id: String) -> Bool {
        sheet?.frames(character: id, pose: .idle) != nil || sheets?.characters[id] != nil
    }

    // MARK: Higher resolution sheets (GDD 14p, M24, ADR 0007)

    private(set) static var sheets: SheetIndex?
    private static var contentURL: URL?
    private static var images: [String: CGImage] = [:]
    private static var frameCache: [String: [CGImage]] = [:]

    static func loadSheets(from url: URL) {
        contentURL = url
        sheets = try? SheetIndex.load(from: url)
    }

    private static func image(_ file: String) -> CGImage? {
        if let cached = images[file] { return cached }
        guard let url = contentURL?.appendingPathComponent(file),
              let image = UIImage(contentsOfFile: url.path)?.cgImage else { return nil }
        images[file] = image
        return image
    }

    static func sceneImage(_ file: String) -> CGImage? { image(file) }

    /// An Item's or effect's sheet, if it has one.
    static func sheetImage(_ id: String) -> CGImage? {
        guard let file = sheets?.items[id] ?? sheets?.effects[id] else { return nil }
        return image(file)
    }

    /// A character's frames for a Pose, cut from its sheet once and kept.
    static func sheetFrames(character id: String, pose: Pose) -> (frames: [CGImage], art: CGFloat)? {
        guard let entry = sheets?.characters[id], let row = entry.row(for: pose) else { return nil }
        let key = "\(id)#\(row)"
        let art = CGFloat(entry.artSize) / CGFloat(entry.frameSize)
        if let cached = frameCache[key] { return (cached, art) }
        guard let image = image(entry.file) else { return nil }
        let size = entry.frameSize
        let frames = (0..<entry.frames).compactMap {
            image.cropping(to: CGRect(x: $0 * size, y: row * size, width: size, height: size))
        }
        frameCache[key] = frames
        return (frames, art)
    }
}

/// Plays a character's sheet frames, about 6 a second, with hard pixel edges: in a loop, or
/// once and held on the last frame for a Pose that does not loop (slain, GDD 14ab). The frame
/// has a margin around the drawing, so it is drawn larger to keep the drawing the size the
/// view asked for.
struct SheetAnimation: View {
    let frames: [CGImage]
    /// The drawing's share of the frame.
    let art: CGFloat
    var flipped = false
    var pose: Pose = .idle
    /// When this Pose began showing, so a Pose that plays once starts from its first frame.
    @State private var start = Date()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 6)) { context in
            let index = pose.loops
                ? pose.frameIndex(elapsed: context.date.timeIntervalSinceReferenceDate, fps: 6, count: frames.count)
                : pose.frameIndex(elapsed: context.date.timeIntervalSince(start), fps: 6, count: frames.count)
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height) / art
                Image(decorative: frames[index], scale: 1, orientation: flipped ? .upMirrored : .up)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: side, height: side)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
            .aspectRatio(1, contentMode: .fit)
        }
        .accessibilityHidden(true)
    }
}

/// One sprite, scaled to fit with hard pixel edges. Shows nothing if the id has no sprite.
/// Item sprites can be any footprint size (SPRITES.md section 2), so the aspect ratio follows
/// the sprite, turned with the Item.
struct PixelSprite: View {
    let rows: [String]?
    /// The higher resolution art, when there is a sheet (ADR 0007).
    var image: CGImage?
    var animation: (frames: [CGImage], art: CGFloat)?
    var pose: Pose = .idle
    /// Mirror left to right, so enemies face the Cultivator.
    var flipped = false
    /// Clockwise quarter turns, matching `Footprint.rotate`.
    var quarterTurns = 0

    /// An Item's sprite.
    init(id: String, flipped: Bool = false, quarterTurns: Int = 0) {
        rows = PixelArt.sheet?.sprite(id)
        image = PixelArt.sheetImage(id)
        self.flipped = flipped
        self.quarterTurns = quarterTurns
    }

    /// A Cultivator's or enemy's sprite in a Pose, or its fallback (SPRITES.md section 1).
    init(character id: String, pose: Pose = .idle, flipped: Bool = false) {
        rows = PixelArt.sheet?.frames(character: id, pose: pose)?.first
        animation = PixelArt.sheetFrames(character: id, pose: pose)
        self.pose = pose
        self.flipped = flipped
    }

    var body: some View {
        if let animation {
            SheetAnimation(frames: animation.frames, art: animation.art, flipped: flipped, pose: pose)
                // A new identity per Pose restarts a Pose that plays once from its first frame.
                .id(pose)
        } else if let image {
            let turns = (quarterTurns % 4 + 4) % 4
            let orientation: Image.Orientation = [.up, .right, .down, .left][turns]
            let w = CGFloat(turns % 2 == 0 ? image.width : image.height)
            let h = CGFloat(turns % 2 == 0 ? image.height : image.width)
            Image(decorative: image, scale: 1, orientation: flipped ? .upMirrored : orientation)
                .resizable()
                .interpolation(.none)
                .aspectRatio(w / h, contentMode: .fit)
                .accessibilityHidden(true)
        } else if let rows, let first = rows.first {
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
