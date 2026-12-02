import GameCore
import SwiftUI

/// Every Item, discovered or not. Locked Items can be unlocked with Insight here (GDD section 10).
struct CollectionLogView: View {
    @EnvironmentObject var model: AppModel
    @State private var selected: ItemDefinition?

    var body: some View {
        let content = model.content
        let items = content?.shopItems ?? []
        let recipes = content?.recipes ?? []
        let discovered = items.filter { model.meta.isDiscovered($0.id) }.count
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                Text("Collection Log").font(.title2.bold())
                Spacer()
                Label("\(model.meta.insight)", systemImage: "sparkles").foregroundStyle(Theme.insight)
            }
            Text("Items discovered: \(discovered) of \(items.count)").font(.subheadline).foregroundStyle(.secondary)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(items) { item in
                        CollectionCard(item: item, meta: model.meta)
                            .onTapGesture { selected = item }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recipes").font(.headline)
                    Text("Recipes discovered: \(recipes.filter { model.meta.isDiscovered(recipe: $0.id) }.count) of \(recipes.count). Place two different Items side by side to find them.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(recipes) { recipe in
                        if let content {
                            RecipeRow(recipe: recipe, content: content, discovered: model.meta.isDiscovered(recipe: recipe.id))
                                .onTapGesture {
                                    if model.meta.isDiscovered(recipe: recipe.id) { selected = content.item(recipe.result) }
                                }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)
            }
        }
        .padding()
        .sheet(item: $selected) { item in
            CollectionDetail(item: item).presentationDetents([.medium])
        }
    }
}

struct RecipeRow: View {
    let recipe: RecipeDefinition
    let content: ContentLibrary
    let discovered: Bool

    var body: some View {
        let names = (recipe.ingredients + [recipe.result]).map { discovered ? (content.item($0)?.name ?? $0) : "???" }
        HStack(spacing: 6) {
            Image(systemName: discovered ? "sparkles" : "questionmark.circle").foregroundStyle(.yellow)
            Text("\(names[0]) + \(names[1])").font(.subheadline)
            Image(systemName: "arrow.right").font(.caption)
            Text(names[2]).font(.subheadline.bold())
            Spacer()
        }
        .padding(10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct CollectionCard: View {
    let item: ItemDefinition
    let meta: MetaProgress

    var body: some View {
        let unlocked = meta.isUnlocked(item)
        let discovered = meta.isDiscovered(item.id)
        VStack(spacing: 4) {
            Group {
                if unlocked || discovered {
                    ItemIcon(def: item)
                } else {
                    Image(systemName: "lock.fill")
                }
            }
            .font(.title3).frame(height: 32)
            Text(discovered || unlocked ? item.name : "???")
                .font(.system(size: 12, weight: .semibold)).lineLimit(2).multilineTextAlignment(.center)
            if !unlocked, let cost = item.unlockCost {
                Label("\(cost)", systemImage: "sparkles").font(.caption2.bold()).foregroundStyle(Theme.insight)
            } else if meta.collection[item.id] != nil {
                Text(Theme.stars(item.tier)).font(.caption2).foregroundStyle(Theme.frame(max(2, item.tier)))
            } else {
                Text("Not found yet").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(.white)
        .padding(6)
        .frame(maxWidth: .infinity, minHeight: 92)
        .background(unlocked ? Theme.color(item.element).opacity(discovered ? 0.75 : 0.3) : Theme.panel,
                    in: RoundedRectangle(cornerRadius: 10))
    }
}

struct CollectionDetail: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    let item: ItemDefinition

    var body: some View {
        let unlocked = model.meta.isUnlocked(item)
        let entry = model.meta.collection[item.id]
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ItemIcon(def: item).frame(width: 40, height: 40)
                Image(systemName: Theme.symbol(item.element)).foregroundStyle(Theme.color(item.element))
                Text(item.name).font(.title2.bold())
                Text(Theme.stars(item.tier)).foregroundStyle(Theme.frame(max(2, item.tier)))
            }
            Text("\(ContentLibrary.tierName(item.tier)) · \(item.element.rawValue.capitalized) · \(item.type.rawValue.capitalized)")
                .font(.subheadline).foregroundStyle(.secondary)
            Text(item.flavor).italic().foregroundStyle(.secondary)
            if let content = model.content {
                ForEach(Describe.rules(for: item, content: content), id: \.self) { Text("• " + $0) }
            }
            if let entry {
                Text(item.isEvolved ? "Crafted \(entry.timesCrafted) times" : "Bought \(entry.timesBought) times")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let paths = item.paths, let content = model.content {
                Text("Sect: " + paths.compactMap { content.path($0)?.name }.joined(separator: ", "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !unlocked, let cost = item.unlockCost, let content = model.content,
               !model.meta.canUseInSomePath(item, content: content) {
                Text("Unlock the \(item.paths?.compactMap { content.path($0)?.name }.joined(separator: " or ") ?? "") Sect to unlock this Item (\(cost) Insight).")
                    .font(.callout).foregroundStyle(.secondary)
            } else if !unlocked, let cost = item.unlockCost {
                Button("Unlock for \(cost) Insight (you have \(model.meta.insight))") {
                    model.unlock(item.id)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle(color: model.meta.insight >= cost ? Theme.insight.opacity(0.8) : Theme.panel))
                .disabled(model.meta.insight < cost)
                Text("Unlocked Items can appear in the shop from your next Run.").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .presentationBackground(Theme.panel)
    }
}

/// Backpack themes: the first-build cosmetics (Daily Check-In day 7).
struct ThemesView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                Text("Themes").font(.title2.bold())
            }
            Text("Earn new themes on day 7 of the Daily Check-In. Themes change looks only.")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(model.content?.cosmetics ?? []) { cosmetic in
                let owned = model.meta.owns(cosmetic)
                let active = model.meta.activeCosmetic(model.content!)?.id == cosmetic.id
                Button {
                    model.selectTheme(cosmetic.id)
                } label: {
                    HStack(spacing: 12) {
                        HStack(spacing: 0) {
                            ForEach([cosmetic.background, cosmetic.panel, cosmetic.cell, cosmetic.accent], id: \.self) {
                                Color(hex: $0).frame(width: 18, height: 36)
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        Text(cosmetic.name).font(.headline)
                        Spacer()
                        if active {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                        } else if !owned {
                            Image(systemName: "lock.fill").foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                    .opacity(owned ? 1 : 0.45)
                }
                .buttonStyle(.plain)
                .disabled(!owned)
            }
            Spacer()
        }
        .padding()
    }
}

// MARK: Wardrobe (GDD 14y)

/// The Wardrobe: every Cultivator's Skins, by Sect, bought with Insight and equipped here. Skins
/// change looks only. A Skin for a Cultivator not owned yet can be bought, and equips once they are.
struct WardrobeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back")
                Text("Wardrobe").font(.title2.bold())
                Spacer()
                Label("\(model.meta.insight)", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
            }
            Text("Skins change how a Cultivator looks, never how they fight.")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(model.content?.paths ?? []) { path in
                        let skins = (model.content?.cultivators(path: path.id) ?? [])
                            .flatMap { model.content?.skins(cultivator: $0.id) ?? [] }
                        if !skins.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("\(path.name) Sect").font(.headline)
                                ForEach(skins) { SkinCard(skin: $0) }
                            }
                        }
                    }
                }
            }
        }
        .padding()
    }
}

/// One Skin: its look, name, whose it is and flavor, and Equipped, Equip or Buy.
private struct SkinCard: View {
    @EnvironmentObject var model: AppModel
    let skin: SkinDefinition

