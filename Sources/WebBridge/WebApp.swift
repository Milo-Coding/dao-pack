#if os(WASI)
import FoundationEssentials
#else
import Foundation
#endif
import GameCore

/// The web app's model: the same job as the iOS app's `AppModel`, without SwiftUI. It holds the
/// Run and the meta progress, forwards the page's actions to GameCore and reports what to save,
/// what to play and what to show. No game rules here (ADR 0001, ADR 0014).
///
/// The page owns the browser: it passes saved files in, writes the files this hands back, plays
/// the sounds it names and draws the state it returns.
public final class WebApp {
    public enum Screen: String { case home, pathSelect, run, collection, settings, wardrobe, fateLots }

    /// Save file names, the same as the iOS app's (in browser storage instead of Documents).
    public enum File: String, CaseIterable {
        case run = "run.json", meta = "meta.json", settings = "settings.json", battle = "battle.json"
    }

    let content: ContentLibrary
    let sounds: SoundBank?

    var run: Run?
    var meta = MetaProgress()
    var settings = Settings()
    var screen: Screen = .home
    /// The battle being played back, with the Backpack as it was when it started and the tick
    /// to start from (above 0 when a fight resumes after the page was closed, GDD 14o).
    var battle: (report: BattleReport, backpack: Backpack, startTick: Double)?
    var battleMusic: SoundBank.Track.BattleMusic = .none
    var askToContinue = false
    /// The Region Map is up: walking to the next node, or opened from the Round header.
    var regionMap: Bool?
    var lastRewards: RunRewards?
    var checkInResult: CheckInResult?
    var fateLotResult: FateLotResult?
    var toast: String?
    var lastGains = MetaGains()

    /// The saved files as the page last knew them.
    var files: [File: String] = [:]
    /// Files to write (a value) or delete (nil) once this call returns.
    var writes: [File: String?] = [:]
    /// Sound effects to play once this call returns.
    var effects: [String] = []
    /// A haptic for the page to try (vibration where the browser has it).
    var haptic: String?
    /// Today's day number, from the page's clock. The only clock read, and it stays outside GameCore.
    var today = 0

    /// Loads content from the files the page fetched, keyed by name (`items.json`, ...), and the
    /// saved files.
    public init(contentFiles: [String: Data], saves: [String: String], today: Int) throws {
        content = try ContentLibrary.load { contentFiles[$0] }
        sounds = contentFiles["sounds.json"].flatMap { try? JSONDecoder().decode(SoundBank.self, from: $0) }
        self.today = today
        for file in File.allCases { files[file] = saves[file.rawValue] }
        if let text = files[.meta], let loaded = try? MetaSave.decode(Data(text.utf8)) { meta = loaded }
        if let text = files[.settings], let loaded = try? SettingsSave.decode(Data(text.utf8)) {
            settings = loaded
        } else if meta.runsFinished > 0 {
            // A player from before the tutorial existed has no need of the guided Run.
            settings.guidedRunDone = true
        }
        abandonOutdatedSave()
        askToContinue = savedRunRound != nil
    }

    // MARK: Files

    private func write(_ file: File, _ data: Data?) {
        let text = data.map { String(decoding: $0, as: UTF8.self) }
        files[file] = text
        writes[file] = .some(text)
    }

    private func remove(_ file: File) {
        files[file] = nil
        writes[file] = .some(nil)
    }

    private func data(_ file: File) -> Data? { files[file].map { Data($0.utf8) } }

    func play(_ effect: SoundBank.Effect) { if settings.soundEffects { effects.append(effect.rawValue) } }

    // MARK: Music

    /// The track the page should be playing: Menu outside a Run, during one the phase decides
    /// (GDD 14j). Nil for silence.
    var musicTrack: String? {
        guard settings.music else { return nil }
        let track: SoundBank.Track?
        if screen == .run, let run {
            let boss = battle?.report.enemies.contains { content.enemy($0.enemyID)?.boss ?? false } ?? false
            track = SoundBank.Track.during(run.state.phase, battle: battleMusic, region: run.region?.id, bossBattle: boss)
        } else {
            track = .menu
        }
        return track.flatMap { sounds?.playable($0)?.track.rawValue ?? $0.rawValue }
    }

    func battleEnded() { battleMusic = .finished }

