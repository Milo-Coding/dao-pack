import SwiftUI

@main
struct DaoPackApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch model.screen {
            case .home: HomeView()
            case .pathSelect: PathSelectView()
            case .run: RunView()
            case .collection: CollectionLogView()
            case .settings: SettingsView()
            case .wardrobe: WardrobeView()
            case .fateLots: FateLotView()
            }
        }
        .overlay(alignment: .top) { ToastView() }
        .tint(Theme.accent)
        // Theme colors are read from Theme.palette, so redraw everything when it changes.
        .id(model.themeID)
    }
}

struct ToastView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let text = model.toast {
            Text(text)
                .font(.subheadline.bold())
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task(id: text) {
                    try? await Task.sleep(nanoseconds: 1_600_000_000)
                    withAnimation { model.toast = nil }
                }
        }
    }
}

/// Picks the screen for the Run's phase.
struct RunView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let run = model.run {
            if let map = model.regionMap, model.battle == nil {
                RegionMapView(run: run, walking: map.walking) { model.closeRegionMap() }
            } else if let battle = model.battle {
                BattleView(run: run, report: battle.report, backpack: battle.backpack, startTick: battle.startTick)
            } else {
                switch run.state.phase {
                case .shop: RoundView(run: run)
                case .breakthrough(let offers): BreakthroughView(run: run, offers: offers)
                case .encounter: EncounterView(run: run)
                case .pavilion: RoundView(run: run) // only old saves, moved on when loaded
                case .victory: VictoryView(run: run)
                case .defeat, .cashedOut: SummaryView(run: run)
                }
            }
        }
    }
}
