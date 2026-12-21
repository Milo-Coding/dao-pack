import GameCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("\(model.meta.insight) Insight", systemImage: "sparkles")
                    .font(.headline).foregroundStyle(Theme.insight)
                Label("\(model.meta.jade) Jade", systemImage: Theme.jadeSymbol)
                    .font(.headline).foregroundStyle(Theme.jade)
                    .accessibilityLabel("\(model.meta.jade) Immortal Jade")
                Spacer()
                Button { model.screen = .settings } label: { Image(systemName: "gearshape.fill") }
                    .accessibilityLabel("Settings")
            }
            // The sect gate behind is the title screen's picture (GDD 14af), so nothing covers it.
            Text(GameCore.title)
                .font(.system(size: 44, weight: .bold))
                .sceneEdge()
            Text("Arrange junk. Become legend.")
                .foregroundStyle(.white.opacity(0.9))
                .sceneEdge()
            Spacer()
            if model.meta.runsFinished > 0 {
                Text("Runs \(model.meta.runsFinished) · Wins \(model.meta.victories) · Bosses \(model.meta.bossesDefeated) · Best Round \(model.meta.bestRound)")
                    .font(.caption).foregroundStyle(.white.opacity(0.9)).sceneEdge()
            }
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
                        .font(.caption).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center).sceneEdge()
                }
                Button {
                    model.screen = .collection
                } label: {
                    Label("Collection Log", systemImage: "books.vertical.fill")
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                if model.content?.balance.fateLot != nil {
                    Button {
                        model.screen = .fateLots
                    } label: {
                        Label("Fate Lots", systemImage: "seal")
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                }
                if !(model.content?.skins.isEmpty ?? true) || !(model.content?.cosmetics.isEmpty ?? true) {
                    Button {
                        model.screen = .wardrobe
                    } label: {
                        Label("Wardrobe", systemImage: "tshirt.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                }
            }
            Spacer().frame(height: 12)
        }
        .padding(24)
        .alert("Continue your Run?", isPresented: $model.askToContinue) {
            Button("Continue") { model.continueRun() }
            Button("Not now", role: .cancel) {}
        } message: {
            if let round = model.savedRunRound {
                Text(model.savedRunIsMidFight ? "Your fight is paused where you left it." : "You were on Round \(round).")
            }
        }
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
                ForEach(Array((model.content?.balance.checkInRewards ?? []).enumerated()), id: \.offset) { index, reward in
                    let day = index + 1
                    VStack(spacing: 4) {
                        Image(systemName: Self.symbol(reward)).foregroundStyle(Self.color(reward))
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
            case .jade(let amount):
                Text("Day \(result.day): +\(amount) Immortal Jade").font(.headline)
            case .fateLot(let count):
                Text("Day \(result.day): \(count == 1 ? "a free Fate Lot" : "\(count) free Fate Lots")!").font(.headline)
                Button("Draw it now") { dismiss(); model.screen = .fateLots }
                    .buttonStyle(PrimaryButtonStyle())
            }
            Text("Missing a day never resets your progress.").font(.caption).foregroundStyle(.secondary)
            Button("Nice") { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .presentationBackground(Theme.panel)
    }

    static func symbol(_ reward: CheckInReward) -> String {
        switch reward {
        case .insight: return "sparkles"
        case .jade: return Theme.jadeSymbol
        case .fateLot: return "seal"
        }
    }

    static func color(_ reward: CheckInReward) -> Color {
        switch reward {
        case .insight: return Theme.insight
        case .jade: return Theme.jade
        case .fateLot: return Theme.accent
        }
    }
}

struct PathSelectView: View {
    @EnvironmentObject var model: AppModel
    /// The Sect whose details sheet is open (GDD 14j).
    @State private var detailsPath: PathDefinition?
    /// The seed the Random Sect card picked `detailsPath` with, or nil for a Sect tapped directly.
    @State private var randomSeed: UInt64?
    /// The Cultivator shown on the Random Sect card while it shuffles.
    @State private var shuffleIndex = 0
    @State private var shuffling = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                Text("Choose a Sect").font(.title2.bold())
            }
            // Scrolls, so each Sect's whole grid rule shows on any screen size.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    randomCard
                    ForEach(model.content?.paths ?? []) { path in
                        let unlocked = model.meta.isUnlocked(path)
                        let selectable = unlocked && path.playable
                        Button {
                            randomSeed = nil
                            detailsPath = path
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    PixelSprite(character: model.cultivatorSprite(path: path.id), pose: .idleShop).frame(width: 36, height: 36)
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
                    Text("Sects unlock as you defeat Bosses, across all your Runs.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .sheet(item: $detailsPath) { path in PathDetailsView(path: path, randomSeed: randomSeed) }
    }

    /// The Random Sect card (GDD 14k): picks among unlocked Sects with the new Run's seed, shuffles
    /// through the Cultivators for a moment, then opens the picked Sect's details sheet.
    private var randomCard: some View {
        let startable = model.content.map { model.meta.startablePaths($0) } ?? []
        let shown = startable.isEmpty ? nil : startable[shuffleIndex % startable.count]
        return Button(action: pickRandomPath) {
            HStack(spacing: 12) {
                ZStack {
                    if let shown {
                        PixelSprite(character: model.cultivatorSprite(path: shown.id), pose: .idleShop)
                    }
                    if !shuffling {
                        Image(systemName: "questionmark").font(.title3.bold()).foregroundStyle(.white)
                            .shadow(color: .black, radius: 2)
                    }
                }
                .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text(shuffling ? (shown?.name ?? "") : "Random Sect").font(.headline)
                    Text(startable.count == 1 ? "Only 1 Sect is unlocked so far"
                                              : "Any of your \(startable.count) unlocked Sects")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "dice.fill").font(.title2).foregroundStyle(Theme.insight)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.insight.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
        }
        .buttonStyle(.plain)
        .disabled(startable.isEmpty || shuffling)
    }

    private func pickRandomPath() {
        guard let content = model.content else { return }
        let seed = model.newRunSeed()
        guard let picked = model.meta.randomPath(seed: seed, content: content) else { return }
        let startable = model.meta.startablePaths(content)
        let target = startable.firstIndex(of: picked) ?? 0
        shuffling = true
        Task { @MainActor in
            // A short shuffle that slows down and lands on the pick.
            let steps = startable.count > 1 ? 2 * startable.count + target : 1
            for step in 0..<steps {
                shuffleIndex = step
                Sound.shared.play(.rotate)
                try? await Task.sleep(for: .milliseconds(70 + step * 18))
            }
            shuffleIndex = target
            Haptics.light()
            try? await Task.sleep(for: .milliseconds(250))
            shuffling = false
            randomSeed = seed
            detailsPath = picked
        }
    }
}
