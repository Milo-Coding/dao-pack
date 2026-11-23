import GameCore
import SwiftUI

/// Named screen regions a drag can end over.
struct RegionFramesKey: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

extension View {
    /// Reports this view's frame in `roundSpace` under `name`.
    func reportFrame(_ name: String) -> some View {
        background(GeometryReader { geo in
            Color.clear.preference(key: RegionFramesKey.self, value: [name: geo.frame(in: .named(roundSpace))])
        })
    }
}

/// The Round screen: stats on top, Backpack in the middle, Storage Ring and shop at the
/// bottom (GDD section 11). Tap selects, double-tap rotates, drag moves, buys, stores or sells.
struct RoundView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    enum Detail: Identifiable {
        case placed(Int)
        case stored(Int)
        case offer(Int)
        var id: String {
            switch self {
            case .placed(let id): return "p\(id)"
            case .stored(let id): return "s\(id)"
            case .offer(let slot): return "o\(slot)"
            }
        }
    }

    /// Something being dragged, drawn under the finger at Backpack cell size.
    struct DragInfo {
        var source: Detail
        var def: ItemDefinition
        var rotation: Int
        /// Rotated footprint with its bounding box at (0, 0).
        var cells: [Cell]
        var location: CGPoint
        /// Finger offset from the footprint's top-left corner.
        var grab: CGSize
    }

    @State private var detail: Detail?
    @State private var selection: Detail?
    /// A buyable locked cell the player tapped; shown in the info card with its price.
    @State private var selectedCell: Cell?
    @State private var showHelp = false
    @State private var drag: DragInfo?
    @State private var grid: CGRect = .zero
    @State private var regions: [String: CGRect] = [:]
    /// Rotation chosen for each shop slot before buying.
    @State private var offerRotation: [Int: Int] = [:]

    private var cellSize: CGFloat { grid.width / CGFloat(max(1, run.state.backpack.columns)) }

    var body: some View {
        VStack(spacing: 8) {
            header
            if let tip = model.tutorialTip { TutorialBanner(tip: tip) }
            backpack
            storageRing
            infoCard
            shop
            buttons
        }
        .padding(.vertical, 8)
        .overlay(alignment: .topLeading) { ghost }
        .coordinateSpace(name: roundSpace)
        .onPreferenceChange(GridFrameKey.self) { grid = $0 }
        .onPreferenceChange(RegionFramesKey.self) { regions = $0 }
        .onChange(of: run.state.shop) { offerRotation = [:] }
        .sheet(item: $detail) { detail in
            ItemDetailView(run: run, detail: detail) { self.detail = nil }
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showHelp) { HelpView(run: run).presentationDetents([.large]) }
    }

    // MARK: Backpack

    private var selectedPlacedID: Int? {
        if case .placed(let id) = selection, run.state.backpack.item(id) != nil { return id }
        return nil
    }

    private var backpack: some View {
        let selected = selectedPlacedID
        return BackpackView(
            backpack: run.state.backpack, content: run.content, interactive: true,
            hinted: hints, noRoom: Set(run.recipeHints.filter(\.noRoom).flatMap(\.instanceIDs)), selectedID: selected, reach: selected.map(run.reach(of:)),
            illegal: Set(run.state.backpack.illegalItemIDs),
            draggingID: { if case .placed(let id) = drag?.source { return id } else { return nil } }(),
            preview: preview,
            buyable: Set(run.buyableCells), selectedCell: selectedCell,
            onTapCell: { cell in
                selection = nil
                selectedCell = selectedCell == cell ? nil : cell
                Haptics.light()
            },
            onTap: { toggle(.placed($0)) },
            onDoubleTap: { model.rotate($0) },
            onDragChanged: { id, location, grab in
                guard let item = run.state.backpack.item(id), let def = run.content.item(item.itemID) else { return }
                drag = DragInfo(source: .placed(id), def: def, rotation: item.rotation,
                                cells: Footprint.normalize(item.cells), location: location, grab: grab)
            },
            onDragEnded: { _, location in endDrag(at: location) })
            .padding(.horizontal, 8)
    }

    /// Ingredient instance id to whether its Recipe is already discovered.
    private var hints: [Int: Bool] {
        var result: [Int: Bool] = [:]
        for hint in run.recipeHints {
            let known = model.meta.isDiscovered(recipe: hint.recipeID)
            for id in hint.instanceIDs { result[id] = (result[id] ?? false) || known }
        }
        return result
    }

    // MARK: Dragging

    /// The Backpack cell the dragged Item's top-left would land on, if the finger is over the grid.
    private func dropOrigin(_ drag: DragInfo) -> Cell? {
        guard cellSize > 0, grid.insetBy(dx: -cellSize / 2, dy: -cellSize / 2).contains(drag.location) else { return nil }
        let x = drag.location.x - drag.grab.width - grid.minX
        let y = drag.location.y - drag.grab.height - grid.minY
        return Cell(Int((x / cellSize).rounded()), Int((y / cellSize).rounded()))
    }

    private var preview: DropPreview? {
        guard let drag, let origin = dropOrigin(drag) else { return nil }
        let pack = run.state.backpack
        let cells = drag.cells.map { $0.offset(by: origin) }
        let ignoring: Set<Int> = { if case .placed(let id) = drag.source { return [id] } else { return [] } }()
        return DropPreview(cells: cells.filter(pack.isOnGrid), legal: pack.canOccupy(cells, ignoring: ignoring))
    }

    private func region(_ name: String, contains point: CGPoint) -> Bool {
        regions[name]?.contains(point) ?? false
    }

    /// Ends a drag: over the Backpack it moves or buys; over the Storage Ring it stores or
    /// buys into the ring; over the shop it sells. A Backpack Item dropped anywhere else goes
    /// to the Storage Ring (GDD section 3).
    private func endDrag(at location: CGPoint) {
        guard var info = drag else { return }
        info.location = location
        drag = nil
        if let origin = dropOrigin(info) {
            switch info.source {
            case .placed(let id): model.move(id, to: origin)
            case .stored(let id): model.move(id, to: origin, rotation: info.rotation)
            case .offer(let slot): model.buy(slot: slot, at: origin, rotation: info.rotation)
            }
        } else if region("storage", contains: location) {
            switch info.source {
            case .placed(let id): model.store(id)
            case .offer(let slot): model.buyToStorage(slot: slot, rotation: info.rotation)
            case .stored: break
            }
        } else if region("shop", contains: location) {
            switch info.source {
            case .placed(let id), .stored(let id): model.sell(id)
            case .offer: break
            }
        } else if case .placed(let id) = info.source {
            model.store(id)
        }
    }

    private func startDrag(_ source: Detail, def: ItemDefinition, rotation: Int, location: CGPoint) {
        let cells = Footprint.rotate(def.footprint, quarterTurns: rotation)
        let w = CGFloat(cells.map(\.column).max()! + 1), h = CGFloat(cells.map(\.row).max()! + 1)
        // Hold the Item by its center, lifted a little above the finger so it stays visible.
        drag = DragInfo(source: source, def: def, rotation: rotation, cells: cells, location: location,
                        grab: CGSize(width: w * cellSize / 2, height: h * cellSize / 2 + cellSize * 0.6))
    }

    @ViewBuilder
    private var ghost: some View {
        if let drag, cellSize > 0 {
            ItemTile(def: drag.def, cells: drag.cells, size: cellSize, rotation: drag.rotation,
                     tint: preview.map { $0.legal ? nil : .red } ?? nil)
                .opacity(0.85)
                .shadow(radius: 6)
                .offset(x: drag.location.x - drag.grab.width, y: drag.location.y - drag.grab.height)
                .allowsHitTesting(false)
        }
    }

    // MARK: Storage Ring

    private var storageRing: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle.circle").foregroundStyle(.secondary)
            Text("Storage Ring").font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(0..<run.storageSlots, id: \.self) { index in
                let stored = run.storage.indices.contains(index) ? run.storage[index] : nil
                storageSlot(stored)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .background(Theme.panel.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
        .reportFrame("storage")
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private func storageSlot(_ stored: PlacedItem?) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8)
        if let stored, let def = run.content.item(stored.itemID) {
            let isSelected: Bool = { if case .stored(let id) = selection { return id == stored.id } else { return false } }()
            let dragged: Bool = { if case .stored(let id) = drag?.source { return id == stored.id } else { return false } }()
            ZStack {
                shape.fill(Theme.color(def.element).opacity(0.8))
                ItemIcon(def: def).padding(5)
                Text(Theme.stars(def.tier)).font(.system(size: 8)).foregroundStyle(Theme.frame(max(2, def.tier)))
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .overlay(shape.stroke(isSelected ? .white : Theme.frame(def.tier), lineWidth: isSelected ? 3 : 1))
            .frame(width: 44, height: 44)
            .opacity(dragged ? 0.3 : 1)
            .contentShape(shape)
            .gesture(TapGesture(count: 2).onEnded { model.rotate(stored.id) }
                .exclusively(before: TapGesture().onEnded { toggle(.stored(stored.id)) }))
            .simultaneousGesture(DragGesture(minimumDistance: 8, coordinateSpace: .named(roundSpace))
                .onChanged { value in
                    if drag == nil {
                        startDrag(.stored(stored.id), def: def, rotation: stored.rotation, location: value.location)
                    } else {
                        drag?.location = value.location
                    }
                }
                .onEnded { endDrag(at: $0.location) })
        } else {
            shape.strokeBorder(Color.white.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [4]))
                .frame(width: 44, height: 44)
        }
    }

    // MARK: Info card

    private func toggle(_ target: Detail) {
        if selection?.id == target.id { selection = nil } else { selection = target }
        selectedCell = nil
        Haptics.light()
    }

    /// The selected Item, wherever it is, or nil if it has gone (sold, Refined away).
    private var selected: (detail: Detail, def: ItemDefinition, tier: Int)? {
        switch selection {
        case .placed(let id):
            guard let item = run.state.backpack.item(id), let def = run.content.item(item.itemID) else { return nil }
            return (.placed(id), def, def.tier)
        case .stored(let id):
            guard let item = run.storage.first(where: { $0.id == id }), let def = run.content.item(item.itemID) else { return nil }
            return (.stored(id), def, def.tier)
        case .offer(let slot):
            guard let offer = run.state.shop[safe: slot] ?? nil, let def = run.content.item(offer.itemID) else { return nil }
            return (.offer(slot), def, def.tier)
        case nil:
            return nil
        }
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !run.state.backpack.isLegal && selected != nil {
                Label("Items in red overlap or sit on locked cells. Move them to fight.", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.bold()).foregroundStyle(.red)
            }
            infoContent
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .topLeading)
        .background(Theme.panel.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private var infoContent: some View {
        Group {
            if let cell = selectedCell, run.buyableCells.contains(cell) {
                HStack(spacing: 10) {
                    Image(systemName: "square.dashed").font(.title2).foregroundStyle(Theme.stone)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Locked cell").font(.subheadline.bold())
                        Text("Yours for the rest of the Run. Next one +\(run.content.balance.cellPriceStep ?? 2).")
                            .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Button {
                        model.buyCell(cell)
                        selectedCell = nil
                    } label: {
                        Label("Buy \(run.cellPrice)", systemImage: "diamond.fill").font(.subheadline.bold())
                            .fixedSize()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.stone.opacity(0.35)))
                    .fixedSize()
                    .disabled(run.state.spiritStones < run.cellPrice)
                }
            } else if let (detail, def, tier) = selected {
                HStack(alignment: .top, spacing: 10) {
                    ItemIcon(def: def).frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(def.name).font(.subheadline.bold()).lineLimit(1)
                            Text(Theme.stars(tier)).font(.caption).foregroundStyle(Theme.frame(max(2, tier)))
                        }
                        Text(summary(detail, def: def, tier: tier))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(3)
                    }
                    Spacer(minLength: 0)
                    Button { self.detail = detail } label: { Image(systemName: "info.circle").font(.title3) }
                }
            } else {
                HStack {
                    Image(systemName: run.state.backpack.isLegal ? "hand.tap" : "exclamationmark.triangle.fill")
                        .foregroundStyle(run.state.backpack.isLegal ? Color.secondary : Color.red)
                    Text(run.state.backpack.isLegal
                         ? "Tap for details · Double-tap to rotate · Drag to move, buy or sell"
                         : "Items in red overlap or sit on locked cells. Move them to fight.")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    /// One short line for the info card: the Item's current numbers if it is in the
    /// Backpack, else its first rule.
    private func summary(_ detail: Detail, def: ItemDefinition, tier: Int) -> String {
        let kind = "\(def.element.rawValue.capitalized) \(def.type.rawValue.capitalized)"
        switch detail {
        case .placed(let id):
            if let resolved = run.analysis.item(id) { return kind + " · " + Describe.current(resolved) }
        case .stored:
            return kind + " · In the Storage Ring: no effect in battle."
        case .offer(let slot):
            let price = run.state.shop[safe: slot]??.price ?? 0
            return kind + " · \(price) Spirit Stones. Drag onto the Backpack to buy."
        }
        return kind + " · " + (Describe.rules(for: def, content: run.content).first ?? "")
    }

    // MARK: Header and buttons

    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                Button { model.leaveRun() } label: { Image(systemName: "house.fill") }
                if run.isEndless {
                    Text("Endless · Round \(run.state.round)").font(.headline).foregroundStyle(.purple)
                } else {
                    Text("Round \(run.state.round) / \(run.content.balance.rounds)").font(.headline)
                }
                Spacer()
                Label("\(run.state.spiritStones)", systemImage: "diamond.fill")
                    .font(.headline).foregroundStyle(Theme.stone)
                Button { showHelp = true } label: { Image(systemName: "questionmark.circle") }
            }
            if let region = run.region {
                HStack(spacing: 4) {
                    Text(region.name).font(.caption.bold())
                    Text("· \(region.favoredElement.rawValue.capitalized) Items more common")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                }
            }
            HStack {
                Image(systemName: "heart.fill").foregroundStyle(.red)
                HealthBar(value: run.state.health, max: run.maxHealth, color: .red)
                Text("\(run.state.health)/\(run.maxHealth)").font(.caption.monospacedDigit())
            }
            nextEnemy
            if run.path?.gridRule == .patterns { patternStrip }
        }
        .padding(.horizontal)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button {
                model.reroll()
            } label: {
                Label(run.rerollCost == 0 ? "Reroll (free)" : "Reroll (\(run.rerollCost))", systemImage: "arrow.triangle.2.circlepath")
            }
            .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
            .disabled(!run.canReroll)
            .opacity(run.canReroll ? 1 : 0.45)
            if run.canCashOut {
                Button { model.cashOut() } label: { Label("Cash Out", systemImage: "flag.checkered") }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
            }
            if run.isEncounterRound {
                // A Fortuitous Encounter replaces this Round's battle (GDD 14k).
                Button {
                    selection = nil
                    model.enterEncounter()
                } label: {
                    Label("Go on", systemImage: "sparkles")
                }
                .buttonStyle(PrimaryButtonStyle(color: .purple))
                .disabled(!run.canEnterEncounter)
                .opacity(run.canEnterEncounter ? 1 : 0.4)
            } else {
                Button {
                    selection = nil
                    model.fight()
                } label: {
                    Label(run.isBossRound ? "Fight Boss" : "Fight", systemImage: "figure.fencing")
                }
                .buttonStyle(PrimaryButtonStyle(color: run.isBossRound ? .red : .orange))
                .disabled(!run.canFight)
                .opacity(run.canFight ? 1 : 0.4)
            }
        }
        .padding(.horizontal)
    }

    /// Formation Path: which Flag patterns the Backpack forms right now.
    private var patternStrip: some View {
        let active = Set(run.analysis.patterns.active)
        return HStack(spacing: 8) {
            ForEach(run.content.patterns) { pattern in
                let on = active.contains(pattern.kind)
                Label(pattern.name, systemImage: on ? "checkmark.seal.fill" : "seal")
                    .font(.caption.bold())
                    .foregroundStyle(on ? Theme.accent : .secondary)
            }
            Spacer()
        }
    }

    @ViewBuilder
    private var nextEnemy: some View {
        if let encounter = run.upcomingEncounter {
            HStack {
                Text("Next").font(.caption.bold())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.purple, in: Capsule())
                Image(systemName: EncounterView.symbol(encounter.kind)).foregroundStyle(.purple)
                Text("Fortuitous Encounter: \(encounter.name)").font(.subheadline)
                Spacer()
            }
        } else {
            nextEnemies
        }
    }

    private var nextEnemies: some View {
        let enemies = run.state.upcomingEnemies.compactMap(run.content.enemy)
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(run.isBossRound ? "BOSS" : "Next").font(.caption.bold())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(run.isBossRound ? Color.red : Theme.panel, in: Capsule())
                Text(enemies.map(\.name).joined(separator: " + ")).font(.subheadline)
                Spacer()
            }
            if let mechanic = enemies.first(where: { $0.mechanic != nil })?.mechanic {
                Text(mechanic).font(.caption).foregroundStyle(.orange)
            }
        }
    }

    // MARK: Shop

    private var shop: some View {
        HStack(spacing: 6) {
            ForEach(run.state.shop.indices, id: \.self) { slot in
                if let offer = run.state.shop[slot], let def = run.content.item(offer.itemID) {
                    // Buying it would give the player both ingredients of a Recipe.
                    let recipes = run.recipesCompleted(byBuying: offer.itemID)
                    let resonance: Bool? = recipes.isEmpty ? nil : recipes.contains(where: model.meta.isDiscovered(recipe:))
                    let rotation = offerRotation[slot] ?? 0
                    let isSelected: Bool = { if case .offer(let s) = selection { return s == slot } else { return false } }()
                    let dragged: Bool = { if case .offer(let s) = drag?.source { return s == slot } else { return false } }()
                    ShopCard(def: def, offer: offer, resonance: resonance, affordable: offer.price <= run.state.spiritStones,
                             rotation: rotation, selected: isSelected)
                        .opacity(dragged ? 0.4 : 1)
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                        .gesture(TapGesture(count: 2).onEnded { rotateOffer(slot) }
                            .exclusively(before: TapGesture().onEnded { toggle(.offer(slot)) }))
                        .simultaneousGesture(DragGesture(minimumDistance: 8, coordinateSpace: .named(roundSpace))
                            .onChanged { value in
                                if drag == nil {
                                    startDrag(.offer(slot), def: def, rotation: rotation, location: value.location)
                                } else {
                                    drag?.location = value.location
                                }
                            }
                            .onEnded { endDrag(at: $0.location) })
                        .overlay(alignment: .topLeading) {
                            // One tap Seals or unseals the offer (GDD 14j).
                            Button { model.toggleSeal(slot: slot) } label: {
                                Group {
                                    if offer.isSealed && PixelArt.has(SpriteSheet.sealSpriteID) {
                                        PixelSprite(id: SpriteSheet.sealSpriteID).frame(width: 20, height: 20)
                                    } else {
                                        Image(systemName: offer.isSealed ? "seal.fill" : "seal")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(offer.isSealed ? Color.red : Color.white.opacity(0.7))
                                    }
                                }
                                .frame(width: 30, height: 30)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(offer.isSealed ? "Unseal \(def.name)" : "Seal \(def.name)")
                        }
                } else {
                    RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04))
                        .overlay(Text("Sold").font(.caption2).foregroundStyle(.secondary))
                        .frame(height: 104)
                }
            }
        }
        .reportFrame("shop")
        .padding(.horizontal, 8)
    }

    private func rotateOffer(_ slot: Int) {
        offerRotation[slot] = ((offerRotation[slot] ?? 0) + 1) % 4
        model.rotatedOffer()
    }
}

