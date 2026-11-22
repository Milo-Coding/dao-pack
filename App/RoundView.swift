import GameCore
import SwiftUI

/// The Round screen: stats on top, Backpack in the middle, shop at the bottom (GDD section 11).
struct RoundView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    enum Detail: Identifiable {
        case placed(Int)
        case offer(Int)
        var id: String {
            switch self {
            case .placed(let id): return "p\(id)"
            case .offer(let slot): return "o\(slot)"
            }
        }
    }
    @State private var detail: Detail?
    @State private var showHelp = false

    var body: some View {
        VStack(spacing: 10) {
            header
            if let tip = model.tutorialTip { TutorialBanner(tip: tip) }
            BackpackView(backpack: run.state.backpack, content: run.content, interactive: true,
                         hinted: hints,
                         onMove: { model.move($0, to: $1) },
                         onRotate: { model.rotate($0) },
                         onDetails: { detail = .placed($0) })
                .padding(.horizontal, 8)
            Text("Drag to move · Tap to rotate · Hold for details")
                .font(.caption2).foregroundStyle(.secondary)
            shop
            HStack(spacing: 10) {
                Button {
                    model.reroll()
                } label: {
                    Label(run.rerollCost == 0 ? "Reroll (free)" : "Reroll (\(run.rerollCost))", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                if run.canCashOut {
                    Button { model.cashOut() } label: { Label("Cash Out", systemImage: "flag.checkered") }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                }
                Button {
                    model.fight()
                } label: {
                    Label(run.isBossRound ? "Fight Boss" : "Fight", systemImage: "figure.fencing")
                }
                .buttonStyle(PrimaryButtonStyle(color: run.isBossRound ? .red : .orange))
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .sheet(item: $detail) { detail in
            ItemDetailView(run: run, detail: detail) { self.detail = nil }
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showHelp) { HelpView(run: run).presentationDetents([.large]) }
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

    private var nextEnemy: some View {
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

    private var shop: some View {
        HStack(spacing: 6) {
            ForEach(run.state.shop.indices, id: \.self) { slot in
                if let offer = run.state.shop[slot], let def = run.content.item(offer.itemID) {
                    let owned = run.state.backpack.items.filter { $0.itemID == offer.itemID && $0.tier == offer.tier }.count
                    ShopCard(def: def, offer: offer, owned: owned, affordable: offer.price <= run.state.spiritStones)
                        .onTapGesture { model.buy(slot: slot) }
                        .onLongPressGesture(minimumDuration: 0.4) { detail = .offer(slot) }
                } else {
                    RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04))
                        .overlay(Text("Sold").font(.caption2).foregroundStyle(.secondary))
                        .frame(height: 96)
                }
            }
        }
        .padding(.horizontal, 8)
    }
}

struct ShopCard: View {
    let def: ItemDefinition
    let offer: ShopOffer
    let owned: Int
    let affordable: Bool

    var body: some View {
        VStack(spacing: 3) {
            ItemIcon(def: def).font(.caption2).frame(height: 30)
            Text(def.name).font(.system(size: 11, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
            Text(Theme.stars(offer.tier)).font(.caption2).foregroundStyle(Theme.frame(max(2, offer.tier)))
            Label("\(offer.price)", systemImage: "diamond.fill").font(.caption.bold()).foregroundStyle(Theme.stone)
        }
        .foregroundStyle(.white)
        .padding(4)
        .frame(maxWidth: .infinity, minHeight: 96)
        .background(Theme.color(def.element).opacity(affordable ? 0.75 : 0.3), in: RoundedRectangle(cornerRadius: 10))
        .overlay(alignment: .topTrailing) {
            if owned >= 2 && offer.tier < ContentLibrary.maxTier {
                Text("Refine!").font(.system(size: 9, weight: .heavy))
                    .padding(3).background(Color.yellow, in: Capsule()).foregroundStyle(.black)
                    .offset(x: 4, y: -6)
            } else if owned == 1 {
                Text("1/3").font(.system(size: 9, weight: .bold))
                    .padding(3).background(Color.white.opacity(0.85), in: Capsule()).foregroundStyle(.black)
                    .offset(x: 4, y: -6)
            }
        }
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
                Text("\(def.element.rawValue.capitalized) · \(def.type.rawValue.capitalized)")
                    .font(.subheadline).foregroundStyle(.secondary)
                Text(def.flavor).italic().foregroundStyle(.secondary)
                ForEach(Describe.rules(for: def, tier: tier, content: run.content), id: \.self) { line in
                    Text("• " + line)
                }
                if let resolved = info.resolved {
                    Text(Describe.current(resolved)).font(.callout.bold()).foregroundStyle(.orange)
                }
                ForEach(recipeLines(def), id: \.self) { line in
                    Label(line, systemImage: "sparkles").font(.callout).foregroundStyle(.yellow)
                }
                Spacer()
                if case .placed(let id) = detail {
                    Button("Sell for \(run.sellValue(of: id)) Spirit Stones") { model.sell(id); dismiss() }
                        .buttonStyle(PrimaryButtonStyle(color: .red.opacity(0.8)))
                } else if case .offer(let slot) = detail, let offer = run.state.shop[slot] {
                    Button("Buy for \(offer.price) Spirit Stones") { model.buy(slot: slot); dismiss() }
                        .buttonStyle(PrimaryButtonStyle())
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
        let owned = Set(run.state.backpack.items.map(\.itemID))
        for recipe in content.recipes(using: def.id) {
            guard let partnerID = recipe.ingredients.first(where: { $0 != def.id }),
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
            return ((def, placed.tier), run.analysis.item(id))
        case .offer(let slot):
            guard run.state.shop.indices.contains(slot), let offer = run.state.shop[slot],
                  let def = run.content.item(offer.itemID) else { return (nil, nil) }
            return ((def, offer.tier), nil)
        }
    }
}

struct HelpView: View {
    let run: Run

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("How to play").font(.title2.bold())
                Text("Buy Items from the shop, arrange them in your Backpack, then Fight. Your Cultivator fights on their own: every Item fires when its cooldown completes.")
                Text("Three identical Items of the same Tier Refine into one of the next Tier.")
                Text("Recipes: some pairs of different Items Refine into an evolved Item when placed side by side. A \u{201C}?\u{201D} marks Items whose partner you own.")
                if let path = run.path {
                    Text("\(path.name) Path").font(.headline)
                    Text(path.rule)
                    if path.gridRule == .patterns {
                        ForEach(run.content.patterns) { Text("• \($0.name): \($0.text)") }
                    }
                    Text("\(path.boostedType.rawValue.capitalized) Items gain +\(Int(run.content.balance.pathTypePowerPercent))% power.")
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
