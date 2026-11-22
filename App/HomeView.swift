import GameCore
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "backpack.fill")
                .font(.system(size: 64))
                .foregroundStyle(.orange)
            Text(GameCore.title)
                .font(.largeTitle.bold())
            Text("Arrange junk. Become legend.")
                .foregroundStyle(.secondary)
            Spacer()
            if let error = model.loadError {
                Text(error).font(.caption).foregroundStyle(.red).padding()
            } else {
                if let round = model.savedRunRound {
                    Button("Continue Run (Round \(round))") { model.continueRun() }
                        .buttonStyle(PrimaryButtonStyle(color: .orange))
                }
                Button("New Run") { model.screen = .pathSelect }
                    .buttonStyle(PrimaryButtonStyle(color: model.savedRunRound == nil ? .orange : Theme.panel))
                if model.savedRunRound != nil {
                    Text("Starting a new Run replaces your saved one.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer().frame(height: 20)
        }
        .padding(24)
    }
}

struct PathSelectView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                Text("Choose a Path").font(.title2.bold())
            }
            ForEach(model.content?.paths ?? []) { path in
                Button {
                    model.startRun(pathID: path.id)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(path.name).font(.headline)
                            Spacer()
                            if !path.playable {
                                Label("Unlocks after \(path.unlockAfterRuns) Runs", systemImage: "lock.fill")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Text("Boosts \(path.boostedType.rawValue.capitalized) Items").font(.caption).foregroundStyle(.orange)
                        Text(path.rule).font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                    .opacity(path.playable ? 1 : 0.45)
                }
                .buttonStyle(.plain)
                .disabled(!path.playable)
            }
            Spacer()
        }
        .padding()
    }
}
