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
