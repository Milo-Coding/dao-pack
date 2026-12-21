import GameCore
import SwiftUI

/// The coordinate space the Round screen uses for every drag, so drops can be matched
/// against the Backpack, the Storage Ring and the shop.
let roundSpace = "round"

/// Where the Backpack grid sits on the Round screen, and how big a cell is.
struct GridFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next != .zero { value = next }
    }
}

/// A preview of where a dragged Item would land.
struct DropPreview: Equatable {
    var cells: [Cell]
    var legal: Bool
}

/// Draws the Backpack grid. In interactive mode: drag to move, tap to select, double-tap
/// to rotate (GDD section 11). The parent decides what a drag does when it ends.
struct BackpackView: View {
    let backpack: Backpack
    let content: ContentLibrary
    var interactive = false
    /// Battle playback: the effect sprite to play over each Item that just fired.
    var effects: [Int: String] = [:]
    /// Battle playback: how full each cooldown Item's cooldown is (0 to 1).
    var cooldownFill: [Int: Double] = [:]
    /// Battle playback: passive Items whose aura applies, drawn with a faint glow.
    var glowing: Set<Int> = []
    /// Item instance ids that are Recipe ingredients with their partner owned: they glow,
    /// and show "?" when the Recipe is undiscovered (GDD section 5).
    var hinted: [Int: Bool] = [:]
    /// Ingredients side by side whose Recipe waits for room for its result (GDD 14k).
    var noRoom: Set<Int> = []
    var selectedID: Int?
    var reach: SelectionReach?
    /// Items breaking the Legal Arrangement, tinted red.
    var illegal: Set<Int> = []
    /// The Item being dragged, drawn faded where it was.
    var draggingID: Int?
    var preview: DropPreview?
    /// Locked cells that can be bought now, marked with a "+" and tappable.
    var buyable: Set<Cell> = []
    var selectedCell: Cell?
    var onTapCell: (Cell) -> Void = { _ in }
    var onTap: (Int) -> Void = { _ in }
    var onDoubleTap: (Int) -> Void = { _ in }
    var onHold: (Int) -> Void = { _ in }
    /// Item id, finger location in `roundSpace`, and the finger's offset from the Item's top-left.
    var onDragChanged: (Int, CGPoint, CGSize) -> Void = { _, _, _ in }
    var onDragEnded: (Int, CGPoint) -> Void = { _, _ in }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width / CGFloat(backpack.columns), geo.size.height / CGFloat(backpack.rows))
            let gridWidth = size * CGFloat(backpack.columns)
            let inset = (geo.size.width - gridWidth) / 2
            let frame = geo.frame(in: .named(roundSpace))
            let gridOrigin = CGPoint(x: frame.minX + inset, y: frame.minY)
            ZStack(alignment: .topLeading) {
                ForEach(0..<backpack.rows, id: \.self) { row in
                    ForEach(0..<backpack.columns, id: \.self) { column in
                        cellView(Cell(column, row), size: size)
                    }
                }
                ForEach(backpack.items) { item in
                    itemView(item, size: size, gridOrigin: gridOrigin)
                }
            }
            .frame(width: gridWidth, height: size * CGFloat(backpack.rows), alignment: .topLeading)
            .frame(maxWidth: .infinity)
            .preference(key: GridFrameKey.self,
                        value: CGRect(origin: gridOrigin, size: CGSize(width: gridWidth, height: size * CGFloat(backpack.rows))))
        }
        .aspectRatio(CGFloat(backpack.columns) / CGFloat(backpack.rows), contentMode: .fit)
    }

    private func cellView(_ cell: Cell, size: CGFloat) -> some View {
        let unlocked = backpack.isUnlocked(cell)
        let previewed = preview?.cells.contains(cell) ?? false
        let inReach = reach?.emptyCells.contains(cell) ?? false
        return RoundedRectangle(cornerRadius: 6)
            .fill(unlocked ? Theme.openCell : Theme.lockedCell)
            // Keeps open cells apart where the Scene behind is as light as they are.
            .overlay { if unlocked { RoundedRectangle(cornerRadius: 6).strokeBorder(.white.opacity(0.09)) } }
            .overlay {
                if inReach { RoundedRectangle(cornerRadius: 6).fill(Theme.outgoing.opacity(0.25)) }
                if previewed {
                    RoundedRectangle(cornerRadius: 6).fill((preview!.legal ? Color.white : Color.red).opacity(0.3))
                }
                if buyable.contains(cell) {
                    Image(systemName: "plus").font(.caption.bold()).foregroundStyle(Theme.stone.opacity(0.7))
                } else if !unlocked {
                    Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.white.opacity(0.22))
                }
                if selectedCell == cell { RoundedRectangle(cornerRadius: 6).stroke(.white, lineWidth: 2) }
            }
            .frame(width: size - 3, height: size - 3)
            .contentShape(Rectangle())
            .onTapGesture { if interactive && buyable.contains(cell) { onTapCell(cell) } }
            .offset(x: CGFloat(cell.column) * size + 1.5, y: CGFloat(cell.row) * size + 1.5)
    }

    @ViewBuilder
    private func itemView(_ item: PlacedItem, size: CGFloat, gridOrigin: CGPoint) -> some View {
        if let def = content.item(item.itemID) {
            let cells = item.cells
            let minC = cells.map(\.column).min()!, minR = cells.map(\.row).min()!
            let local = cells.map { Cell($0.column - minC, $0.row - minR) }
            let effect = effects[item.id]
            let ring = ringColor(item.id)
            let w = CGFloat(local.map(\.column).max()! + 1) * size, h = CGFloat(local.map(\.row).max()! + 1) * size

            ItemTile(def: def, cells: local, size: size, rotation: item.rotation,
                     cooldown: cooldownFill[item.id], tint: illegal.contains(item.id) ? .red : nil, outline: ring)
                .overlay {
                    if let effect {
                        PixelSprite(id: effect).frame(width: min(w, h) * 0.8, height: min(w, h) * 0.8)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if noRoom.contains(item.id) {
                        Image(systemName: "tray.full.fill")
                            .font(.system(size: size * 0.2, weight: .bold))
                            .foregroundStyle(.red)
                            .padding(3)
                            .accessibilityLabel("No room for the Recipe's result")
                    } else if let known = hinted[item.id] {
                        Image(systemName: known ? "sparkles" : "questionmark.circle.fill")
                            .font(.system(size: size * 0.2, weight: .bold))
                            .foregroundStyle(.yellow)
                            .padding(3)
                            .accessibilityLabel(known ? "Recipe partner owned" : "Undiscovered Recipe partner owned")
                    }
                }
                .shadow(color: hinted[item.id] != nil ? .yellow.opacity(0.6) : .clear, radius: 5)
                .shadow(color: glowing.contains(item.id) ? Theme.incoming.opacity(0.55) : .clear, radius: 7)
                // The touch area is the Item's own cells, not its bounding box, so the empty
                // corner of an L-shape never blocks the Item sitting there (GDD 14i).
                .contentShape(FootprintShape(cells: local, size: size))
                .modifier(InteractionModifier(
                    enabled: interactive, item: item,
                    topLeft: CGPoint(x: gridOrigin.x + CGFloat(minC) * size, y: gridOrigin.y + CGFloat(minR) * size),
                    onTap: onTap, onDoubleTap: onDoubleTap, onHold: onHold, onDragChanged: onDragChanged, onDragEnded: onDragEnded))
                .opacity(draggingID == item.id ? 0.3 : 1)
                .scaleEffect(effect != nil ? 1.05 : 1)
                .animation(.easeOut(duration: 0.12), value: effect)
                .offset(x: CGFloat(minC) * size, y: CGFloat(minR) * size)
        }
    }

    /// Selection highlight: the selected Item, what it boosts, what boosts it, what counters it.
    private func ringColor(_ id: Int) -> Color? {
        guard let selectedID else { return nil }
        if id == selectedID { return .white }
        guard let reach else { return nil }
        if reach.countering.contains(id) { return .red }
        if reach.outgoing.contains(id) { return Theme.outgoing }
        if reach.incoming.contains(id) { return Theme.incoming }
        return nil
    }
}

