import GameCore
import SwiftUI

/// The Path details sheet on Path Select (GDD 14j, 14y): the Info and Stats tabs, then Choose
/// Cultivator, or the unlock progress for a locked Path. A Random Path pick begins its Run here
/// with the Cultivator the seed picked. Everything shown comes from GameCore.
struct PathDetailsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let path: PathDefinition
    /// Set when the Random Path card picked this Path: the Run begins with the seed that picked it.
    var randomSeed: UInt64? = nil

    enum Tab: String, CaseIterable { case info = "Info", stats = "Stats" }
    @State private var tab: Tab = .info
    /// True while Cultivator Select is shown in place of the details.
    @State private var choosing = false

    /// The Random Path pick's Cultivator, chosen from the same seed.
    private var randomCultivator: CultivatorDefinition? {
        guard let randomSeed, let content = model.content else { return nil }
        return model.meta.randomCultivator(path: path.id, seed: randomSeed, content: content)
    }

    var body: some View {
        Group {
            if choosing {
                CultivatorSelectView(path: path) { choosing = false } begin: { cultivator in
                    dismiss()
                    model.startRun(pathID: path.id, cultivatorID: cultivator.id)
                }
            } else {
                details
            }
        }
        .padding()
        .presentationDetents([.large])
        .presentationBackground(Theme.panel)
    }

    private var details: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                PixelSprite(character: randomCultivator?.sprite ?? model.cultivatorSprite(path: path.id), pose: .idleShop)
                    .frame(width: 72, height: 72)
                VStack(alignment: .leading, spacing: 4) {
                    if randomSeed != nil {
                        Label("Random pick\(randomCultivator.map { ": \($0.name)" } ?? "")", systemImage: "dice.fill")
                            .font(.caption.bold()).foregroundStyle(Theme.insight)
                    }
                    Text("\(path.name) Path").font(.title2.bold())
                    Label("Boosts \(path.boostedType.rawValue.capitalized) Items", systemImage: Theme.symbol(path.boostedType))
                        .font(.caption).foregroundStyle(Theme.accent)
                }
                Spacer()
            }
            Picker("Tab", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            ScrollView {
                if let content = model.content {
                    switch tab {
                    case .info: PathInfoTab(path: path, content: content)
                    case .stats: PathStatsTab(stats: content.startingStats(pathID: path.id))
                    }
                }
            }
            footer
        }
    }

    @ViewBuilder
    private var footer: some View {
        if !model.meta.isUnlocked(path) {
            Label("Defeat \(path.unlockAfterBosses) Bosses to unlock · \(model.meta.bossesDefeated)/\(path.unlockAfterBosses)",
                  systemImage: "lock.fill")
                .font(.subheadline).foregroundStyle(.secondary)
                .padding(.vertical, 12)
        } else if !path.playable {
            Label("Unlocked · coming in a later update", systemImage: "hourglass")
                .font(.subheadline).foregroundStyle(Theme.insight)
                .padding(.vertical, 12)
        } else {
            if let randomSeed, let cultivator = randomCultivator {
                Button("Begin Run as \(cultivator.name)") {
                    dismiss()
                    model.startRun(pathID: path.id, cultivatorID: cultivator.id, seed: randomSeed)
                }
                .buttonStyle(PrimaryButtonStyle())
            } else {
                Button("Choose Cultivator") { choosing = true }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }
}

/// How the Path's grid rule works, with its worked example Backpack.
private struct PathInfoTab: View {
    let path: PathDefinition
    let content: ContentLibrary

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let details = path.details {
                section("Grid rule", details.rule)
                section("\(path.boostedType.rawValue.capitalized) Items",
                        details.boostedType + (content.typePowerPercent(path) > 0 ? " +\(Int(content.typePowerPercent(path)))% power." : ""))
                if let showcase = content.showcase(pathID: path.id) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Example").font(.headline)
                        BackpackView(backpack: showcase.backpack, content: content,
                                     cooldownFill: showcase.headStart, glowing: showcase.highlighted)
                            .frame(maxHeight: 260)
                            .allowsHitTesting(false)
                        Text(details.example.caption).font(.caption).foregroundStyle(.secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Tips").font(.headline)
                    ForEach(details.tips, id: \.self) { tip in
                        Label(tip, systemImage: "sparkle").font(.subheadline)
                    }
                }
            } else {
                section("Grid rule", path.rule)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(text).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

/// The Cultivator's starting numbers and how the Backpack grows.
private struct PathStatsTab: View {
    let stats: PathStartingStats

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(spacing: 8) {
                row("Max health", "\(stats.maxHealth)", "heart.fill", .red)
                row("Spirit Stones", "\(stats.spiritStones)", "diamond.fill", Theme.stone)
                row("Storage Ring slots", "\(stats.storageRingSlots)", "circle.dashed", .white)
                row("Free rerolls per Round", "\(stats.freeRerollsPerRound)", "arrow.triangle.2.circlepath", .white)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Backpack").font(.headline)
                grid.frame(maxHeight: 220).frame(maxWidth: .infinity)
                HStack(spacing: 12) {
                    legend(startColor, "Start: \(stats.startingCells.count) cells")
                    ForEach(stats.breakthroughCells.indices, id: \.self) { i in
                        legend(breakthroughColor(i), "Breakthrough \(i + 1): +\(stats.breakthroughCells[i].count)")
                    }
                }
                .font(.caption)
            }
        }
    }

    private var grid: some View {
        Canvas { context, size in
            let cell = min(size.width / CGFloat(stats.columns), size.height / CGFloat(stats.rows))
            let ox = (size.width - cell * CGFloat(stats.columns)) / 2
            for row in 0..<stats.rows {
                for column in 0..<stats.columns {
                    let c = Cell(column, row)
                    let rect = CGRect(x: ox + CGFloat(column) * cell + 1.5, y: CGFloat(row) * cell + 1.5,
                                      width: cell - 3, height: cell - 3)
                    let color: Color
                    if stats.startingCells.contains(c) {
                        color = startColor
                    } else if let i = stats.breakthroughCells.firstIndex(where: { $0.contains(c) }) {
                        color = breakthroughColor(i)
                    } else {
                        color = Theme.lockedCell
                    }
                    context.fill(Path(roundedRect: rect, cornerRadius: 5), with: .color(color))
                }
            }
        }
        .aspectRatio(CGFloat(stats.columns) / CGFloat(stats.rows), contentMode: .fit)
        .accessibilityLabel("Backpack: \(stats.startingCells.count) cells at the start")
    }

    private var startColor: Color { Theme.accent.opacity(0.55) }

    private func breakthroughColor(_ index: Int) -> Color {
        [Theme.incoming, Theme.insight, Theme.outgoing][index % 3].opacity(0.45)
    }

    private func row(_ title: String, _ value: String, _ symbol: String, _ color: Color) -> some View {
        HStack {
            Label(title, systemImage: symbol).foregroundStyle(color)
            Spacer()
            Text(value).font(.headline.monospacedDigit())
        }
        .font(.subheadline)
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 12, height: 12)
            Text(text).foregroundStyle(.secondary)
        }
    }
}