    // MARK: Save and resume

    var savedRunRound: Int? {
        guard let state = loadSave() else { return nil }
        if let playback = pendingPlayback(for: state) { return playback.foughtRound(in: state) }
        return Run(content: content, state: state).isOver ? nil : state.round
    }

    var savedRunIsMidFight: Bool {
        guard let state = loadSave() else { return false }
        return pendingPlayback(for: state) != nil
    }

    private func pendingPlayback(for state: RunState) -> BattlePlayback? {
        guard let data = data(.battle), let playback = try? BattlePlayback.decode(data), playback.resumes(state) else { return nil }
        return playback
    }

    /// The page was hidden partway through a fight: keeps where the playback stands, so a
    /// closed page resumes the fight paused (GDD 14o).
    func pauseBattle(at tick: Double) {
        guard let run, let battle else { return }
        guard tick < Double(battle.report.ticks) else { return clearPlayback() }
        let playback = BattlePlayback(seed: run.state.seed, round: run.state.round, tick: tick,
                                      report: battle.report, backpack: battle.backpack, rewards: lastRewards)
        write(.battle, try? playback.encode())
    }

    private func loadSave() -> RunState? {
        guard let data = data(.run) else { return nil }
        return try? RunSave.decode(data)
    }

    private func abandonOutdatedSave() {
        guard let data = data(.run), case .outdated(let old)? = try? RunSave.load(data) else { return }
        remove(.run)
        guard let old, !Run(content: content, state: old).isOver else { return }
        let rewards = meta.recordRun(old, ending: .abandoned, content: content)
        saveMeta()
        toast = "Your saved Run was from an older version, so it ended. It paid \(rewards.total) Insight."
    }

    private func save() {
        guard let run else { return }
        write(.run, try? RunSave.encode(run.state))
    }

    func saveMeta() { write(.meta, try? MetaSave.encode(meta)) }

    func continueRun() {
        guard let state = loadSave() else { return }
        askToContinue = false
        run = Run(content: content, state: state)
        if state.guided { run?.startRecording() }
        lastRewards = nil
        battleMusic = .none
        if let playback = pendingPlayback(for: state) {
            lastRewards = playback.rewards
            battle = (playback.report, playback.backpack, playback.tick)
            battleMusic = .playing
        }
        screen = .run
    }

    /// Starts a Run as `cultivatorID`. `seed` is the page's random pick: the only system
    /// randomness, as in the iOS app.
    func startRun(pathID: String, cultivatorID: String, seed: UInt64) {
        if let old = loadSave(), !Run(content: content, state: old).isOver {
            let rewards = meta.recordRun(old, ending: .abandoned, content: content)
            if rewards.total > 0 { toast = "Abandoned Run paid \(rewards.total) Insight" }
        }
        clearPlayback()
        askToContinue = false
        try? meta.choose(cultivator: cultivatorID, content: content)
        let guided = !settings.guidedRunDone && content.tutorial?.path == pathID
        if guided { updateSettings { $0.tutorialStep = 0 } }
        run = Run(content: content, seed: guided ? content.tutorial!.seed : seed, pathID: pathID,
                  cultivatorID: cultivatorID, unlockedItemIDs: meta.availableItemIDs(content), guided: guided)
        if guided { run?.startRecording() }
        lastRewards = nil
        battle = nil
        battleMusic = .none
        regionMap = nil
        save()
        saveMeta()
        screen = .run
    }

    func leaveRun() {
        if run?.isOver ?? false { remove(.run) }
        run = nil
        battle = nil
        battleMusic = .none
        regionMap = nil
        clearPlayback()
        screen = .home
    }

    // MARK: Run actions

