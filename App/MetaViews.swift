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

// MARK: Wardrobe (GDD 14y)

/// The Wardrobe: every Cultivator's Skins, by Sect, and the Backpack themes, bought with Immortal
/// Jade (GDD 14ad) and equipped here. Both change looks only. A Skin for a Cultivator not owned yet
/// is locked until they are (GDD 14af).
struct WardrobeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back")
                Text("Wardrobe").font(.title2.bold())
                Spacer()
                Label("\(model.meta.jade)", systemImage: Theme.jadeSymbol)
                    .font(.headline).foregroundStyle(Theme.jade)
                    .accessibilityLabel("\(model.meta.jade) Immortal Jade")
            }
            Text("Skins and themes change looks, never how anyone fights.")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let cosmetics = model.content?.cosmetics, !cosmetics.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Backpack themes").font(.headline)
                            ForEach(cosmetics) { ThemeCard(cosmetic: $0) }
                        }
                    }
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

/// One Backpack theme: its colors and name, and In use, Use or Buy.
struct ThemeCard: View {
    @EnvironmentObject var model: AppModel
    let cosmetic: CosmeticDefinition

    var body: some View {
        let owned = model.meta.owns(cosmetic)
        let active = model.meta.activeCosmetic(model.content!)?.id == cosmetic.id
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach([cosmetic.background, cosmetic.panel, cosmetic.cell, cosmetic.accent], id: \.self) {
                    Color(hex: $0).frame(width: 18, height: 36)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
            Text(cosmetic.name).font(.subheadline.bold())
            Spacer(minLength: 4)
            if active {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.accent)
                    .accessibilityLabel("In use")
            } else if owned {
                Button("Use") { model.selectTheme(cosmetic.id) }
                    .font(.subheadline.bold()).buttonStyle(.bordered)
            } else if let price = cosmetic.price {
                Button { model.buyTheme(cosmetic.id) } label: {
                    Label("\(price)", systemImage: Theme.jadeSymbol).font(.subheadline.bold())
                }
                .buttonStyle(.borderedProminent).tint(Theme.jade)
                .disabled(model.meta.jade < price)
                .accessibilityLabel("Buy \(cosmetic.name) for \(price) Immortal Jade")
            }
        }
        .padding(10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? Theme.accent : .clear, lineWidth: 2))
    }
}

/// One Skin: its look, name, whose it is and flavor, and Equipped, Equip or Buy, or who it requires.
struct SkinCard: View {
    @EnvironmentObject var model: AppModel
    let skin: SkinDefinition
    /// The card's fill; the Sect details sheet is already panel-colored, so it passes a darker one.
    var fill: Color = Theme.panel

    var body: some View {
        let wearer = model.content?.cultivator(skin.cultivator)
        let owned = model.meta.owns(skin)
        let equipped = wearer.map { model.sprite($0) == skin.sprite } ?? false
        let locked = model.content.map { model.meta.isLocked(skin, content: $0) } ?? false
        HStack(spacing: 12) {
            PixelSprite(character: skin.sprite, pose: .idleShop)
                .frame(width: 64, height: 64)
                .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                .opacity(locked ? 0.45 : 1)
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
            } else if locked {
                Label("Requires \(wearer?.name ?? skin.cultivator)", systemImage: "lock.fill")
                    .font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing).frame(maxWidth: 110, alignment: .trailing)
            } else {
                Button { model.buySkin(skin.id) } label: {
                    Label("\(skin.price)", systemImage: Theme.jadeSymbol).font(.subheadline.bold())
                }
                .buttonStyle(.borderedProminent).tint(Theme.jade)
                .disabled(model.meta.jade < skin.price)
                .accessibilityLabel("Buy \(skin.name) for \(skin.price) Immortal Jade")
            }
        }
        .padding(10)
        .background(fill, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(equipped ? Theme.accent : .clear, lineWidth: 2))
    }
}

/// The Sect details sheet's Skins tab (GDD 14y): the Cultivator's default look and each of their
/// Skins, to equip or buy before a Run. With no Skins it shows the default look alone.
struct CultivatorSkinsTab: View {
    @EnvironmentObject var model: AppModel
    let cultivator: CultivatorDefinition

    private var fill: Color { Theme.background.opacity(0.6) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            defaultLook
            ForEach(model.content?.skins(cultivator: cultivator.id) ?? []) { SkinCard(skin: $0, fill: fill) }
        }
        .padding(.top, 4)
    }

    private var defaultLook: some View {
        let equipped = model.sprite(cultivator) == cultivator.sprite
        return HStack(spacing: 12) {
            PixelSprite(character: cultivator.sprite, pose: .idleShop)
                .frame(width: 64, height: 64)
                .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text("Default look").font(.subheadline.bold())
                Text(cultivator.name).font(.caption.bold()).foregroundStyle(Theme.accent)
            }
            Spacer(minLength: 4)
            if equipped {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.accent)
                    .accessibilityLabel("Equipped")
            } else if model.meta.owns(cultivator) {
                Button("Equip") { model.equipSkin(nil, cultivator: cultivator.id) }
                    .font(.subheadline.bold()).buttonStyle(.bordered)
            }
        }
        .padding(10)
        .background(fill, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(equipped ? Theme.accent : .clear, lineWidth: 2))
    }
}
