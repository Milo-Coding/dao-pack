import GameCore
import SwiftUI

/// Draws the Backpack grid. In interactive mode: drag to move, tap to rotate,
/// long-press for details (GDD section 11).
struct BackpackView: View {
    let backpack: Backpack
    let content: ContentLibrary
    var interactive = false
    /// Item instance ids to flash (battle playback).
    var flashing: Set<Int> = []
    /// Item instance ids that are Recipe ingredients with their partner owned: they glow,
    /// and show "?" when the Recipe is undiscovered (GDD section 5).
    var hinted: [Int: Bool] = [:]
    var onMove: (Int, Cell) -> Void = { _, _ in }
    var onRotate: (Int) -> Void = { _ in }
    var onDetails: (Int) -> Void = { _ in }

    @State private var dragging: (id: Int, offset: CGSize)?

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width / CGFloat(backpack.columns), geo.size.height / CGFloat(backpack.rows))
            let gridWidth = size * CGFloat(backpack.columns)
            ZStack(alignment: .topLeading) {
                ForEach(0..<backpack.rows, id: \.self) { row in
                    ForEach(0..<backpack.columns, id: \.self) { column in
                        let cell = Cell(column, row)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(backpack.isUnlocked(cell) ? Theme.openCell : Theme.lockedCell)
                            .overlay {
                                if !backpack.isUnlocked(cell) {
                                    Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.white.opacity(0.12))
                                }
                            }
                            .frame(width: size - 3, height: size - 3)
                            .offset(x: CGFloat(column) * size + 1.5, y: CGFloat(row) * size + 1.5)
                    }
                }
                ForEach(backpack.items) { item in
                    itemView(item, size: size)
                }
            }
            .frame(width: gridWidth, height: size * CGFloat(backpack.rows), alignment: .topLeading)
            .frame(maxWidth: .infinity)
        }
        .aspectRatio(CGFloat(backpack.columns) / CGFloat(backpack.rows), contentMode: .fit)
    }

    @ViewBuilder
    private func itemView(_ item: PlacedItem, size: CGFloat) -> some View {
        if let def = content.item(item.itemID) {
            let cells = item.cells
            let minC = cells.map(\.column).min()!, minR = cells.map(\.row).min()!
            let maxC = cells.map(\.column).max()!, maxR = cells.map(\.row).max()!
            let w = CGFloat(maxC - minC + 1) * size, h = CGFloat(maxR - minR + 1) * size
            let isDragging = dragging?.id == item.id
            let flash = flashing.contains(item.id)
            let label = labelCell(cells)

            ZStack(alignment: .topLeading) {
                ForEach(cells, id: \.self) { cell in
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Theme.color(def.element).opacity(flash ? 1 : 0.85))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.frame(item.tier), lineWidth: item.tier > 1 ? 2.5 : 1))
                        .frame(width: size - 4, height: size - 4)
                        .offset(x: CGFloat(cell.column - minC) * size + 2, y: CGFloat(cell.row - minR) * size + 2)
                }
                if PixelArt.has(def.id) {
                    // A rectangular Item gets one sprite across its whole footprint; any other
                    // shape gets it in the cell nearest its center. Element symbol in the
                    // corner (shape as well as color, for color-blind players), Tier stars below.
                    let rectangular = cells.count == (maxC - minC + 1) * (maxR - minR + 1)
                    let box = rectangular ? CGSize(width: w - 6, height: h - 6) : CGSize(width: size - 6, height: size - 6)
                    let spriteSide = min(box.width, box.height) - size * 0.24
                    ZStack {
                        PixelSprite(id: def.id).frame(width: spriteSide, height: spriteSide).offset(y: -size * 0.04)
                        Image(systemName: Theme.symbol(def.element))
                            .font(.system(size: size * 0.14, weight: .bold))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .padding(size * 0.04)
                            .opacity(0.8)
                        Text(Theme.stars(item.tier)).font(.system(size: size * 0.13))
                            .foregroundStyle(Theme.frame(max(2, item.tier)))
                            .shadow(color: .black, radius: 1)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                    .foregroundStyle(.white)
                    .frame(width: box.width, height: box.height)
                    .offset(x: rectangular ? 3 : CGFloat(label.column - minC) * size + 3,
                            y: rectangular ? 3 : CGFloat(label.row - minR) * size + 3)
                    .accessibilityElement()
                    .accessibilityLabel("\(def.name), Tier \(item.tier)")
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
                        Text(Theme.stars(item.tier)).font(.system(size: size * 0.14)).foregroundStyle(Theme.frame(max(2, item.tier)))
                    }
                    .foregroundStyle(.white)
                    .frame(width: size - 6, height: size - 6)
                    .offset(x: CGFloat(label.column - minC) * size + 3, y: CGFloat(label.row - minR) * size + 3)
                }
            }
            .frame(width: w, height: h, alignment: .topLeading)
            .overlay(alignment: .topTrailing) {
                if let known = hinted[item.id] {
                    Image(systemName: known ? "sparkles" : "questionmark.circle.fill")
                        .font(.system(size: size * 0.2, weight: .bold))
                        .foregroundStyle(.yellow)
                        .padding(3)
                }
            }
            .shadow(color: hinted[item.id] != nil ? .yellow.opacity(0.6) : .clear, radius: 5)
            // Gestures go before .offset: modifiers after it keep the un-offset hit area.
            .contentShape(Rectangle())
            .modifier(InteractionModifier(enabled: interactive, item: item, size: size, dragging: $dragging,
                                          onMove: onMove, onRotate: onRotate, onDetails: onDetails))
            .scaleEffect(flash ? 1.08 : (isDragging ? 1.05 : 1))
            .shadow(color: flash ? .white.opacity(0.8) : .clear, radius: 8)
            .animation(.easeOut(duration: 0.12), value: flash)
            .offset(x: CGFloat(minC) * size + (isDragging ? dragging!.offset.width : 0),
                    y: CGFloat(minR) * size + (isDragging ? dragging!.offset.height : 0))
            .zIndex(isDragging ? 10 : 1)
        }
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

private struct InteractionModifier: ViewModifier {
    let enabled: Bool
    let item: PlacedItem
    let size: CGFloat
    @Binding var dragging: (id: Int, offset: CGSize)?
    let onMove: (Int, Cell) -> Void
    let onRotate: (Int) -> Void
    let onDetails: (Int) -> Void

    func body(content: Content) -> some View {
        if enabled {
            content
                .onTapGesture { onRotate(item.id) }
                .onLongPressGesture(minimumDuration: 0.4) { onDetails(item.id) }
                .simultaneousGesture(
                    // Global coordinates: the Item follows the finger through `.offset`, so in
                    // its own (local) coordinates the finger barely moves and the translation
                    // collapses, which lost drags released while the finger was still moving.
                    DragGesture(minimumDistance: 8, coordinateSpace: .global)
                        .onChanged { value in dragging = (item.id, value.translation) }
                        .onEnded { value in
                            dragging = nil
                            let dc = Int((value.translation.width / size).rounded())
                            let dr = Int((value.translation.height / size).rounded())
                            if dc != 0 || dr != 0 {
                                onMove(item.id, Cell(item.origin.column + dc, item.origin.row + dr))
                            }
                        })
        } else {
            content
        }
    }
}