struct ShopCard: View {
    let def: ItemDefinition
    let offer: ShopOffer
    /// Nil if buying it completes no Recipe's pair; else whether that Recipe is discovered.
    let resonance: Bool?
    let affordable: Bool
    var rotation = 0
    var selected = false

    var body: some View {
        VStack(spacing: 3) {
            ItemIcon(def: def, quarterTurns: rotation).font(.caption2).frame(height: 26)
            Text(def.name).font(.system(size: 10, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
            FootprintPreview(cells: Footprint.rotate(def.footprint, quarterTurns: rotation), color: Theme.color(def.element))
            Text(Theme.stars(def.tier)).font(.caption2).foregroundStyle(Theme.frame(max(2, def.tier)))
            Label("\(offer.price)", systemImage: "diamond.fill").font(.caption.bold()).foregroundStyle(Theme.stone)
        }
        .foregroundStyle(.white)
        .padding(4)
        .frame(maxWidth: .infinity, minHeight: 104)
        .background(Theme.color(def.element).opacity(affordable ? 0.75 : 0.3), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(selected ? .white : offer.isSealed ? Color.red.opacity(0.85) : .clear, lineWidth: 2))
        .overlay(alignment: .topTrailing) {
            if let known = resonance {
                Text(known ? "Recipe!" : "?").font(.system(size: 9, weight: .heavy))
                    .padding(3).background(Color.yellow, in: Capsule()).foregroundStyle(.black)
                    .offset(x: 4, y: -6)
            }
        }
    }
}

/// An Item's footprint as a small grid, so its size and shape show before buying.
struct FootprintPreview: View {
    let cells: [Cell]
    let color: Color
    var cell: CGFloat = 7

    var body: some View {
        let columns = (cells.map(\.column).max() ?? 0) + 1, rows = (cells.map(\.row).max() ?? 0) + 1
        ZStack(alignment: .topLeading) {
            ForEach(cells, id: \.self) { c in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color.white.opacity(0.9))
                    .frame(width: cell - 1.5, height: cell - 1.5)
                    .offset(x: CGFloat(c.column) * cell, y: CGFloat(c.row) * cell)
            }
        }
        .frame(width: CGFloat(columns) * cell, height: CGFloat(rows) * cell, alignment: .topLeading)
        .frame(height: 2 * cell)
        .accessibilityLabel("\(cells.count) cells")
    }
}

struct ItemDetailView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let detail: RoundView.Detail
    let dismiss: () -> Void

