import Foundation
import GameCore
import SwiftUI

/// Holds the current Run and the meta progress, and forwards player actions to GameCore.
/// No game rules here.
@MainActor
final class AppModel: ObservableObject {
    enum Screen { case home, pathSelect, run, collection, themes }

    let content: ContentLibrary?
    let loadError: String?

    @Published private(set) var run: Run?
    @Published private(set) var meta = MetaProgress()
    @Published var screen: Screen = .home
    /// The battle being played back, with the Backpack as it was when the battle started.
    @Published private(set) var battle: (report: BattleReport, backpack: Backpack)?
    /// Insight paid for the Run that just ended, shown on the Run Summary.
    @Published private(set) var lastRewards: RunRewards?
    @Published var checkInResult: CheckInResult?
    @Published var toast: String?

    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    private var saveURL: URL { documents.appendingPathComponent("run.json") }
    private var metaURL: URL { documents.appendingPathComponent("meta.json") }

    init() {
        do {
            guard let url = Bundle.main.url(forResource: "Content", withExtension: nil) else {
                throw ContentError.missingFile("Content folder in app bundle")
            }
            content = try ContentLibrary.load(from: url)
            loadError = nil
        } catch {
            content = nil
            loadError = "\(error)"
        }
        if let data = try? Data(contentsOf: metaURL), let loaded = try? MetaSave.decode(data) {
            meta = loaded
        }
        applyTheme()
    }

    // MARK: Save and resume

    var savedRunRound: Int? {
        guard let content, let state = loadSave() else { return nil }
        return Run(content: content, state: state).isOver ? nil : state.round
    }

    private func loadSave() -> RunState? {
        guard let data = try? Data(contentsOf: saveURL) else { return nil }
        return try? RunSave.decode(data)
    }

    private func save() {
        guard let run else { return }
        if let data = try? RunSave.encode(run.state) { try? data.write(to: saveURL, options: .atomic) }
    }

    private func saveMeta() {
        if let data = try? MetaSave.encode(meta) { try? data.write(to: metaURL, options: .atomic) }
    }

    func continueRun() {
        guard let content, let state = loadSave() else { return }
        run = Run(content: content, state: state)
        screen = .run
    }

    func startRun(pathID: String) {
        guard let content else { return }
        // A saved Run that is replaced counts as abandoned and pays partial rewards (GDD section 2).
        if let old = loadSave(), !Run(content: content, state: old).isOver {
            let rewards = meta.recordRun(old, ending: .abandoned, content: content)
            if rewards.total > 0 { toast = "Abandoned Run paid \(rewards.total) Insight" }
        }
        // Picking the seed is the only system randomness; everything after uses the Run's generator.
        run = Run(content: content, seed: UInt64.random(in: 1...999_999_999), pathID: pathID,
                  unlockedItemIDs: meta.availableItemIDs(content))
        lastRewards = nil
        save()
        saveMeta()
        screen = .run
    }

    func leaveRun() {
        if run?.isOver ?? false { try? FileManager.default.removeItem(at: saveURL) }
        run = nil
        battle = nil
        screen = .home
    }

    // MARK: Run actions

    private func perform(_ action: (inout Run) throws -> Void) -> Bool {
        guard var current = run else { return false }
        do {
            try action(&current)
            run = current
            save()
            return true
        } catch let error as RunError {
            show(error)
            return false
        } catch {
            toast = "\(error)"
            return false
        }
    }

    private func show(_ error: RunError) {
        Haptics.warning()
        switch error {
        case .notEnoughSpiritStones: toast = "Not enough Spirit Stones"
        case .noRoom: toast = "No room in the Backpack"
        case .blocked: toast = "It doesn't fit there"
        case .soldOut: toast = "Already bought"
        default: toast = "Can't do that now"
        }
    }

    func buy(slot: Int) {
        guard let content, let offer = run?.state.shop[safe: slot] ?? nil else { return }
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.buy(slot: slot) }) else { return }
        let discovered = meta.recordPurchase(offer.itemID, tier: offer.tier, content: content)
        if announce(refinements) { return }
        saveMeta()
        if discovered > 0, let item = content.item(offer.itemID) {
            Haptics.success()
            toast = "Discovered \(item.name)! +\(discovered) Insight"
        } else {
            Haptics.light()
        }
    }

    /// Records Refinements in the Collection Log and shows the most notable one.
    /// Returns false if there were none.
    @discardableResult
    private func announce(_ refinements: [RefinementEvent]) -> Bool {
        guard let content, let last = refinements.last else { return false }
        let insight = meta.record(refinements, content: content)
        saveMeta()
        Haptics.success()
        if let r = refinements.last(where: { $0.recipeID != nil }), let item = content.item(r.itemID) {
            toast = insight > 0 ? "New Recipe: \(item.name)! +\(insight) Insight" : "Crafted \(item.name)!"
        } else if let item = content.item(last.itemID) {
            toast = "Refined \(item.name) to Tier \(last.newTier)!"
        }
        return true
    }

    func sell(_ id: Int) { if perform({ try $0.sell(id) }) { Haptics.light() } }
    func reroll() { if perform({ try $0.reroll() }) { Haptics.light() } }

    func rotate(_ id: Int) {
        var refinements: [RefinementEvent] = []
        if perform({ refinements = try $0.rotate(id) }), !announce(refinements) { Haptics.light() }
    }

    func move(_ id: Int, to origin: Cell) {
        var refinements: [RefinementEvent] = []
        if perform({ refinements = try $0.move(id, to: origin) }), !announce(refinements) { Haptics.light() }
    }
    func chooseBoon(_ id: String) { if perform({ try $0.chooseBoon(id) }) { Haptics.success() } }

    func fight() {
        guard let content, let before = run?.state.backpack else { return }
        var report: BattleReport?
        guard perform({ report = try $0.fight() }), let report, let run else { return }
        battle = (report, before)
        if run.isOver {
            lastRewards = meta.recordRun(run.state, ending: run.state.phase == .victory ? .victory : .defeat,
                                         content: content)
            saveMeta()
        }
    }

    func finishBattle() { battle = nil }

    // MARK: Meta actions

    /// Today as a day number in the device's calendar. The only clock read, and it stays in the app.
    private var today: Int { Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0 }

    var canCheckIn: Bool { meta.canCheckIn(today: today) }

    func checkIn() {
        guard let content, let result = meta.checkIn(today: today, content: content) else { return }
        saveMeta()
        Haptics.success()
        checkInResult = result
    }

    func unlock(_ itemID: String) {
        guard let content else { return }
        do {
            try meta.unlock(itemID, content: content)
            saveMeta()
            Haptics.success()
            toast = "\(content.item(itemID)?.name ?? "Item") now appears in the shop"
        } catch MetaError.pathLocked {
            Haptics.warning()
            toast = "Unlock its Path first"
        } catch {
            Haptics.warning()
            toast = "Not enough Insight"
        }
    }

    func selectTheme(_ id: String) {
        guard let content, (try? meta.select(cosmetic: id, content: content)) != nil else { return }
        saveMeta()
        applyTheme()
        Haptics.light()
    }

    /// Changes when the theme does; RootView uses it as an id to redraw everything.
    @Published private(set) var themeID = ""

    private func applyTheme() {
        guard let content else { return }
        Theme.palette = meta.activeCosmetic(content)
        themeID = Theme.palette?.id ?? ""
    }
}
