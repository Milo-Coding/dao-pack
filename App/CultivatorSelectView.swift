import GameCore
import SwiftUI

/// Cultivator Select (GDD 14y): the Path's Cultivators, to pick one and begin the Run, or to buy
/// one with Insight. Shown in the Path details sheet after Choose Cultivator. Everything shown
/// comes from GameCore.
struct CultivatorSelectView: View {
    @EnvironmentObject var model: AppModel
    let path: PathDefinition
    let back: () -> Void
    let begin: (CultivatorDefinition) -> Void
    /// The picked Cultivator; starts on the Path's last one.
    @State private var pickedID: String?

    var body: some View {
        let content = model.content
        let cultivators = content?.cultivators(path: path.id) ?? []
        let picked = cultivators.first { $0.id == pickedID }
            ?? content.flatMap { model.meta.lastCultivator(path: path.id, content: $0) }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: back) { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back to the \(path.name) Path")
                Text("\(path.name) Cultivators").font(.title2.bold())
                Spacer()
                Label("\(model.meta.insight)", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
            }
            Text("Each Cultivator starts a little differently. None is stronger than the others.")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(cultivators) { cultivator in
                        CultivatorCard(cultivator: cultivator, picked: cultivator.id == picked?.id) {
                            pickedID = cultivator.id
                            Haptics.light()
                        }
                    }
                }
            }
            if let picked, model.meta.owns(picked) {
                Button("Begin Run as \(picked.name)") { begin(picked) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }
}

/// One Cultivator: sprite, name, flavor, stat differences and Innate, picked by a tap when owned,
/// with Buy when not.
private struct CultivatorCard: View {
    @EnvironmentObject var model: AppModel
    let cultivator: CultivatorDefinition
    let picked: Bool
    let pick: () -> Void

    var body: some View {
        let owned = model.meta.owns(cultivator)
        HStack(spacing: 12) {
            PixelSprite(character: cultivator.sprite, pose: .idleShop)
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
            if picked {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            } else if !owned, let cost = cultivator.unlockCost {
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
        return lines.isEmpty ? "The Path's starting numbers" : lines.joined(separator: " · ")
    }
}