/// One Item drawn over its footprint: a tile per cell, its sprite, Element symbol and Tier
/// stars. Used in the Backpack and for the Item being dragged.
struct ItemTile: View {
    let def: ItemDefinition
    /// The Item's fixed Tier (GDD 14k).
    var tier: Int { def.tier }
    /// Footprint cells with the bounding box starting at (0, 0).
    let cells: [Cell]
    let size: CGFloat
    /// Clockwise quarter turns, so the sprite turns with the footprint.
    var rotation = 0
    /// Battle playback: how full this Item's cooldown is (0 to 1), drawn as a bar.
    var cooldown: Double?
    var flash = false
    var tint: Color?
    var outline: Color?

    var body: some View {
        let maxC = cells.map(\.column).max()!, maxR = cells.map(\.row).max()!
        let w = CGFloat(maxC + 1) * size, h = CGFloat(maxR + 1) * size
        let label = labelCell(cells)
        ZStack(alignment: .topLeading) {
            ForEach(cells, id: \.self) { cell in
                RoundedRectangle(cornerRadius: 7)
                    .fill(Theme.color(def.element).opacity(flash ? 1 : 0.85))
                    .overlay { if let tint { RoundedRectangle(cornerRadius: 7).fill(tint.opacity(0.45)) } }
                    .overlay(RoundedRectangle(cornerRadius: 7)
                        .stroke(outline ?? Theme.frame(tier), lineWidth: outline != nil ? 3 : (tier > 1 ? 2.5 : 1)))
                    .frame(width: size - 4, height: size - 4)
                    .offset(x: CGFloat(cell.column) * size + 2, y: CGFloat(cell.row) * size + 2)
            }
            if PixelArt.has(def.id) {
                // The sprite covers the whole footprint at 16 pixels per cell, turned with the
                // Item (SPRITES.md section 2). The Element symbol (shape as well as color, for
                // color-blind players) and Tier stars sit in the cell nearest the center.
                let inset = size * 0.1
                PixelSprite(id: def.id, quarterTurns: rotation)
                    .frame(width: w - inset * 2, height: h - inset * 2)
                    .offset(x: inset, y: inset)
                ZStack {
                    Image(systemName: Theme.symbol(def.element))
                        .font(.system(size: size * 0.14, weight: .bold))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(size * 0.04)
                        .opacity(0.8)
                    Text(Theme.stars(tier)).font(.system(size: size * 0.13))
                        .foregroundStyle(Theme.frame(max(2, tier)))
                        .shadow(color: .black, radius: 1)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .foregroundStyle(.white)
                .frame(width: size - 6, height: size - 6)
                .offset(x: CGFloat(label.column) * size + 3, y: CGFloat(label.row) * size + 3)
                .accessibilityElement()
                .accessibilityLabel("\(def.name), Tier \(tier)")
            } else {
                VStack(spacing: 1) {
                    HStack(spacing: 2) {
                        Image(systemName: Theme.symbol(def.element))
                        Image(systemName: Theme.symbol(def.type))
                    }
                    .font(.system(size: size * 0.17))
                    Text(def.name)
                        .font(.system(size: size * 0.15, weight: .semibold))
                        .lineLimit(2).minimumScaleFactor(0.6)
                        .multilineTextAlignment(.center)
                    Text(Theme.stars(tier)).font(.system(size: size * 0.14)).foregroundStyle(Theme.frame(max(2, tier)))
                }
                .foregroundStyle(.white)
                .frame(width: size - 6, height: size - 6)
                .offset(x: CGFloat(label.column) * size + 3, y: CGFloat(label.row) * size + 3)
            }
        }
        .overlay(alignment: .topLeading) {
            if let cooldown {
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.45))
                    Capsule().fill(Color.white.opacity(0.85)).frame(width: (size - 14) * max(0, min(1, cooldown)))
                }
                // Along the top of the center cell, clear of the Element symbol and Tier stars.
                .frame(width: size * 0.6, height: max(3, size * 0.05))
                .offset(x: CGFloat(label.column) * size + size * 0.3, y: CGFloat(label.row) * size + size * 0.08)
            }
        }
        .frame(width: w, height: h, alignment: .topLeading)
    }

    /// The cell nearest the footprint's center, where the label goes.
    private func labelCell(_ cells: [Cell]) -> Cell {
        let cx = Double(cells.map(\.column).reduce(0, +)) / Double(cells.count)
        let cy = Double(cells.map(\.row).reduce(0, +)) / Double(cells.count)
        return cells.min { a, b in
            hypot(Double(a.column) - cx, Double(a.row) - cy) < hypot(Double(b.column) - cx, Double(b.row) - cy)
        }!
    }
}