    var body: some View {
        let wearer = model.content?.cultivator(skin.cultivator)
        let owned = model.meta.owns(skin)
        let equipped = wearer.map { model.sprite($0) == skin.sprite } ?? false
        HStack(spacing: 12) {
            PixelSprite(character: skin.sprite, pose: .idleShop)
                .frame(width: 64, height: 64)
                .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text(skin.name).font(.subheadline.bold())
                Text("For \(wearer?.name ?? skin.cultivator)").font(.caption.bold()).foregroundStyle(Theme.accent)
                Text(skin.flavor).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            if equipped {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.accent)
                    .accessibilityLabel("Equipped")
            } else if owned {
                if let wearer, model.meta.owns(wearer) {
                    Button("Equip") { model.equipSkin(skin.id, cultivator: wearer.id) }
                        .font(.subheadline.bold()).buttonStyle(.bordered)
                } else {
                    Text("Equips once \(wearer?.name ?? "they") joins you").font(.caption2).foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing).frame(maxWidth: 96)
                }
            } else {
                Button { model.buySkin(skin.id) } label: {
                    Label("\(skin.price)", systemImage: "sparkles").font(.subheadline.bold())
                }
                .buttonStyle(.borderedProminent).tint(Theme.insight)
                .disabled(model.meta.insight < skin.price)
                .accessibilityLabel("Buy \(skin.name) for \(skin.price) Insight")
            }
        }
        .padding(10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(equipped ? Theme.accent : .clear, lineWidth: 2))
    }
}

/// On Cultivator Select's details for one Cultivator: their own look and each owned Skin, to switch
/// before a Run. Hidden while a Cultivator has no Skins at all.
struct SkinPicker: View {
    @EnvironmentObject var model: AppModel
    let cultivator: CultivatorDefinition

    var body: some View {
        let skins = model.content?.skins(cultivator: cultivator.id) ?? []
        let owned = skins.filter(model.meta.owns)
        let current = model.sprite(cultivator)
        if !skins.isEmpty, model.meta.owns(cultivator) {
            HStack(spacing: 8) {
                Text("Look").font(.caption.bold()).foregroundStyle(.secondary)
                look(sprite: cultivator.sprite, name: "Own look", selected: current == cultivator.sprite) {
                    model.equipSkin(nil, cultivator: cultivator.id)
                }
                ForEach(owned) { skin in
                    look(sprite: skin.sprite, name: skin.name, selected: current == skin.sprite) {
                        model.equipSkin(skin.id, cultivator: cultivator.id)
                    }
                }
                if owned.count < skins.count {
                    Label("\(skins.count - owned.count) more in the Wardrobe", systemImage: "tshirt")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func look(sprite: String, name: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PixelSprite(character: sprite, pose: .idleShop)
                .frame(width: 40, height: 40)
                .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? Theme.accent : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
