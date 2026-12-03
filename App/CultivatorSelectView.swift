import GameCore
import SwiftUI

/// Cultivator Select (GDD 11, 14y): the first page of the Sect sheet. Tapping an owned
/// Cultivator opens the Sect's details for them; one not yet owned can be bought with Insight.
/// The last one played on this Sect is marked. Everything shown comes from GameCore.
struct CultivatorSelectView: View {
    @EnvironmentObject var model: AppModel
    let path: PathDefinition
    let close: () -> Void
    let choose: (CultivatorDefinition) -> Void

    var body: some View {
        let content = model.content
        let cultivators = content?.cultivators(path: path.id) ?? []
        let last = content.flatMap { model.meta.lastCultivator(path: path.id, content: $0) }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: close) { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back to Sect Select")
                Text("\(path.name) Sect").font(.title2.bold())
                Spacer()
                Label("\(model.meta.insight)", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
            }
            Text("Choose a Cultivator. Each starts a little differently and has their own Innate.")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(cultivators) { cultivator in
                        CultivatorCard(cultivator: cultivator, picked: cultivator.id == last?.id) {
                            Haptics.light()
                            choose(cultivator)
                        }
                    }
                }
            }
            if !model.meta.isUnlocked(path) { PathLockLabel(path: path) }
        }
    }
}

/// One Cultivator: sprite, name, flavor, stat differences and Innate. A tap on an owned one opens
/// their details; one not owned has Buy. The last one played has a check mark.
private struct CultivatorCard: View {
    @EnvironmentObject var model: AppModel
    let cultivator: CultivatorDefinition
    let picked: Bool
    let pick: () -> Void

    var body: some View {
        let owned = model.meta.owns(cultivator)
        HStack(spacing: 12) {
            PixelSprite(character: model.sprite(cultivator), pose: .idleShop)
                .frame(width: 64, height: 64)
                .background(Theme.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                .opacity(owned ? 1 : 0.6)
            VStack(alignment: .leading, spacing: 3) {
                Text(cultivator.name).font(.subheadline.bold())
                Text(cultivator.flavor).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(statLine).font(.caption.bold()).foregroundStyle(Theme.accent)
                if let innate = cultivator.innate {
                    (Text(innate.name + ": ").bold() + Text(innate.text))
                        .font(.caption).foregroundStyle(Theme.insight)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            if owned {
                Image(systemName: picked ? "checkmark.circle.fill" : "chevron.right")
                    .font(picked ? .title2 : .headline).foregroundStyle(picked ? Theme.accent : .secondary)
                    .accessibilityHidden(true)
            } else if let cost = cultivator.unlockCost {
                Button { model.buyCultivator(cultivator.id) } label: {
                    Label("\(cost)", systemImage: "sparkles").font(.subheadline.bold())
                }
                .buttonStyle(.borderedProminent).tint(Theme.insight)
                .disabled(model.meta.insight < cost)
                .accessibilityLabel("Buy \(cultivator.name) for \(cost) Insight")
            }
        }
        .padding(10)
        .background(Theme.background.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(picked ? Theme.accent : .clear, lineWidth: 2))
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .onTapGesture { if owned { pick() } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(picked ? [.isSelected] : [])
    }

    private var statLine: String {
        guard let balance = model.content?.balance else { return "" }
        let lines = Describe.cultivatorStats(cultivator, balance: balance)
        return lines.isEmpty ? "The Sect's starting numbers" : lines.joined(separator: " · ")
    }
}
