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
/// bottom (GDD section 11). Tap selects, hold opens details, double-tap rotates, drag moves, buys, stores or sells.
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

    /// The Item info overlay's back trail; empty while it is closed (GDD 14k).
    @State private var trail: [CodexPage] = []
    @State private var selection: Detail?
    /// When a hold last opened the overlay, so the tap that ends the same touch is ignored.
    @State private var lastHold = Date.distantPast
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
            TutorialBanner()
            backpack
            storageRing
            infoCard
            shop
            buttons
        }
        .padding(.vertical, 8)
        .overlay { if overlayOpen { overlayDim } }
        .overlay(alignment: .topLeading) { if overlayOpen { itemOverlay } }
        .overlay(alignment: .topLeading) { ghost }
        .coordinateSpace(name: roundSpace)
        .onPreferenceChange(GridFrameKey.self) { grid = $0 }
        .onPreferenceChange(RegionFramesKey.self) { regions = $0 }
        .onChange(of: run.offers) { offerRotation = [:] }
        .onChange(of: run.isPavilionOpen) {
            // The strip now holds other Items, so a selected offer is not selected any more.
            if case .offer = selection { selection = nil; trail = [] }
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
            onHold: { open(.placed($0)) },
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
            Image(systemName: "circle.circle").foregroundStyle(.secondary).accessibilityHidden(true)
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
            .simultaneousGesture(holdGesture { open(.stored(stored.id)) })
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

    /// A tap selects an Item (its reach highlight and info card); tapping it again deselects
    /// it. The full info overlay opens on a hold or from the card's "i" (GDD 14n).
    private func toggle(_ target: Detail) {
        // The tap that ends a hold is not a second selection.
        guard Date().timeIntervalSince(lastHold) > 0.6 else { return }
        if selection?.id == target.id {
            selection = nil
            trail = []
        } else {
            selection = target
            trail = []
        }
        selectedCell = nil
        Haptics.light()
    }

    /// A hold selects the Item and opens its info overlay (GDD 14n).
    private func open(_ target: Detail) {
        lastHold = Date()
        selection = target
        selectedCell = nil
        trail = selected.map { [.item($0.def.id)] } ?? []
        Haptics.medium()
    }

    // MARK: Item info overlay

    private var overlayOpen: Bool { !trail.isEmpty && selected != nil }

    /// Tapping outside the overlay closes it.
    private var overlayDim: some View {
        Color.black.opacity(0.35)
            .contentShape(Rectangle())
            .onTapGesture { trail = [] }
    }

    @ViewBuilder
    private var itemOverlay: some View {
        if let (detail, _, _) = selected {
            // Over the Backpack and the Storage Ring, the full width of the screen.
            ItemOverlay(run: run, root: detail, trail: $trail)
                .frame(maxWidth: .infinity)
                .frame(height: max(grid.height + 110, 420))
                .padding(.horizontal, 8)
                .offset(y: grid.minY - 12)
        }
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
            guard let offer = run.offers[safe: slot] ?? nil, let def = run.content.item(offer.itemID) else { return nil }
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
                        Text(Describe.cellOffer(run))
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
                    .disabled(!run.canAffordCell)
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
                    if case .offer(let slot) = detail, !run.isPavilionOpen, let offer = run.offers[safe: slot] ?? nil {
                        // Seal or unseal the selected offer (GDD 14s).
                        Button { model.toggleSeal(slot: slot) } label: {
                            Group {
                                if offer.isSealed && PixelArt.has(SpriteSheet.sealSpriteID) {
                                    PixelSprite(id: SpriteSheet.sealSpriteID).frame(width: 22, height: 22)
                                } else {
                                    Image(systemName: offer.isSealed ? "seal.fill" : "seal").font(.title3)
                                        .foregroundStyle(offer.isSealed ? AnyShapeStyle(Color.red) : AnyShapeStyle(.tint))
                                }
                            }
                            .frame(width: 28, height: 28)
                            .contentShape(Rectangle())
                        }
                        .accessibilityLabel(offer.isSealed ? "Unseal \(def.name)" : "Seal \(def.name)")
                    }
                    Button { trail = [.item(def.id)] } label: { Image(systemName: "info.circle").font(.title3) }
                        .accessibilityLabel("Details for \(def.name)")
                }
            } else {
                HStack {
                    Image(systemName: run.state.backpack.isLegal ? "hand.tap" : "exclamationmark.triangle.fill")
                        .foregroundStyle(run.state.backpack.isLegal ? Color.secondary : Color.red)
                    Text(run.state.backpack.isLegal
                         ? "Tap to select · Hold for details · Double-tap to rotate · Drag to move, buy or sell"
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
        case .offer:
            break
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
                Button { model.showRegionMap() } label: { Image(systemName: "map") }
                    .accessibilityLabel("Region Map")
                Button { showHelp = true } label: { Image(systemName: "questionmark.circle") }
                    .accessibilityLabel("How to play")
            }
            if let region = run.region {
                HStack(spacing: 4) {
                    // One line, shrinking a little for long names: Cultivator, Region, favored Element.
                    (Text(run.cultivator.map { "\($0.name) · " } ?? "").bold().foregroundColor(Theme.accent)
                     + Text(region.name).bold()
                     + Text(" · \(region.favoredElement.rawValue.capitalized) Items more common").foregroundColor(.secondary))
                        .font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
            }
            HStack {
                Image(systemName: "heart.fill").foregroundStyle(.red).accessibilityHidden(true)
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
            if run.isPavilionOpen {
                Button {
                    if case .offer = selection { selection = nil; trail = [] }
                    model.passPavilion()
                } label: {
                    Label("Pass", systemImage: "arrow.uturn.right")
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
            } else {
            Button {
                // A redrawn offer is a new Item, so it is not selected (GDD 14n).
                if case .offer(let slot) = selection, run.offers[safe: slot]??.isSealed != true {
                    selection = nil
                    trail = []
                }
                model.reroll()
            } label: {
                Label(run.rerollCost == 0 ? "Reroll (free)" : "Reroll (\(run.rerollCost))", systemImage: "arrow.triangle.2.circlepath")
            }
            .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
            .disabled(!run.canReroll)
            .opacity(run.canReroll ? 1 : 0.45)
            }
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

    /// Formation Sect: which Flag patterns the Backpack forms right now.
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

    @ViewBuilder
    private var nextEnemies: some View {
        if let id = run.state.upcomingRival {
            nextRival(id)
        } else {
            nextFight
        }
    }

    /// A Rival of the player's own Sect (GDD 14z, M43).
    private func nextRival(_ id: String) -> some View {
        let cultivator = run.content.cultivator(id)
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("RIVAL").font(.caption.bold())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.orange, in: Capsule())
                Text(cultivator?.name ?? "Rival").font(.subheadline)
                Spacer()
            }
            Label("Another Cultivator of your Sect, with a real Backpack under your rules. You see it after the battle.",
                  systemImage: "person.2.fill")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let innate = cultivator?.innate {
                Label("\(innate.name): \(innate.text)", systemImage: "sparkle")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if !model.meta.hasBeaten(rival: id), let insight = run.content.balance.rivalInsight, insight > 0 {
                Label("First win: +\(insight) Insight", systemImage: "sparkles")
                    .font(.caption).foregroundStyle(.yellow)
            }
        }
    }

    private var nextFight: some View {
        let enemies = run.state.upcomingEnemies.compactMap(run.content.enemy)
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(run.isBossRound ? "BOSS" : "Next").font(.caption.bold())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(run.isBossRound ? Color.red : Theme.panel, in: Capsule())
                Text(enemies.map(\.name).joined(separator: " + ")).font(.subheadline)
                Spacer()
            }
            // Hints about the fight, generated in GameCore (GDD 14p). A Boss's tip names its mechanic.
            ForEach(Tips.forEncounter(enemies), id: \.self) { tip in
                Label(tip, systemImage: "lightbulb.fill")
                    .font(.caption)
                    .foregroundStyle(run.isBossRound ? .orange : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Shop

    private var shop: some View {
        VStack(spacing: 4) {
            if run.isPavilionOpen {
                // The Treasure Pavilion fills the shop: one Evolved Item, or Pass (GDD 14n).
                HStack(spacing: 6) {
                    Image(systemName: "building.columns.fill").foregroundStyle(.yellow)
                    Text("Treasure Pavilion").font(.caption.bold()).foregroundStyle(.yellow)
                    Text("· buy one Evolved Item, or Pass").font(.caption).foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
            }
            shopStrip
        }
    }

    private var shopStrip: some View {
        HStack(spacing: 6) {
            ForEach(run.offers.indices, id: \.self) { slot in
                if let offer = run.offers[slot], let def = run.content.item(offer.itemID) {
                    // Buying it would give the player both ingredients of a Recipe.
                    let recipes = run.recipesCompleted(byBuying: offer.itemID)
                    let resonance: Bool? = recipes.isEmpty ? nil : recipes.contains(where: model.meta.isDiscovered(recipe:))
                    let rotation = offerRotation[slot] ?? 0
                    let isSelected: Bool = { if case .offer(let s) = selection { return s == slot } else { return false } }()
                    let dragged: Bool = { if case .offer(let s) = drag?.source { return s == slot } else { return false } }()
                    ShopCard(def: def, offer: offer, resonance: resonance, affordable: run.canAfford(slot: slot),
                             rotation: rotation, selected: isSelected)
                        .opacity(dragged ? 0.4 : 1)
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                        .gesture(TapGesture(count: 2).onEnded { rotateOffer(slot) }
                            .exclusively(before: TapGesture().onEnded { toggle(.offer(slot)) }))
                        .simultaneousGesture(holdGesture { open(.offer(slot)) })
                        .simultaneousGesture(DragGesture(minimumDistance: 8, coordinateSpace: .named(roundSpace))
                            .onChanged { value in
                                if drag == nil {
                                    startDrag(.offer(slot), def: def, rotation: rotation, location: value.location)
                                } else {
                                    drag?.location = value.location
                                }
                            }
                            .onEnded { endDrag(at: $0.location) })
                        .overlay {
                            if run.isPavilionOpen { RoundedRectangle(cornerRadius: 10).stroke(Color.yellow, lineWidth: 2) }
                        }
                        .overlay(alignment: .topLeading) {
                          // A Sealed offer shows its talisman; Sealing is on the info card (GDD 14s).
                          if offer.isSealed && !run.isPavilionOpen {
                            Group {
                                if PixelArt.has(SpriteSheet.sealSpriteID) {
                                    PixelSprite(id: SpriteSheet.sealSpriteID).frame(width: 20, height: 20)
                                } else {
                                    Image(systemName: "seal.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.red)
                                }
                            }
                            .padding(5)
                            .allowsHitTesting(false)
                            .accessibilityLabel("Sealed")
                          }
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
        .accessibilityLabel(cells.count == 1 ? "1 cell" : "\(cells.count) cells")
    }
}

struct HelpView: View {
    let run: Run

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("How to play").font(.title2.bold())
                Text("Drag Items from the shop onto your Backpack, arrange them, then Fight. Tap an Item to see what it affects, hold it for its full details, and double-tap to rotate. Items can overlap while you arrange, but the fight only starts once nothing overlaps or sits on a locked cell.")
                Text("The Storage Ring holds a few Items you own but are not using. They take no space, do nothing in battle and take part in no Recipe. Drag an Item off the Backpack to store it, and onto the shop to sell it.")
                Text("Your Cultivator fights on their own: every Item fires when its cooldown completes.")
                Text("Item numbers grow from your Cultivator's stats: Qi \(Int(run.content.balance.qi)) for damage, Defense \(Int(run.content.balance.defense)) for shields and maximum health for heals. \u{201C}12 damage (1.2x Qi)\u{201D} means 1.2 times your Qi.")
                Text("Locked cells with a \u{201C}+\u{201D} next to your Backpack can be bought: tap one to see its price. \(Describe.cellPricing(run)) Breakthroughs unlock the side columns, and each corner goes on sale once its side column is open.")
                Text("Every Item has a fixed Tier, from 1 star (Mortal) to 6 (Immortal). Refinement is by Recipe: a Vessel and a Reagent (sometimes two copies of one Item) placed side by side Refine into an Evolved Item one or two Tiers higher. It takes the Vessel's place, and the Reagent is used up, freeing its cells. Evolved Items can be Vessels and Reagents too. A \u{201C}?\u{201D} marks Items whose partner you own.")
                if let path = run.path {
                    Text("\(run.cultivator.map { "\($0.name), " } ?? "")\(path.name) Sect").font(.headline)
                    Text(path.rule)
                    if path.gridRule == .patterns {
                        ForEach(run.content.patterns) { Text("• \($0.name): \($0.text)") }
                    }
                    if run.content.typePowerPercent(path) > 0 {
                        Text("\(path.boostedType.rawValue.capitalized) Items gain +\(Int(run.content.typePowerPercent(path)))% power.")
                    }
                }
                if let region = run.region {
                    Text(region.name).font(.headline)
                    Text(region.flavor)
                    Text("\(region.favoredElement.rawValue.capitalized) Items show up \(String(format: "%g", run.content.balance.regionFavoredWeight ?? 1))x as often in the shop here. \(Describe.regionShape(run.content)) Beating a Boss opens the Treasure Pavilion, a one-time shop of Evolved Items.")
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
