import GameCore
import SwiftUI

/// A page in the Item info overlay's back trail.
enum CodexPage: Hashable {
    /// An Item's info and its Recipe strip.
    case item(String)
    /// A silhouetted Evolved Item: only its own Recipe.
    case hidden(String)
}

/// The Item info overlay (GDD 14k, M15): opened by selecting an Item in the shop, the Backpack
/// or the Storage Ring, or an Item offered in a Fortuitous Encounter, drawn over the Backpack, and closed by tapping outside it. It shows the
/// Item's stats and the Recipes it belongs to; tapping an Item in a Recipe opens its info, with
/// a back trail.
struct ItemOverlay: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    /// The Item that was selected, for its live numbers and its Sell or Seal button. Nil in a
    /// Fortuitous Encounter, where the Item is not the player's yet.
    let root: RoundView.Detail?
    @Binding var trail: [CodexPage]

    private var codex: ItemCodex { ItemCodex(content: run.content, meta: model.meta) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if trail.count > 1 {
                    Button { trail.removeLast() } label: {
                        Label(backTitle, systemImage: "chevron.left").font(.subheadline.bold()).lineLimit(1)
                    }
                }
                Spacer()
                Button { trail = [] } label: {
                    Image(systemName: "xmark.circle.fill").font(.title2).foregroundStyle(.secondary)
                }
                .accessibilityLabel("Close")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    switch trail.last {
                    case .item(let id)?: itemPage(id)
                    case .hidden(let id)?: hiddenPage(id)
                    case nil: EmptyView()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.15)))
        .shadow(radius: 12)
    }

    private var backTitle: String {
        switch trail.dropLast().last {
        case .item(let id)?: return run.content.item(id)?.name ?? "Back"
        case .hidden?: return "???"
        case nil: return "Back"
        }
    }

    private var isRoot: Bool { trail.count == 1 }

    // MARK: Pages

    @ViewBuilder
    private func itemPage(_ id: String) -> some View {
        if let def = run.content.item(id) {
            HStack(alignment: .top, spacing: 10) {
                ItemIcon(def: def).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(def.name).font(.title3.bold())
                        Text(Theme.stars(def.tier)).font(.caption).foregroundStyle(Theme.frame(max(2, def.tier)))
                    }
                    Text("\(ContentLibrary.tierName(def.tier)) · \(def.element.rawValue.capitalized) · \(def.type.rawValue.capitalized)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Text(def.flavor).font(.caption).italic().foregroundStyle(.secondary)
            ForEach(Describe.rules(for: def, content: run.content), id: \.self) { Text("• " + $0).font(.subheadline) }
            if isRoot { rootDetails }
            Text("Recipes").font(.headline).padding(.top, 4)
            let strip = codex.strip(for: id)
            if !model.meta.isDiscovered(id) {
                Text("Buy or find this Item to see its Recipes.").font(.caption).foregroundStyle(.secondary)
            } else if strip.isEmpty {
                Text("No Recipe uses this Item.").font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(strip) { entry in recipeRow(entry) }
            }
        }
    }

    @ViewBuilder
    private func hiddenPage(_ id: String) -> some View {
        if let def = run.content.item(id) {
            HStack(spacing: 10) {
                ItemIcon(def: def).colorMultiply(.black).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("???").font(.title3.bold())
                    Text("An Evolved Item you have not crafted yet.").font(.caption).foregroundStyle(.secondary)
                }
            }
            if let entry = codex.recipe(making: id) { recipeRow(entry) }
        }
    }

    /// The selected Item's live numbers, and Sell or Seal.
    @ViewBuilder
    private var rootDetails: some View {
        switch root {
        case .placed(let instance)?:
            if let resolved = run.analysis.item(instance) {
                Text(Describe.current(resolved)).font(.callout.bold()).foregroundStyle(.orange)
            }
            sellButton(instance)
        case .stored(let instance)?:
            Text("In the Storage Ring: no effect in battle.").font(.callout).foregroundStyle(.secondary)
            sellButton(instance)
        case .offer(let slot)?:
            if !run.isPavilionOpen, let offer = run.offers[safe: slot] ?? nil {
                Button(offer.isSealed ? "Unseal" : "Seal: keep it through rerolls and new Rounds") {
                    model.toggleSeal(slot: slot)
                }
                .font(.caption.bold())
            }
        case nil: EmptyView()
        }
    }

    private func sellButton(_ instance: Int) -> some View {
        Button("Sell for \(run.sellValue(of: instance)) Spirit Stone\(run.sellValue(of: instance) == 1 ? "" : "s")") {
            model.sell(instance)
            trail = []
        }
        .font(.caption.bold())
        .foregroundStyle(.red)
    }

    // MARK: Recipe strip

    private func recipeRow(_ entry: ItemCodex.Entry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 4) {
                slot(entry.ingredients[0], role: "Vessel")
                Image(systemName: "plus").font(.subheadline.bold()).padding(.top, 18)
                slot(entry.ingredients[1], role: "Reagent")
                Image(systemName: "arrow.right").padding(.top, 16)
                slot(entry.result)
            }
            // The "something resonates" hint stays: both ingredients are owned but the
            // Recipe is undiscovered.
            if !entry.known && run.recipeHints.contains(where: { $0.recipeID == entry.recipeID }) {
                Label("Something you own resonates. Try placing them side by side.", systemImage: "sparkles")
                    .font(.caption).foregroundStyle(.yellow)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
    }

    /// `role` names the Item's part in the Recipe: "Vessel" or "Reagent" (GDD 14v).
    private func slot(_ slot: ItemCodex.Slot, role: String? = nil) -> some View {
        let def = run.content.item(slot.itemID)
        return VStack(spacing: 2) {
            Group {
                if let def {
                    if slot.shown { ItemIcon(def: def) } else { ItemIcon(def: def).colorMultiply(.black) }
                }
            }
            .frame(width: 40, height: 40)
            .padding(4)
            .background((slot.shown ? Theme.color(def?.element ?? .metal).opacity(0.5) : Color.white.opacity(0.12)),
                        in: RoundedRectangle(cornerRadius: 8))
            Text(slot.shown ? (def?.name ?? "") : "???")
                .font(.system(size: 10, weight: .semibold)).lineLimit(2).multilineTextAlignment(.center)
                .frame(width: 64)
            if let role {
                Text(role).font(.system(size: 9)).foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { open(slot) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(slot.tap == .none ? [] : .isButton)
    }

    private func open(_ slot: ItemCodex.Slot) {
        let page: CodexPage
        switch slot.tap {
        case .info: page = .item(slot.itemID)
        case .recipe: page = .hidden(slot.itemID)
        case .none: return
        }
        guard trail.last != page else { return }
        Haptics.light()
        trail.append(page)
    }
}
