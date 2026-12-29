import GameCore
import SwiftUI

/// A Fortuitous Encounter: the one Round in each Region with no battle (GDD 14k). Every option
/// says what it costs and its odds.
struct EncounterView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    /// The Item info overlay's back trail; empty while it is closed.
    @State private var trail: [CodexPage] = []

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
                }
                .scenePanel()
                TutorialBanner()
                ForEach(model.encounterOptions) { optionCard($0) }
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
        .overlay { if !trail.isEmpty { itemInfo } }
    }

    /// One option: tap it to choose it. An option that gives an Item shows it at the side, and
    /// tapping that opens the Item info overlay instead, even while the option is blocked.
    private func optionCard(_ option: EncounterOption) -> some View {
        let text = model.text(of: option)
        return HStack(spacing: 0) {
            if let def = run.encounterItem(option.choice) {
                Button { Haptics.light(); trail = [.item(def.id)] } label: {
                    VStack(spacing: 4) {
                        ItemIcon(def: def).frame(width: 44, height: 44)
                        Label("Info", systemImage: "info.circle").font(.caption2.bold()).foregroundStyle(Theme.accent)
                    }
                    .padding(.leading, 12).padding(.vertical, 8)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("What \(def.name) does")
            }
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
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(option.blocked != nil)
            .opacity(option.blocked == nil ? 1 : 0.5)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(option.lethal ? Color.red : .clear, lineWidth: 2))
    }

    /// The Item info overlay, closed by tapping outside it (GDD 14k).
    private var itemInfo: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { trail = [] }
            ItemOverlay(run: run, root: nil, trail: $trail)
                .frame(height: 460)
                .padding(.horizontal, 8)
        }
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
