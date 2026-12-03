import GameCore
import SwiftUI

/// The Sect sheet on Sect Select (GDD 11, 14y): it opens on Cultivator Select, and picking a
/// Cultivator shows the Sect's details for them (Info and Stats tabs) with Begin Run. A locked
/// Sect shows its unlock progress instead. A Random Sect pick opens straight on the details of the
/// Cultivator the seed picked. Everything shown comes from GameCore.
struct PathDetailsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let path: PathDefinition
    /// Set when the Random Sect card picked this Sect: the Run begins with the seed that picked it.
    var randomSeed: UInt64? = nil

    enum Tab: String, CaseIterable { case info = "Info", stats = "Stats" }
    @State private var tab: Tab = .info
    /// The Cultivator whose details are shown; nil shows Cultivator Select.
    @State private var chosenID: String?

    /// The Random Sect pick's Cultivator, chosen from the same seed.
    private var randomCultivator: CultivatorDefinition? {
        guard let randomSeed, let content = model.content else { return nil }
        return model.meta.randomCultivator(path: path.id, seed: randomSeed, content: content)
    }

    var body: some View {
        Group {
            if let id = chosenID, let cultivator = model.content?.cultivator(id) {
                details(cultivator)
            } else {
                CultivatorSelectView(path: path) { dismiss() } choose: { cultivator in
                    tab = .info
                    chosenID = cultivator.id
                }
            }
        }
        .padding()
        .presentationDetents([.large])
        .presentationBackground(Theme.panel)
        .onAppear { if chosenID == nil { chosenID = randomCultivator?.id } }
    }

    private func details(_ cultivator: CultivatorDefinition) -> some View {
        let isRandomPick = randomSeed != nil && cultivator.id == randomCultivator?.id
        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button { chosenID = nil } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back to the \(path.name) Cultivators")
                PixelSprite(character: model.sprite(cultivator), pose: .idleShop)
                    .frame(width: 72, height: 72)
                VStack(alignment: .leading, spacing: 4) {
                    if isRandomPick {
                        Label("Random pick", systemImage: "dice.fill")
                            .font(.caption.bold()).foregroundStyle(Theme.insight)
                    }
                    Text(cultivator.name).font(.title2.bold())
                    Text("\(path.name) Sect").font(.subheadline.bold()).foregroundStyle(.secondary)
                    Label("Boosts \(path.boostedType.rawValue.capitalized) Items", systemImage: Theme.symbol(path.boostedType))
                        .font(.caption).foregroundStyle(Theme.accent)
                }
                Spacer()
            }
            SkinPicker(cultivator: cultivator)
            Picker("Tab", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            ScrollView {
                if let content = model.content {
                    switch tab {
                    case .info: PathInfoTab(path: path, content: content)
                    case .stats: PathStatsTab(stats: content.forCultivator(cultivator).startingStats(pathID: path.id))
                    }
                }
            }
            footer(cultivator, seed: isRandomPick ? randomSeed : nil)
        }
    }

    @ViewBuilder
    private func footer(_ cultivator: CultivatorDefinition, seed: UInt64?) -> some View {
        if !model.meta.isUnlocked(path) {
            PathLockLabel(path: path)
        } else if !path.playable {
            Label("Unlocked · coming in a later update", systemImage: "hourglass")
                .font(.subheadline).foregroundStyle(Theme.insight)
                .padding(.vertical, 12)
        } else {
            Button("Begin Run as \(cultivator.name)") {
                dismiss()
                model.startRun(pathID: path.id, cultivatorID: cultivator.id, seed: seed)
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }
}

/// How far a locked Sect is from unlocking.
struct PathLockLabel: View {
    @EnvironmentObject var model: AppModel
    let path: PathDefinition

    var body: some View {
        Label("Defeat \(path.unlockAfterBosses) Bosses to unlock · \(model.meta.bossesDefeated)/\(path.unlockAfterBosses)",
              systemImage: "lock.fill")
            .font(.subheadline).foregroundStyle(.secondary)
            .padding(.vertical, 12)
    }
}

/// How the Sect's grid rule works, with its worked example Backpack.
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