    @discardableResult
    func perform(_ action: (inout Run) throws -> Void) -> Bool {
        guard var current = run else { return false }
        do {
            let logged = current.actionLog?.count ?? 0
            try action(&current)
            let events = current.takeEvents()
            lastGains = meta.apply(events, content: content)
            run = current
            save()
            if !events.isEmpty { saveMeta() }
            if let log = current.actionLog {
                let refined = events.contains { if case .refined = $0 { return true } else { return false } }
                let fired = log.dropFirst(logged).reduce(into: Set<TutorialTrigger>()) {
                    $0.formUnion(TutorialTrigger.fired(after: $1, refined: refined, run: current))
                }
                tutorialDid(fired)
            }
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
        haptic = "warning"
        play(.refused)
        switch error {
        case .notEnoughSpiritStones: toast = "Not enough Spirit Stones"
        case .noRoom: toast = "No room in the Backpack"
        case .blocked: toast = "It doesn't fit there"
        case .soldOut: toast = "Already bought"
        case .storageFull: toast = "The Storage Ring is full"
        case .offGrid: toast = "That would hang off the Backpack"
        case .illegalArrangement: toast = "Move the red Items first"
        case .cellNotForSale: toast = "That cell can't be bought yet"
        case .allSealed: toast = "Every offer is Sealed"
        default: toast = "Can't do that now"
        }
    }

    func buyCell(_ cell: Cell) {
        if perform({ try $0.buyCell(cell) }) { haptic = "success"; play(.buy) }
    }

    func buy(slot: Int, at origin: Cell, rotation: Int) {
        purchase(slot: slot) { try $0.buy(slot: slot, at: origin, rotation: rotation) }
    }

    func buyToStorage(slot: Int, rotation: Int) {
        purchase(slot: slot) { try $0.buyToStorage(slot: slot, rotation: rotation) }
    }

    private func purchase(slot: Int, _ action: (inout Run) throws -> [RefinementEvent]) {
        guard let run, run.offers.indices.contains(slot), let offer = run.offers[slot] else { return }
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try action(&$0) }) else { return }
        let discovered = lastGains.itemInsight[offer.itemID] ?? 0
        if announce(refinements) { return }
        play(.buy)
        if discovered > 0, let item = content.item(offer.itemID) {
            haptic = "success"
            toast = "Discovered \(item.name)! +\(discovered) Insight"
        } else {
            haptic = "light"
        }
    }

    @discardableResult
    private func announce(_ refinements: [RefinementEvent]) -> Bool {
        guard let last = refinements.last, let item = content.item(last.itemID) else { return false }
        let insight = lastGains.recipeInsight
        haptic = "success"
        play(.craft)
        let made = insight > 0 ? "New Recipe: \(item.name)! +\(insight) Insight" : "Crafted \(item.name)!"
        toast = last.stored ? made + " No room, so it went to the Storage Ring." : made
        return true
    }

    func sell(_ id: Int) { if perform({ try $0.sell(id) }) { haptic = "light"; play(.sell) } }
    func toggleSeal(slot: Int) { if perform({ try $0.toggleSeal(slot: slot) }) { haptic = "light"; play(.seal) } }
    func reroll() { if perform({ try $0.reroll() }) { haptic = "light"; play(.reroll) } }

    func rotate(_ id: Int) {
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.rotate(id) }) else { return }
        if !announce(refinements) { haptic = "light"; play(.rotate) }
    }

    func rotatedOffer() {
        tutorialDid([.rotate])
        haptic = "light"
        play(.rotate)
    }

    func store(_ id: Int) {
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.store(id) }) else { return }
        if !announce(refinements) { haptic = "light"; play(.place) }
    }

    func move(_ id: Int, to origin: Cell, rotation: Int? = nil) {
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.move(id, to: origin, rotation: rotation) }) else { return }
        if !announce(refinements) { haptic = "light"; play(.place) }
    }

    func chooseBoon(_ id: String) {
        if perform({ try $0.chooseBoon(id) }) { haptic = "success"; play(.boon); walkToNextRound() }
    }

    func fight() {
        guard let before = run?.state.backpack else { return }
        var report: BattleReport?
        guard perform({ report = try $0.fight() }), let report else { return }
        play(.fight)
        battle = (report, before, 0)
        battleMusic = .playing
        recordIfOver()
    }

    func enterEncounter() {
        if perform({ try $0.enterEncounter() }) { haptic = "light"; play(.boon) }
    }

    var encounterOptions: [EncounterOption] { run?.encounterOptions(knownRecipes: knownRecipes) ?? [] }

    var knownRecipes: Set<String> { Set(content.recipes.map(\.id).filter(meta.isDiscovered(recipe:))) }

    func chooseEncounterOption(_ choice: EncounterChoice) {
        guard let before = run?.state.backpack else { return }
        let known = knownRecipes
        var outcome: EncounterOutcome?
        guard perform({ outcome = try $0.chooseEncounterOption(choice, knownRecipes: known) }), let outcome else { return }
        var notes: [String] = []
        if let item = outcome.itemID.flatMap(content.item) {
            let insight = lastGains.itemInsight[item.id] ?? 0
            notes.append(insight > 0 ? "Discovered \(item.name)! +\(insight) Insight" : "Got \(item.name)")
        }
        for recipe in outcome.revealedRecipeIDs.compactMap({ content.recipe($0) }) {
            guard let result = content.item(recipe.result) else { continue }
            let names = recipe.ingredients.compactMap { content.item($0)?.name }.joined(separator: " + ")
            notes.append("Learned a Recipe: \(names) make \(result.name)")
        }
        if outcome.healthLost > 0 { notes.append("Lost \(outcome.healthLost) health") }
        if outcome.spiritStones != 0 {
            notes.append(outcome.spiritStones > 0 ? "+\(outcome.spiritStones) Spirit Stones" : "Lost \(-outcome.spiritStones) Spirit Stones")
        }
        if outcome.healed > 0 { notes.append("Healed \(outcome.healed)") }
        if outcome.maxHealth > 0 { notes.append("+\(outcome.maxHealth) maximum health") }
        if !announce(outcome.refinements) {
            if outcome.won == false { haptic = "warning"; play(.refused) } else { haptic = "success"; play(.boon) }
            if !notes.isEmpty { toast = notes.joined(separator: ". ") }
        }
        if let report = outcome.battle {
            play(.fight)
            battle = (report, before, 0)
            battleMusic = .playing
        } else {
            walkToNextRound()
        }
        recordIfOver()
    }

    func passPavilion() { if perform({ try $0.passPavilion() }) { haptic = "light"; play(.reroll) } }

    func cashOut() {
        if perform({ try $0.cashOut() }) { haptic = "success"; play(.cashOut) }
        recordIfOver()
    }

    func continueEndless() {
        if perform({ try $0.continueEndless() }) { haptic = "warning"; play(.boon); walkToNextRound() }
    }

    // MARK: Settings and tutorial

    func updateSettings(_ change: (inout Settings) -> Void) {
        change(&settings)
        write(.settings, try? SettingsSave.encode(settings))
    }

    var guidedStep: TutorialStep? {
        guard let run, run.state.guided, !settings.guidedRunDone, let script = content.tutorial else { return nil }
        return script.currentStep(done: settings.tutorialStep, round: run.state.round)?.step
    }

    var firstTimeTip: (topic: TipTopic, text: String)? {
        guard guidedStep == nil, let run, let script = content.tutorial,
              let topic = TipTopic.next(for: run, seen: settings.seenTips) else { return nil }
        if topic == .sect, let path = run.path { return (topic, "The \(path.name) Sect. \(path.rule)") }
        return script.tips[topic].map { (topic, $0) }
    }

    func tutorialDid(_ fired: Set<TutorialTrigger>) {
        guard let run, run.state.guided, !settings.guidedRunDone, let script = content.tutorial else { return }
        let done = script.advance(done: settings.tutorialStep, fired: fired, run: run)
        let finished = script.isFinished(done: done, round: run.state.round)
        guard done != settings.tutorialStep || finished else { return }
        updateSettings {
            $0.tutorialStep = done
            if finished { $0.guidedRunDone = true }
        }
    }

    func skipTutorial() {
        perform { $0.endGuidance() }
        updateSettings { $0.guidedRunDone = true }
    }

    func dismissTip(_ topic: TipTopic) {
        guard let run else { return }
        updateSettings { $0.seenTips.insert(topic.key(pathID: run.state.pathID)) }
    }

    func resetProgress() {
        remove(.run)
        remove(.meta)
        clearPlayback()
        meta = MetaProgress()
        run = nil
        battle = nil
        battleMusic = .none
        lastRewards = nil
        updateSettings { $0.replayTutorial() }
        screen = .home
    }

    private func recordIfOver() {
        guard let run, let ending = run.ending, lastRewards == nil else { return }
        lastRewards = meta.recordRun(run.state, ending: ending, content: content)
        saveMeta()
        if run.state.guided { updateSettings { $0.guidedRunDone = true } }
    }

    func finishBattle() {
        battle = nil
        battleMusic = .none
        clearPlayback()
        walkToNextRound()
    }

    private func walkToNextRound() {
        guard let run, battle == nil else { return }
        switch run.state.phase {
        case .shop, .encounter: regionMap = true
        default: break
        }
    }

    private func clearPlayback() { if files[.battle] != nil { remove(.battle) } }

    // MARK: Meta actions

    var canCheckIn: Bool { meta.canCheckIn(today: today) }

    func checkIn() {
        guard let result = meta.checkIn(today: today, content: content) else { return }
        saveMeta()
        haptic = "success"
        checkInResult = result
    }

    func unlock(_ itemID: String) {
        do {
            try meta.unlock(itemID, content: content)
            saveMeta()
            haptic = "success"
            toast = "\(content.item(itemID)?.name ?? "Item") now appears in the shop"
        } catch MetaError.pathLocked {
            haptic = "warning"
            toast = "Unlock its Sect first"
        } catch {
            haptic = "warning"
            toast = "Not enough Insight"
        }
    }

    func cultivatorSprite(path: String) -> String { meta.cultivatorSprite(path: path, content: content) }

    func cultivatorSprite(run: Run) -> String {
        guard let cultivator = run.cultivator else { return cultivatorSprite(path: run.state.pathID) }
        return sprite(cultivator)
    }

    func sprite(_ cultivator: CultivatorDefinition) -> String { meta.sprite(cultivator, content: content) }

    func buySkin(_ id: String) {
        guard let skin = content.skin(id) else { return }
        do {
            try meta.buy(skin: id, content: content)
            saveMeta()
            haptic = "success"
            let wearer = content.cultivator(skin.cultivator)
            let wearing = wearer.map { meta.activeSkin(cultivator: $0, content: content)?.id == id } ?? false
            toast = wearing ? "\(skin.name) equipped" : "\(skin.name) is yours. It equips once \(wearer?.name ?? "they") joins you"
        } catch {
            haptic = "warning"
            toast = "Not enough Immortal Jade"
        }
    }

    var fateLotRules: String {
        guard let f = content.balance.fateLot else { return "" }
        return "Each draw costs \(f.price) Insight: a Cultivator (\(f.cultivatorPercent)%), a Skin (\(f.skinPercent)%) or \(f.jadeMin) to \(f.jadeMax) Immortal Jade. "
            + "Every \(f.pity)th draw on a Sect without a Cultivator gives one. Anything you already own becomes Jade."
    }

    /// Draws a Fate Lot. `seed` seeds GameCore's own generator the first time, as the iOS app does.
    func drawFateLot(path: String, seed: UInt64) {
        if meta.fateLotState == nil { meta.fateLotState = seed }
        do {
            fateLotResult = try meta.drawFateLot(path: path, content: content)
            saveMeta()
            haptic = "success"
        } catch MetaError.pathLocked {
            haptic = "warning"
            toast = "Unlock the Sect first"
        } catch {
            haptic = "warning"
            toast = "Not enough Insight"
        }
    }

    func buyTheme(_ id: String) {
        do {
            try meta.buy(cosmetic: id, content: content)
            saveMeta()
            haptic = "success"
            selectTheme(id)
        } catch {
            haptic = "warning"
            toast = "Not enough Immortal Jade"
        }
    }

    func equipSkin(_ id: String?, cultivator: String) {
        if let id {
            guard (try? meta.equip(skin: id, content: content)) != nil else { return }
        } else {
            meta.unequipSkin(cultivator: cultivator)
        }
        saveMeta()
        haptic = "light"
    }

    func buyCultivator(_ id: String) {
        guard let cultivator = content.cultivator(id) else { return }
        do {
            try meta.buy(cultivator: id, content: content)
            saveMeta()
            haptic = "success"
            toast = "\(cultivator.name) joins you"
        } catch MetaError.pathLocked {
            haptic = "warning"
            toast = "Unlock their Sect first"
        } catch {
            haptic = "warning"
            toast = "Not enough Insight"
        }
    }

    func selectTheme(_ id: String) {
        guard (try? meta.select(cosmetic: id, content: content)) != nil else { return }
        saveMeta()
        haptic = "light"
    }
}
