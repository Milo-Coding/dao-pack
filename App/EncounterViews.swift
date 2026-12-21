import GameCore
import SwiftUI

/// A Fortuitous Encounter: the one Round in each Region with no battle (GDD 14k). Every option
/// says what it costs and its odds.
struct EncounterView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    var body: some View {
        VStack(spacing: 16) {
          ScrollView {
           VStack(spacing: 16) {
            if let encounter = run.activeEncounter {
                VStack(spacing: 10) {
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
                }
                .scenePanel()
                TutorialBanner()
                ForEach(model.encounterOptions) { option in
                    let text = model.text(of: option)
                    Button { model.chooseEncounterOption(option.choice) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(text.title).font(.headline)
                            Text(text.detail).font(.subheadline).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if option.healthCost > 0 {
                                Label("Costs \(option.healthCost) health", systemImage: "heart.slash.fill")
                                    .font(.caption.bold()).foregroundStyle(.red)
                            }
                            if option.lethal {
                                Label("This will kill you: the Run ends", systemImage: "exclamationmark.triangle.fill")
                                    .font(.caption.bold()).foregroundStyle(.red)
                            }
                            if let block = option.blocked {
                                Text(Describe.encounterBlock(block)).font(.caption.bold()).foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(option.lethal ? Color.red : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .disabled(option.blocked != nil)
                    .opacity(option.blocked == nil ? 1 : 0.5)
                }
            }
           }
           .padding(.top, 24)
          }
            HStack {
                Label("\(run.state.spiritStones)", systemImage: "diamond.fill").foregroundStyle(Theme.stone)
                Spacer()
                Label("\(run.state.health)/\(run.maxHealth)", systemImage: "heart.fill").foregroundStyle(.red)
            }
            .font(.subheadline.bold())
            .scenePanel()
        }
        .padding()
    }

    /// Hermit's Gift: the Items on offer, free ones first.
    private var giftItems: [ItemDefinition] {
        guard run.activeEncounter?.kind == .gift else { return [] }
        let active = run.state.activeEncounter
        return ((active?.itemIDs ?? []) + (active?.costlyItemIDs ?? [])).compactMap(run.content.item)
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
