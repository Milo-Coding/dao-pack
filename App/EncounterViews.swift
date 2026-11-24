import GameCore
import SwiftUI

/// A Fortuitous Encounter: the one Round in each Region with no battle (GDD 14k). Every option
/// says what it costs and its odds.
struct EncounterView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            if let encounter = run.activeEncounter {
                Image(systemName: Self.symbol(encounter.kind)).font(.system(size: 50)).foregroundStyle(Theme.accent)
                Text("Fortuitous Encounter").font(.caption.bold()).foregroundStyle(.secondary)
                Text(encounter.name).font(.largeTitle.bold())
                Text(encounter.flavor).multilineTextAlignment(.center).foregroundStyle(.secondary)
                if !giftItems.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(giftItems.indices, id: \.self) { i in
                            ItemIcon(def: giftItems[i]).frame(width: 40, height: 40)
                        }
                    }
                }
                ForEach(model.encounterOptions) { option in
                    Button { model.chooseEncounterOption(option.id) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(option.title).font(.headline)
                            Text(option.detail).font(.subheadline).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if let reason = option.unavailable {
                                Text(reason).font(.caption.bold()).foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .disabled(option.unavailable != nil)
                    .opacity(option.unavailable == nil ? 1 : 0.5)
                }
            }
            Spacer()
            HStack {
                Label("\(run.state.spiritStones)", systemImage: "diamond.fill").foregroundStyle(Theme.stone)
                Spacer()
                Label("\(run.state.health)/\(run.maxHealth)", systemImage: "heart.fill").foregroundStyle(.red)
            }
            .font(.subheadline.bold())
        }
        .padding()
    }

    /// Hermit's Gift: the Items on offer.
    private var giftItems: [ItemDefinition] {
        guard run.activeEncounter?.kind == .gift else { return [] }
        return (run.state.activeEncounter?.itemIDs ?? []).compactMap(run.content.item)
    }

    static func symbol(_ kind: EncounterKind) -> String {
        switch kind {
        case .gift: return "gift.fill"
        case .spring: return "drop.fill"
        case .tomb: return "building.columns.fill"
        case .library: return "books.vertical.fill"
        case .gamble: return "dice.fill"
        }
    }
}

/// The Treasure Pavilion: a one-time shop of Evolved Items after a Boss (GDD 14k).
struct PavilionView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "building.2.crop.circle.fill").font(.system(size: 50)).foregroundStyle(.yellow)
            Text("Treasure Pavilion").font(.largeTitle.bold())
            Text("The Boss's hoard: Evolved Items, once only. What you buy goes to your Backpack, or the Storage Ring if it does not fit.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            ForEach(run.pavilionOffers.indices, id: \.self) { slot in
                if let offer = run.pavilionOffers[slot], let def = run.content.item(offer.itemID) {
                    HStack(alignment: .top, spacing: 12) {
                        ItemIcon(def: def).frame(width: 44, height: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 4) {
                                Text(def.name).font(.headline)
                                Text(Theme.stars(def.tier)).font(.caption).foregroundStyle(Theme.frame(max(2, def.tier)))
                            }
                            Text("\(ContentLibrary.tierName(def.tier)) · \(def.element.rawValue.capitalized) · \(def.type.rawValue.capitalized)")
                                .font(.caption).foregroundStyle(.secondary)
                            ForEach(Describe.rules(for: def, content: run.content), id: \.self) { line in
                                Text(line).font(.caption)
                            }
                        }
                        Spacer(minLength: 0)
                        Button { model.buyFromPavilion(slot: slot) } label: {
                            Label("\(offer.price)", systemImage: "diamond.fill").font(.subheadline.bold()).fixedSize()
                        }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.stone.opacity(0.35)))
                        .fixedSize()
                        .disabled(offer.price > run.state.spiritStones)
                    }
                    .padding(12)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                } else {
                    Text("Sold").font(.subheadline).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Theme.panel.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            Spacer()
            Label("\(run.state.spiritStones) Spirit Stones", systemImage: "diamond.fill").foregroundStyle(Theme.stone)
            Button { model.leavePavilion() } label: { Label("Leave", systemImage: "arrow.right") }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding()
    }
}