/// The union of an Item's cells, used as its touch area.
struct FootprintShape: Shape {
    let cells: [Cell]
    let size: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for cell in cells {
            path.addRect(CGRect(x: CGFloat(cell.column) * size, y: CGFloat(cell.row) * size, width: size, height: size))
        }
        return path
    }
}

/// Tap selects, hold opens details, double-tap rotates, drag moves (GDD section 11 and 14n).
struct InteractionModifier: ViewModifier {
    let enabled: Bool
    let item: PlacedItem
    /// The Item's top-left corner in `roundSpace`.
    let topLeft: CGPoint
    let onTap: (Int) -> Void
    let onDoubleTap: (Int) -> Void
    let onHold: (Int) -> Void
    let onDragChanged: (Int, CGPoint, CGSize) -> Void
    let onDragEnded: (Int, CGPoint) -> Void

    func body(content: Content) -> some View {
        if enabled {
            content
                .gesture(TapGesture(count: 2).onEnded { onDoubleTap(item.id) }
                    .exclusively(before: TapGesture().onEnded { onTap(item.id) }))
                .simultaneousGesture(holdGesture { onHold(item.id) })
                .simultaneousGesture(
                    DragGesture(minimumDistance: 8, coordinateSpace: .named(roundSpace))
                        .onChanged { value in
                            let grab = CGSize(width: value.startLocation.x - topLeft.x, height: value.startLocation.y - topLeft.y)
                            onDragChanged(item.id, value.location, grab)
                        }
                        .onEnded { value in onDragEnded(item.id, value.location) })
        } else {
            content
        }
    }
}

/// A press held still for about 0.4 seconds; moving first starts a drag instead (GDD 14n).
func holdGesture(_ action: @escaping () -> Void) -> some Gesture {
    LongPressGesture(minimumDuration: 0.4, maximumDistance: 8).onEnded { _ in action() }
}
