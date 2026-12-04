import GameCore
import SwiftUI

extension ContentLibrary {
    /// The sprite drawn for an opponent: a Rival's Cultivator in their default look, an
    /// Ascendant Boss's base, or a Sect Disciple in their Sect's look. A Sect look without its
    /// sheet yet falls back to the plain Disciple.
    func opponentSprite(_ id: String) -> String {
        if let c = cultivator(id) { return c.sprite }
        let sprite = enemy(id)?.spriteID ?? id
        if !PixelArt.hasCharacter(sprite), id.contains("@"), let base = id.split(separator: "@").first { return String(base) }
        return sprite
    }
}

/// The reveal after a Rival battle (GDD 14z, M43): the Rival's Backpack, win or lose, with
/// the same Item info as the shop, to teach the synergy it used.
struct RivalRevealView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let rival: RivalLoadout
    let won: Bool
    @State private var selected: Int?

    var body: some View {
        let cultivator = run.content.cultivator(rival.cultivatorID)
        let analysis = run.content.rivalAnalysis(rival)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let cultivator, PixelArt.hasCharacter(cultivator.sprite) {
                    PixelSprite(character: cultivator.sprite, pose: won ? .slain : .victory, flipped: true)
                        .frame(width: 64, height: 64)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(cultivator?.name ?? "Your Rival")'s Backpack").font(.title2.bold())
                    Text(won ? "You won. Here is what they built." : "They won. Here is how.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            if let innate = cultivator?.innate {
                Label("\(innate.name): \(innate.text)", systemImage: "sparkle")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            BackpackView(backpack: rival.backpack, content: run.content, interactive: true, selectedID: selected,
                         onTap: { selected = selected == $0 ? nil : $0 })
                .frame(maxHeight: 300)
                .frame(maxWidth: .infinity)
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if let id = selected, let placed = rival.backpack.item(id), let def = run.content.item(placed.itemID) {
                        HStack(spacing: 8) {
                            ItemIcon(def: def).frame(width: 36, height: 36)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(def.name).font(.headline)
                                Text("\(ContentLibrary.tierName(def.tier)) · \(def.element.rawValue.capitalized) · \(def.type.rawValue.capitalized)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        ForEach(Describe.rules(for: def, content: run.content), id: \.self) { Text("• " + $0).font(.subheadline) }
                        if let resolved = analysis?.item(id) {
                            Text(Describe.current(resolved)).font(.callout.bold()).foregroundStyle(.orange)
                        }
                    } else {
                        Text("Tap an Item to see what it does.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("Continue") { model.finishBattle() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }
}
