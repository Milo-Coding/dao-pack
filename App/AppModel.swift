import Foundation
import GameCore
import SwiftUI

/// Holds the current Run and forwards player actions to GameCore. No game rules here.
@MainActor
final class AppModel: ObservableObject {
    enum Screen { case home, pathSelect, run }

    let content: ContentLibrary?
    let loadError: String?

    @Published private(set) var run: Run?
    @Published var screen: Screen = .home
    /// The battle being played back, with the Backpack as it was when the battle started.
    @Published private(set) var battle: (report: BattleReport, backpack: Backpack)?
    @Published var toast: String?

    private let saveURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("run.json")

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
    }

    // MARK: Save and resume

    var savedRunRound: Int? {
        guard let content, let state = loadSave(content) else { return nil }
        return Run(content: content, state: state).isOver ? nil : state.round
    }

    private func loadSave(_ content: ContentLibrary) -> RunState? {
        guard let data = try? Data(contentsOf: saveURL) else { return nil }
        return try? RunSave.decode(data)
    }

    private func save() {
        guard let run else { return }
        if let data = try? RunSave.encode(run.state) { try? data.write(to: saveURL, options: .atomic) }
    }

    func continueRun() {
        guard let content, let state = loadSave(content) else { return }
        run = Run(content: content, state: state)
        screen = .run
    }

    func startRun(pathID: String) {
        guard let content else { return }
        // Picking the seed is the only system randomness; everything after uses the Run's generator.
        run = Run(content: content, seed: UInt64.random(in: 1...999_999_999), pathID: pathID)
        save()
        screen = .run
    }

    func leaveRun() {
        if run?.isOver ?? false { try? FileManager.default.removeItem(at: saveURL) }
        run = nil
        battle = nil
        screen = .home
    }

    // MARK: Actions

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
        var refinements: [RefinementEvent] = []
        if perform({ refinements = try $0.buy(slot: slot) }) {
            if let r = refinements.last, let item = content?.item(r.itemID) {
                Haptics.success()
                toast = "Refined \(item.name) to Tier \(r.newTier)!"
            } else {
                Haptics.light()
            }
        }
    }

    func sell(_ id: Int) { if perform({ try $0.sell(id) }) { Haptics.light() } }
    func reroll() { if perform({ try $0.reroll() }) { Haptics.light() } }
    func rotate(_ id: Int) { if perform({ try $0.rotate(id) }) { Haptics.light() } }
    func move(_ id: Int, to origin: Cell) { if perform({ try $0.move(id, to: origin) }) { Haptics.light() } }
    func chooseBoon(_ id: String) { if perform({ try $0.chooseBoon(id) }) { Haptics.success() } }

    func fight() {
        guard let before = run?.state.backpack else { return }
        var report: BattleReport?
        if perform({ report = try $0.fight() }), let report {
            battle = (report, before)
        }
    }

    func finishBattle() { battle = nil }
}
