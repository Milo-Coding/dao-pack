import GameCore
import SwiftUI

/// Fate Lots (GDD 14ad, M49c): each unlocked Sect's own draw of its Cultivators, its Skins and
/// Immortal Jade, paid with Insight. Everything shown comes from GameCore.
struct FateLotView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back")
                Text("Fate Lots").font(.title2.bold())
                Spacer()
                Label("\(model.meta.insight)", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
                Label("\(model.meta.jade)", systemImage: Theme.jadeSymbol)
                    .font(.headline).foregroundStyle(Theme.jade)
                    .accessibilityLabel("\(model.meta.jade) Immortal Jade")
            }
            Text(model.fateLotRules).font(.caption).foregroundStyle(.secondary)
            if let free = model.meta.freeFateLots, free > 0 {
                Label(free == 1 ? "You have a free Fate Lot: draw on any Sect." : "You have \(free) free Fate Lots: draw on any Sect.",
                      systemImage: "gift.fill")
                    .font(.subheadline.bold()).foregroundStyle(Theme.accent)
            }
            ScrollView {
                VStack(spacing: 12) {
                    ForEach((model.content?.paths ?? []).filter { !(model.content?.cultivators(path: $0.id).isEmpty ?? true) }) {
                        FateLotCard(path: $0)
                    }
                }
            }
        }
        .padding()
        .sheet(item: Binding(get: { model.fateLotResult.map(FateLotSheet.Item.init) },
                             set: { if $0 == nil { model.fateLotResult = nil } })) { item in
            FateLotSheet(result: item.result).presentationDetents([.medium])
        }
    }
}

/// One Sect's Fate Lot: its Cultivators (dimmed until owned), the draws left until a Cultivator
/// is sure, and Draw.
private struct FateLotCard: View {
    @EnvironmentObject var model: AppModel
    let path: PathDefinition

    var body: some View {
        let content = model.content!
        let price = content.balance.fateLot?.price ?? 0
        let cultivators = model.meta.fateLotCultivators(path: path.id, content: content)
        VStack(alignment: .leading, spacing: 8) {
            Text("\(path.name) Sect").font(.headline)
            HStack(spacing: 8) {
                ForEach(cultivators) { cultivator in
                    PixelSprite(character: model.sprite(cultivator), pose: .idleShop)
                        .frame(width: 52, height: 52)
                        .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                        .opacity(model.meta.owns(cultivator) ? 1 : 0.35)
                        .accessibilityLabel("\(cultivator.name), \(model.meta.owns(cultivator) ? "owned" : "not owned")")
                }
                Spacer(minLength: 4)
                if model.meta.canDrawFateLot(path: path.id, content: content) {
                    if (model.meta.freeFateLots ?? 0) > 0 {
                        Button("Free") { model.drawFateLot(path: path.id) }
                            .font(.subheadline.bold())
                            .buttonStyle(.borderedProminent).tint(Theme.accent)
                            .accessibilityLabel("Draw a free \(path.name) Fate Lot")
                    } else {
                        Button { model.drawFateLot(path: path.id) } label: {
                            Label("\(price)", systemImage: "sparkles").font(.subheadline.bold())
                        }
                        .buttonStyle(.borderedProminent).tint(Theme.insight)
                        .disabled(model.meta.insight < price)
                        .accessibilityLabel("Draw a \(path.name) Fate Lot for \(price) Insight")
                    }
                } else {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary).accessibilityLabel("Sect locked")
                }
            }
            if model.meta.isUnlocked(path), let left = model.meta.fateLotsUntilPity(path: path.id, content: content) {
                Text(left == 1 ? "Your next draw gives a Cultivator." : "A Cultivator within \(left) draws.")
                    .font(.caption).foregroundStyle(Theme.accent)
            } else {
                PathLockLabel(path: path)
            }
        }
        .padding(10)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
    }
}

/// What a Fate Lot gave.
struct FateLotSheet: View {
    struct Item: Identifiable {
        let result: FateLotResult
        let id = UUID()
    }

    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    let result: FateLotResult

    var body: some View {
        let content = model.content!
        VStack(spacing: 14) {
            Text("\(content.path(result.pathID)?.name ?? "") Fate Lot").font(.title2.bold())
            switch result.prize {
            case .cultivator(let id, let duplicate):
                let cultivator = content.cultivator(id)!
                prizeSprite(model.sprite(cultivator))
                Text(duplicate == nil ? "\(cultivator.name) joins you!" : cultivator.name).font(.headline)
                if result.byPity { Text("Your patience paid off.").font(.caption).foregroundStyle(.secondary) }
                duplicateNote(duplicate)
            case .skin(let id, let duplicate):
                let skin = content.skin(id)!
                prizeSprite(skin.sprite)
                Text(duplicate == nil ? "New Skin: \(skin.name)!" : skin.name).font(.headline)
                Text("For \(content.cultivator(skin.cultivator)?.name ?? skin.cultivator)").font(.caption).foregroundStyle(Theme.accent)
                duplicateNote(duplicate)
            case .jade(let amount):
                Image(systemName: Theme.jadeSymbol).font(.system(size: 56)).foregroundStyle(Theme.jade)
                Text("+\(amount) Immortal Jade").font(.headline)
            }
            Button("Nice") { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .presentationBackground(Theme.panel)
    }

    private func prizeSprite(_ sheet: String) -> some View {
        PixelSprite(character: sheet, pose: .idleShop)
            .frame(width: 96, height: 96)
            .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
    }

    @ViewBuilder private func duplicateNote(_ jade: Int?) -> some View {
        if let jade {
            Label("Already yours: +\(jade) Immortal Jade", systemImage: Theme.jadeSymbol)
                .font(.subheadline).foregroundStyle(Theme.jade)
        }
    }
}