    var body: some View {
        let info = resolve()
        VStack(alignment: .leading, spacing: 10) {
            if let (def, tier) = info.item {
                HStack {
                    ItemIcon(def: def).frame(width: 40, height: 40)
                    Image(systemName: Theme.symbol(def.element)).foregroundStyle(Theme.color(def.element))
                    Text(def.name).font(.title2.bold())
                    Text(Theme.stars(tier)).foregroundStyle(Theme.frame(max(2, tier)))
                }
                Text("\(ContentLibrary.tierName(def.tier)) · \(def.element.rawValue.capitalized) · \(def.type.rawValue.capitalized)")
                    .font(.subheadline).foregroundStyle(.secondary)
                Text(def.flavor).italic().foregroundStyle(.secondary)
                ForEach(Describe.rules(for: def, content: run.content), id: \.self) { line in
                    Text("• " + line)
                }
                if let resolved = info.resolved {
                    Text(Describe.current(resolved)).font(.callout.bold()).foregroundStyle(.orange)
                }
                ForEach(recipeLines(def), id: \.self) { line in
                    Label(line, systemImage: "sparkles").font(.callout).foregroundStyle(.yellow)
                }
                Spacer()
                switch detail {
                case .placed(let id), .stored(let id):
                    Button("Sell for \(run.sellValue(of: id)) Spirit Stones") { model.sell(id); dismiss() }
                        .buttonStyle(PrimaryButtonStyle(color: .red.opacity(0.8)))
                case .offer(let slot):
                    if let offer = run.state.shop[safe: slot] ?? nil {
                        Text("\(offer.price) Spirit Stones. Drag it onto your Backpack or Storage Ring to buy.")
                            .font(.callout).foregroundStyle(.secondary)
                        Text(offer.isSealed ? "Sealed: it stays in the shop through rerolls and new Rounds."
                                            : "Seal it to keep it through rerolls and new Rounds.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button(offer.isSealed ? "Unseal" : "Seal") { model.toggleSeal(slot: slot) }
                            .buttonStyle(PrimaryButtonStyle(color: offer.isSealed ? Theme.panel : Color.red.opacity(0.7)))
                    }
                }
            }
        }
        .padding(20)
        .presentationBackground(Theme.panel)
    }

    /// Known Recipes for this Item, and a nudge when an undiscovered partner is owned.
    private func recipeLines(_ def: ItemDefinition) -> [String] {
        let content = run.content
        var lines: [String] = []
        if let recipe = content.recipe(making: def.id) {
            let names = recipe.ingredients.compactMap { content.item($0)?.name }.joined(separator: " + ")
            lines.append("Evolved from \(names).")
        }
        let owned = Set((run.state.backpack.items + run.storage).map(\.itemID))
        for recipe in content.recipes(using: def.id) {
            // The other ingredient: for a Recipe that takes two copies, the same Item.
            guard let partnerID = recipe.ingredients.first(where: { $0 != def.id }) ?? recipe.ingredients.first,
                  let partner = content.item(partnerID), let result = content.item(recipe.result) else { continue }
            if model.meta.isDiscovered(recipe: recipe.id) {
                lines.append("Place next to \(partner.name) to craft \(result.name).")
            } else if owned.contains(partnerID) {
                lines.append("Something you own resonates with this Item. Try placing them side by side.")
            }
        }
        return lines
    }

    private func resolve() -> (item: (ItemDefinition, Int)?, resolved: ResolvedItem?) {
        switch detail {
        case .placed(let id):
            guard let placed = run.state.backpack.item(id), let def = run.content.item(placed.itemID) else { return (nil, nil) }
            return ((def, def.tier), run.analysis.item(id))
        case .stored(let id):
            guard let stored = run.storage.first(where: { $0.id == id }), let def = run.content.item(stored.itemID) else { return (nil, nil) }
            return ((def, def.tier), nil)
        case .offer(let slot):
            guard run.state.shop.indices.contains(slot), let offer = run.state.shop[slot],
                  let def = run.content.item(offer.itemID) else { return (nil, nil) }
            return ((def, def.tier), nil)
        }
    }
}

struct HelpView: View {
    let run: Run

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("How to play").font(.title2.bold())
                Text("Drag Items from the shop onto your Backpack, arrange them, then Fight. Tap an Item to see what it affects; double-tap to rotate. Items can overlap while you arrange, but the fight only starts once nothing overlaps or sits on a locked cell.")
                Text("The Storage Ring holds a few Items you own but are not using. They take no space, do nothing in battle and take part in no Recipe. Drag an Item off the Backpack to store it, and onto the shop to sell it.")
                Text("Your Cultivator fights on their own: every Item fires when its cooldown completes.")
                Text("Locked cells with a \u{201C}+\u{201D} on the top and bottom rows can be bought: tap one to see its price. Each costs \(run.content.balance.cellPriceStep ?? 2) Spirit Stones more than the last. Breakthroughs unlock the side columns.")
                Text("Every Item has a fixed Tier, from 1 star (Mortal) to 6 (Immortal). Refinement is by Recipe: some pairs of Items, sometimes two copies of one, Refine into an Evolved Item one Tier higher when placed side by side. Evolved Items can be ingredients too. A \u{201C}?\u{201D} marks Items whose partner you own.")
                if let path = run.path {
                    Text("\(path.name) Path").font(.headline)
                    Text(path.rule)
                    if path.gridRule == .patterns {
                        ForEach(run.content.patterns) { Text("• \($0.name): \($0.text)") }
                    }
                    Text("\(path.boostedType.rawValue.capitalized) Items gain +\(Int(run.content.balance.pathTypePowerPercent))% power.")
                }
                if let region = run.region {
                    Text(region.name).font(.headline)
                    Text(region.flavor)
                    Text("\(region.favoredElement.rawValue.capitalized) Items show up \(String(format: "%g", run.content.balance.regionFavoredWeight ?? 1))x as often in the shop here. Each Region is \(run.content.roundsPerRegion) Rounds: four fights, one Fortuitous Encounter in place of a battle, then the Region's Boss. Beating a Boss opens the Treasure Pavilion, a one-time shop of Evolved Items.")
                }
                Text("Elements").font(.headline)
                Text("An Item next to an Element that counters it gets only half its bonuses. Wood > Earth > Water > Fire > Metal > Wood. Lightning is neutral.")
                if !run.boons.isEmpty {
                    Text("Your Boons").font(.headline)
                    ForEach(run.boons) { boon in Text("• \(boon.name): \(boon.text)") }
                }
                Text("Run seed: \(String(run.state.seed))").font(.caption).foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .presentationBackground(Theme.panel)
    }
}
