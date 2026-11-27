import GameCore
import SwiftUI

/// The Wardrobe (GDD 14s): every Path's Skins, bought with Insight and equipped here. Skins
/// change looks only. A locked Path's Skin can be bought, and equips once the Path unlocks.
struct WardrobeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                Text("Wardrobe").font(.title2.bold())
                Spacer()
                Label("\(model.meta.insight)", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
            }
            Text("Skins change how a Path's Cultivator looks, never how it fights.")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(model.content?.paths ?? []) { path in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("\(path.name) Path").font(.headline)
                                Spacer()
                                if !model.meta.isUnlocked(path) {
                                    Label("Locked", systemImage: "lock.fill").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            ForEach(model.content?.skins(path: path.id) ?? []) { skin in
                                SkinCard(skin: skin, path: path, buyable: true)
                            }
                        }
                    }
                }
            }
        }
        .padding()
    }
}

/// One Skin: its Cultivator, name and flavor, and Equipped, Equip or Buy.
struct SkinCard: View {
    @EnvironmentObject var model: AppModel
    let skin: SkinDefinition
    let path: PathDefinition
    /// Shows a Buy button for an unowned Skin (the Wardrobe); elsewhere it is not listed.
    var buyable = false

    var body: some View {
        let owned = model.meta.owns(skin)
        let equipped = model.cultivatorSprite(path: path.id) == skin.sprite
        HStack(spacing: 12) {
            PixelSprite(character: skin.sprite, pose: .idleShop)
                .frame(width: 64, height: 64)
                .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text(skin.name).font(.subheadline.bold())
                Text(skin.flavor).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            action(owned: owned, equipped: equipped)
        }
        .padding(10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(equipped ? Theme.accent : .clear, lineWidth: 2))
    }

    @ViewBuilder
    private func action(owned: Bool, equipped: Bool) -> some View {
        if equipped {
            Label("Equipped", systemImage: "checkmark.circle.fill")
                .labelStyle(.iconOnly).font(.title2).foregroundStyle(Theme.accent)
                .accessibilityLabel("\(skin.name), equipped")
        } else if owned {
            if model.meta.isUnlocked(path) {
                Button("Equip") { model.equipSkin(skin.id) }
                    .font(.subheadline.bold()).buttonStyle(.bordered)
            } else {
                Text("Equips when the Path unlocks").font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing).frame(maxWidth: 90)
            }
        } else if buyable, let cost = skin.unlockCost {
            Button { model.buySkin(skin.id) } label: {
                Label("\(cost)", systemImage: "sparkles").font(.subheadline.bold())
            }
            .buttonStyle(.borderedProminent).tint(Theme.insight)
            .disabled(model.meta.insight < cost)
            .accessibilityLabel("Buy \(skin.name) for \(cost) Insight")
        }
    }
}

/// The Path details sheet's Skins tab (GDD 14s): the Path's owned Skins, to change before Begin Run.
struct PathSkinsTab: View {
    @EnvironmentObject var model: AppModel
    let path: PathDefinition
    let content: ContentLibrary

    var body: some View {
        let skins = content.skins(path: path.id)
        let owned = skins.filter(model.meta.owns)
        VStack(alignment: .leading, spacing: 10) {
            ForEach(owned) { skin in SkinCard(skin: skin, path: path) }
            if owned.count < skins.count {
                Label("\(skins.count - owned.count) more in the Wardrobe, on the main menu", systemImage: "tshirt")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.top, 4)
    }
}
