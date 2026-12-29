import GameCore
import SwiftUI

/// Fate Lots (GDD 14ad, M49c): each unlocked Sect's own draw of its Cultivators, its Skins and
/// Immortal Jade, paid with Insight. Everything shown comes from GameCore.
struct FateLotView: View {
    @EnvironmentObject var model: AppModel
    private var meta: MetaProgress { model.metaBeforeFateLot ?? model.meta }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back")
                Text("Fate Lots").font(.title2.bold())
                Spacer()
                Label("\(meta.insight)", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
                Label("\(meta.jade)", systemImage: Theme.jadeSymbol)
                    .font(.headline).foregroundStyle(Theme.jade)
                    .accessibilityLabel("\(meta.jade) Immortal Jade")
            }
            Text(model.fateLotRules).font(.caption).foregroundStyle(.secondary)
            if let free = meta.freeFateLots, free > 0 {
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
        .sheet(item: Binding(get: { model.fateLotResult },
                             set: { if $0 == nil { model.fateLotResult = nil; model.metaBeforeFateLot = nil } })) { item in
            FateLotSheet(result: item.result).presentationDetents([.medium])
        }
    }
}

/// One Sect's Fate Lot: its Cultivators (dimmed until owned), the draws left until a Cultivator
/// is sure, and Draw.
private struct FateLotCard: View {
    @EnvironmentObject var model: AppModel
    private var meta: MetaProgress { model.metaBeforeFateLot ?? model.meta }
    let path: PathDefinition

    var body: some View {
        let content = model.content!
        let price = content.balance.fateLot?.price ?? 0
        let cultivators = meta.fateLotCultivators(path: path.id, content: content)
        VStack(alignment: .leading, spacing: 8) {
            Text("\(path.name) Sect").font(.headline)
            HStack(spacing: 8) {
                ForEach(cultivators) { cultivator in
                    PixelSprite(character: model.sprite(cultivator), pose: .idleShop)
                        .frame(width: 52, height: 52)
                        .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                        .opacity(meta.owns(cultivator) ? 1 : 0.35)
                        .accessibilityLabel("\(cultivator.name), \(meta.owns(cultivator) ? "owned" : "not owned")")
                }
                Spacer(minLength: 4)
                if meta.canDrawFateLot(path: path.id, content: content) {
                    if (meta.freeFateLots ?? 0) > 0 {
                        Button("Free") { model.drawFateLot(path: path.id) }
                            .font(.subheadline.bold())
                            .buttonStyle(.borderedProminent).tint(Theme.accent)
                            .accessibilityLabel("Draw a free \(path.name) Fate Lot")
                    } else {
                        Button { model.drawFateLot(path: path.id) } label: {
                            Label("\(price)", systemImage: "sparkles").font(.subheadline.bold())
                        }
                        .buttonStyle(.borderedProminent).tint(Theme.insight)
                        .disabled(meta.insight < price)
                        .accessibilityLabel("Draw a \(path.name) Fate Lot for \(price) Insight")
                    }
                } else {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary).accessibilityLabel("Sect locked")
                }
            }
            if meta.isUnlocked(path), let left = meta.fateLotsUntilPity(path: path.id, content: content) {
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

/// A Fate Lot: the draw, then what it gave.
struct FateLotSheet: View {
    /// One draw. Its id is set once, so the sheet does not start over when the model changes.
    struct Item: Identifiable {
        let result: FateLotResult
        let id = UUID()
    }

    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let result: FateLotResult
    /// False while the lots are shaken. The prize is already the player's by then.
    @State private var revealed = false

    var body: some View {
        VStack(spacing: 14) {
            Text("\(model.content?.path(result.pathID)?.name ?? "") Fate Lot").font(.title2.bold())
            if revealed {
                prize.transition(.scale(scale: 0.6).combined(with: .opacity))
            } else {
                FateLotDrawing().frame(maxHeight: .infinity)
                Text("Tap to skip").font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .contentShape(Rectangle())
        .onTapGesture { reveal() }
        .presentationBackground(Theme.panel)
        .task {
            if !reduceMotion {
                // A rattle with each shake, then the pause while one lot rises.
                for _ in 0..<FateLotDrawing.shakes {
                    guard !revealed else { return }
                    Haptics.light()
                    Sound.shared.play(.rotate)
                    try? await Task.sleep(for: .seconds(FateLotDrawing.shakeSeconds))
                }
                try? await Task.sleep(for: .seconds(FateLotDrawing.riseSeconds + 0.25))
            }
            guard !Task.isCancelled else { return }
            reveal()
        }
    }

    private func reveal() {
        guard !revealed else { return }
        model.metaBeforeFateLot = nil
        Haptics.success()
        Sound.shared.play(.boon)
        withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.4)) { revealed = true }
    }

    private var prize: some View {
        let content = model.content!
        return VStack(spacing: 14) {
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

/// A cup of lots, shaken until one rises out of it. It shows nothing about the prize.
private struct FateLotDrawing: View {
    static let shakes = 6
    static let shakeSeconds = 0.2
    static let riseSeconds = 0.5

    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { context in
            let seconds = context.date.timeIntervalSince(start)
            let shaking = Double(Self.shakes) * Self.shakeSeconds
            // The shaking dies down as it ends.
            let strength = max(0, min(1, (shaking - seconds) / 0.3))
            let swing = sin(seconds / Self.shakeSeconds * .pi) * strength
            let t = max(0, min(1, (seconds - shaking) / Self.riseSeconds))
            let rise = 1 - pow(1 - t, 3)
            ZStack(alignment: .bottom) {
                ForEach(0..<7, id: \.self) { i in
                    let drawn = i == 3
                    lot(drawn: drawn && rise > 0)
                        .offset(x: CGFloat(i - 3) * 10,
                                y: -46 - CGFloat((i * 5) % 3) * 5
                                    - CGFloat(abs(sin(seconds * 15 + Double(i) * 1.7)) * 9 * strength)
                                    - (drawn ? CGFloat(rise) * 52 : 0))
                }
                RoundedRectangle(cornerRadius: 8)
                    .fill(LinearGradient(colors: [Color(red: 0.62, green: 0.2, blue: 0.16), Color(red: 0.4, green: 0.1, blue: 0.1)],
                                         startPoint: .leading, endPoint: .trailing))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.accent, lineWidth: 2))
                    .overlay(Image(systemName: "seal").font(.title).foregroundStyle(Theme.accent))
                    .frame(width: 90, height: 96)
            }
            .frame(width: 160, height: 220, alignment: .bottom)
            .rotationEffect(.degrees(swing * 13), anchor: .bottom)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Drawing a Fate Lot")
    }

    private func lot(drawn: Bool) -> some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(drawn ? Color(red: 1, green: 0.87, blue: 0.5) : Color(red: 0.78, green: 0.62, blue: 0.4))
            .overlay(alignment: .top) { Rectangle().fill(Color(red: 0.75, green: 0.2, blue: 0.15)).frame(height: 10) }
            .frame(width: 8, height: 92)
            .shadow(color: drawn ? Theme.accent : .clear, radius: 8)
    }
}
