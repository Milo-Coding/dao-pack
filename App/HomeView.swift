import GameCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("\(model.meta.insight) Insight", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
                Spacer()
                Button { model.screen = .themes } label: { Image(systemName: "paintpalette.fill") }
                    .accessibilityLabel("Themes")
                Button { model.screen = .settings } label: { Image(systemName: "gearshape.fill") }
                    .accessibilityLabel("Settings")
            }
            Spacer()
            Image(systemName: "backpack.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.accent)
            Text(GameCore.title)
                .font(.largeTitle.bold())
            Text("Arrange junk. Become legend.")
                .foregroundStyle(.secondary)
            if model.meta.runsFinished > 0 {
                Text("Runs \(model.meta.runsFinished) · Wins \(model.meta.victories) · Bosses \(model.meta.bossesDefeated) · Best Round \(model.meta.bestRound)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let error = model.loadError {
                Text(error).font(.caption).foregroundStyle(.red).padding()
            } else {
                if model.canCheckIn {
                    Button {
                        model.checkIn()
                    } label: {
                        Label("Daily Check-In: Day \(model.meta.nextCheckInDay)", systemImage: "gift.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.insight.opacity(0.8)))
                }
                if let round = model.savedRunRound {
                    Button("Continue Run (Round \(round))") { model.continueRun() }
                        .buttonStyle(PrimaryButtonStyle())
                }
                Button("New Run") { model.screen = .pathSelect }
                    .buttonStyle(PrimaryButtonStyle(color: model.savedRunRound == nil ? Theme.accent : Theme.panel))
                if model.savedRunRound != nil {
                    Text("A new Run abandons your saved one (it still pays partial Insight).")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                Button {
                    model.screen = .collection
                } label: {
                    Label("Collection Log", systemImage: "books.vertical.fill")
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
            }
            Spacer().frame(height: 12)
        }
        .padding(24)
        .sheet(item: Binding(get: { model.checkInResult.map(CheckInSheet.Item.init) },
                             set: { if $0 == nil { model.checkInResult = nil } })) { item in
            CheckInSheet(result: item.result).presentationDetents([.medium])
        }
    }
}

struct CheckInSheet: View {
    struct Item: Identifiable {
        let result: CheckInResult
        var id: Int { result.day }
    }

    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) var dismiss
    let result: CheckInResult

    var body: some View {
        VStack(spacing: 16) {
            Text("Daily Check-In").font(.title2.bold())
            HStack(spacing: 6) {
                ForEach(1...7, id: \.self) { day in
                    VStack(spacing: 4) {
                        Image(systemName: day == 7 ? "paintpalette.fill" : "sparkles")
                        Text("\(day)").font(.caption2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(day <= result.day ? Theme.insight.opacity(0.6) : Color.white.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 8))
                }
            }
            switch result.reward {
            case .insight(let amount):
                Text("Day \(result.day): +\(amount) Insight").font(.headline)
            case .cosmetic(let id):
                Text("Day \(result.day): new theme, \(model.content?.cosmetic(id)?.name ?? id)!").font(.headline)
                Button("Use it now") { model.selectTheme(id); dismiss() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            Text("Missing a day never resets your progress.").font(.caption).foregroundStyle(.secondary)
            Button("Nice") { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .presentationBackground(Theme.panel)
    }
}

struct PathSelectView: View {
    @EnvironmentObject var model: AppModel
    /// The Path whose details sheet is open (GDD 14j).
    @State private var detailsPath: PathDefinition?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                Text("Choose a Path").font(.title2.bold())
            }
            ForEach(model.content?.paths ?? []) { path in
                let unlocked = model.meta.isUnlocked(path)
                let selectable = unlocked && path.playable
                Button {
                    detailsPath = path
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            PixelSprite(character: SpriteSheet.cultivatorID(path: path.id), pose: .idleShop).frame(width: 36, height: 36)
                            Text(path.name).font(.headline)
                            Spacer()
                            if !unlocked {
                                Label("\(model.meta.bossesDefeated)/\(path.unlockAfterBosses) Bosses", systemImage: "lock.fill")
                                    .font(.caption).foregroundStyle(.secondary)
                            } else if !path.playable {
                                Label("Unlocked · coming in a later update", systemImage: "hourglass")
                                    .font(.caption).foregroundStyle(Theme.insight)
                            }
                        }
                        Text("Boosts \(path.boostedType.rawValue.capitalized) Items").font(.caption).foregroundStyle(Theme.accent)
                        Text(path.rule).font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                    .opacity(selectable ? 1 : 0.45)
                }
                .buttonStyle(.plain)
            }
            Text("Paths unlock as you defeat Bosses, across all your Runs.")
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .sheet(item: $detailsPath) { path in PathDetailsView(path: path) }
    }
}
