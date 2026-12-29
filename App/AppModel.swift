import Foundation
import GameCore
import SwiftUI

/// Holds the current Run and the meta progress, and forwards player actions to GameCore.
/// No game rules here.
@MainActor
final class AppModel: ObservableObject {
    enum Screen { case home, pathSelect, run, collection, settings, wardrobe, fateLots }

    let content: ContentLibrary?
    let loadError: String?

    @Published private(set) var run: Run? { didSet { updateMusic() } }
    @Published private(set) var meta = MetaProgress()
    @Published var screen: Screen = .home { didSet { updateMusic() } }
    /// The battle being played back, with the Backpack as it was when the battle started and the
    /// tick to start from (above 0 when a fight resumes after the app was closed, GDD 14o).
    @Published private(set) var battle: (report: BattleReport, backpack: Backpack, startTick: Double)? {
        didSet { battleMusic = battle == nil ? .none : .playing }
    }
    /// Set on launch when a Run is saved: the Home screen asks whether to carry on (GDD 14o).
    @Published var askToContinue = false
    /// The Region Map is up: walking to the next node between Rounds, or opened from the
    /// Round header (GDD 14p).
    @Published var regionMap: (walking: Bool, Void)?
    /// Where the battle's playback stands, for the music (GDD 14j).
    private var battleMusic: SoundBank.Track.BattleMusic = .none { didSet { updateMusic() } }
    /// Insight paid for the Run that just ended, shown on the Run Summary.
    @Published private(set) var lastRewards: RunRewards?
    @Published private(set) var settings = Settings()
    @Published var checkInResult: CheckInResult?
    /// The last Fate Lot drawn, shown in a sheet (GDD 14ad, M49c).
    @Published var fateLotResult: FateLotSheet.Item?
    /// Progress as it was before the Fate Lot being drawn, so the totals behind the animation do
    /// not give the prize away. Nil once it is revealed.
    @Published var metaBeforeFateLot: MetaProgress?
    @Published var toast: String?

    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    /// What the last Run action earned in the Collection Log and Insight.
    private var lastGains = MetaGains()
    /// Insight from the last battle's first win against a Rival, for the debrief (GDD 14z).
    var rivalInsight: Int { lastGains.rivalInsight }
    private var saveURL: URL { documents.appendingPathComponent("run.json") }
    private var metaURL: URL { documents.appendingPathComponent("meta.json") }
    private var settingsURL: URL { documents.appendingPathComponent("settings.json") }
    private var playbackURL: URL { documents.appendingPathComponent("battle.json") }

    init() {
        do {
            guard let url = Bundle.main.url(forResource: "Content", withExtension: nil) else {
                throw ContentError.missingFile("Content folder in app bundle")
            }
            content = try ContentLibrary.load(from: url)
            loadError = nil
            // Art is optional: without it the app falls back to symbols.
            PixelArt.sheet = try? SpriteSheet.load(from: url)
            // The higher resolution sheets win where they exist (ADR 0007).
            PixelArt.loadSheets(from: url)
        } catch {
            content = nil
            loadError = "\(error)"
        }
        if let data = try? Data(contentsOf: metaURL), let loaded = try? MetaSave.decode(data) {
            meta = loaded
        }
        if let data = try? Data(contentsOf: settingsURL), let loaded = try? SettingsSave.decode(data) {
            settings = loaded
        } else if meta.runsFinished > 0 {
            // A player from before the tutorial existed has no need of the guided Run.
            settings.guidedRunDone = true
        }
        if let url = Bundle.main.url(forResource: "Content", withExtension: nil),
           let bank = try? SoundBank.load(from: url) {
            Sound.shared.configure(bank)
        }
        applySettings()
        applyTheme()
        updateMusic()
        abandonOutdatedSave()
        askToContinue = savedRunRound != nil
    }

    // MARK: Music

    /// Menu outside a Run; during one, the phase decides (GDD 14j).
    private func updateMusic() {
        let track: SoundBank.Track?
        if screen == .run, let run {
            // The Run has moved on by the time its battle plays, so the report says whether it
            // was a Boss.
            let boss = battle?.report.enemies.contains { content?.enemy($0.enemyID)?.boss ?? false } ?? false
            track = SoundBank.Track.during(run.state.phase, battle: battleMusic, region: run.region?.id,
                                           bossBattle: boss)
        } else {
            track = .menu
        }
        Sound.shared.setTrack(track)
    }

    /// The fight's last moment: the Battle track fades out so the result sound plays alone.
    func battleEnded() { battleMusic = .finished }

    // MARK: Save and resume

    /// The saved Run's Round, if it can carry on or has a fight still to watch.
    var savedRunRound: Int? {
        guard let content, let state = loadSave() else { return nil }
        if let playback = pendingPlayback(for: state) { return playback.foughtRound(in: state) }
        return Run(content: content, state: state).isOver ? nil : state.round
    }

    /// True if the saved Run was closed partway through a fight.
    var savedRunIsMidFight: Bool {
        guard let state = loadSave() else { return false }
        return pendingPlayback(for: state) != nil
    }

    private func pendingPlayback(for state: RunState) -> BattlePlayback? {
        guard let data = try? Data(contentsOf: playbackURL), let playback = try? BattlePlayback.decode(data),
              playback.resumes(state) else { return nil }
        return playback
    }

    /// The app left the foreground partway through a fight: keeps where the playback stands, so a
    /// closed app resumes the fight paused (GDD 14o).
    func pauseBattle(at tick: Double) {
        guard let run, let battle else { return }
        guard tick < Double(battle.report.ticks) else { return clearPlayback() }
        let playback = BattlePlayback(seed: run.state.seed, round: run.state.round, tick: tick,
                                      report: battle.report, backpack: battle.backpack, rewards: lastRewards)
        if let data = try? playback.encode() { try? data.write(to: playbackURL, options: .atomic) }
    }

    private func loadSave() -> RunState? {
        guard let data = try? Data(contentsOf: saveURL) else { return nil }
        return try? RunSave.decode(data)
    }

    /// A Run saved by an older version that cannot carry on (M13 fixed Tiers and removed copy
    /// Refinement) is abandoned on launch and pays partial rewards (GDD 14k).
    private func abandonOutdatedSave() {
        guard let content, let data = try? Data(contentsOf: saveURL),
              case .outdated(let old)? = try? RunSave.load(data) else { return }
        try? FileManager.default.removeItem(at: saveURL)
        guard let old, !Run(content: content, state: old).isOver else { return }
        let rewards = meta.recordRun(old, ending: .abandoned, content: content)
        saveMeta()
        toast = "Your saved Run was from an older version, so it ended. It paid \(rewards.total) Insight."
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
        askToContinue = false
        run = Run(content: content, state: state)
        if state.guided { run?.startRecording() }
        lastRewards = nil
        if let playback = pendingPlayback(for: state) {
            lastRewards = playback.rewards
            battle = (playback.report, playback.backpack, playback.tick)
        }
        screen = .run
    }

    /// A new Run's seed. Picking it is the only system randomness; everything after uses the Run's generator.
    func newRunSeed() -> UInt64 { UInt64.random(in: 1...999_999_999) }

    /// Starts a Run as `cultivatorID`, remembered as the Sect's last Cultivator (GDD 14y). The
    /// Random Sect card passes the seed it picked the Sect and Cultivator with (GDD 14k).
    func startRun(pathID: String, cultivatorID: String, seed: UInt64? = nil) {
        guard let content else { return }
        // A saved Run that is replaced counts as abandoned and pays partial rewards (GDD section 2).
        if let old = loadSave(), !Run(content: content, state: old).isOver {
            let rewards = meta.recordRun(old, ending: .abandoned, content: content)
            if rewards.total > 0 { toast = "Abandoned Run paid \(rewards.total) Insight" }
        }
        clearPlayback()
        askToContinue = false
        try? meta.choose(cultivator: cultivatorID, content: content)
        // The first Run of the tutorial's Sect is the guided Run, on the tutorial's seed (GDD 14ab).
        let guided = !settings.guidedRunDone && content.tutorial?.path == pathID
        if guided { updateSettings { $0.tutorialStep = 0 } }
        run = Run(content: content, seed: guided ? content.tutorial!.seed : seed ?? newRunSeed(), pathID: pathID,
                  cultivatorID: cultivatorID, unlockedItemIDs: meta.availableItemIDs(content), guided: guided)
        // The guided steps follow what the player does through the Run's action log.
        if guided { run?.startRecording() }
        lastRewards = nil
        save()
        saveMeta()
        screen = .run
    }

    func leaveRun() {
        if run?.isOver ?? false { try? FileManager.default.removeItem(at: saveURL) }
        run = nil
        battle = nil
        clearPlayback()
        screen = .home
    }

    // MARK: Run actions

    private func perform(_ action: (inout Run) throws -> Void) -> Bool {
        guard var current = run, let content else { return false }
        do {
            let logged = current.actionLog?.count ?? 0
            try action(&current)
            // Every action's discoveries and Recipes reach the Collection Log here (GDD 14x).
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
        Haptics.warning()
        Sound.shared.play(.refused)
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

    /// Buys a locked Backpack cell (GDD section 9).
    func buyCell(_ cell: Cell) {
        if perform({ try $0.buyCell(cell) }) { Haptics.success(); Sound.shared.play(.buy) }
    }

    /// Buys a shop Item dropped on the Backpack, with the rotation chosen in the shop.
    func buy(slot: Int, at origin: Cell, rotation: Int) {
        purchase(slot: slot) { try $0.buy(slot: slot, at: origin, rotation: rotation) }
    }

    /// Buys a shop Item dropped on the Storage Ring.
    func buyToStorage(slot: Int, rotation: Int) {
        purchase(slot: slot) { try $0.buyToStorage(slot: slot, rotation: rotation) }
    }

    private func purchase(slot: Int, _ action: (inout Run) throws -> [RefinementEvent]) {
        guard let content, let offer = run?.offers[safe: slot] ?? nil else { return }
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try action(&$0) }) else { return }
        let discovered = lastGains.itemInsight[offer.itemID] ?? 0
        if announce(refinements) { return }
        Sound.shared.play(.buy)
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
        guard let content, let last = refinements.last, let item = content.item(last.itemID) else { return false }
        let insight = lastGains.recipeInsight
        Haptics.success()
        Sound.shared.play(.craft)
        let made = insight > 0 ? "New Recipe: \(item.name)! +\(insight) Insight" : "Crafted \(item.name)!"
        toast = last.stored ? made + " No room, so it went to the Storage Ring." : made
        return true
    }

    func sell(_ id: Int) { if perform({ try $0.sell(id) }) { Haptics.light(); Sound.shared.play(.sell) } }
    /// Seals or unseals a shop offer, keeping it through rerolls and new Rounds (GDD 14j).
    func toggleSeal(slot: Int) { if perform({ try $0.toggleSeal(slot: slot) }) { Haptics.light(); Sound.shared.play(.seal) } }
    func reroll() { if perform({ try $0.reroll() }) { Haptics.light(); Sound.shared.play(.reroll) } }

    func rotate(_ id: Int) {
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.rotate(id) }) else { return }
        if !announce(refinements) { Haptics.light(); Sound.shared.play(.rotate) }
    }

    /// The player turned a shop Item before buying it. The rotation itself lives in the view
    /// until the Item is bought.
    func rotatedOffer() {
        tutorialDid([.rotate])
        Haptics.light()
        Sound.shared.play(.rotate)
    }

    /// Moves an Item from the Backpack into the Storage Ring.
    func store(_ id: Int) {
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.store(id) }) else { return }
        if !announce(refinements) { Haptics.light(); Sound.shared.play(.place) }
    }

    func move(_ id: Int, to origin: Cell, rotation: Int? = nil) {
        var refinements: [RefinementEvent] = []
        guard perform({ refinements = try $0.move(id, to: origin, rotation: rotation) }) else { return }
        if !announce(refinements) { Haptics.light(); Sound.shared.play(.place) }
    }
    func chooseBoon(_ id: String) {
        if perform({ try $0.chooseBoon(id) }) { Haptics.success(); Sound.shared.play(.boon); walkToNextRound() }
    }

    func fight() {
        guard content != nil, let before = run?.state.backpack else { return }
        var report: BattleReport?
        guard perform({ report = try $0.fight() }), let report, run != nil else { return }
        Sound.shared.play(.fight)
        battle = (report, before, 0)
        recordIfOver()
    }

    // MARK: Fortuitous Encounters and the Treasure Pavilion

    /// Leaves the shop for this Round's Fortuitous Encounter (GDD 14k).
    func enterEncounter() {
        if perform({ try $0.enterEncounter() }) { Haptics.light(); Sound.shared.play(.boon) }
    }

    /// Encounter options, with the Recipes the player already knows.
    var encounterOptions: [EncounterOption] { run?.encounterOptions(knownRecipes: knownRecipes) ?? [] }

    /// An Encounter option's title and detail line.
    func text(of option: EncounterOption) -> (title: String, detail: String) {
        guard let run else { return ("", "") }
        return Describe.encounterOption(option, in: run, knownRecipes: knownRecipes)
    }

    private var knownRecipes: Set<String> {
        guard let content else { return [] }
        return Set(content.recipes.map(\.id).filter(meta.isDiscovered(recipe:)))
    }

    func chooseEncounterOption(_ choice: EncounterChoice) {
        guard let content, let before = run?.state.backpack else { return }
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
            if outcome.won == false { Haptics.warning(); Sound.shared.play(.refused) } else { Haptics.success(); Sound.shared.play(.boon) }
            if !notes.isEmpty { toast = notes.joined(separator: ". ") }
        }
        if let report = outcome.battle {
            Sound.shared.play(.fight)
            battle = (report, before, 0)
        } else {
            walkToNextRound()
        }
        // Losing the tomb, or paying the last of your health, ends the Run (GDD 14n).
        recordIfOver()
    }

    /// Turns down the Treasure Pavilion for the ordinary shop (GDD 14n).
    func passPavilion() { if perform({ try $0.passPavilion() }) { Haptics.light(); Sound.shared.play(.reroll) } }

    /// Ends the Run keeping every reward: after Boss 3, or after any Endless Round.
    func cashOut() {
        if perform({ try $0.cashOut() }) { Haptics.success(); Sound.shared.play(.cashOut) }
        recordIfOver()
    }

    /// After Boss 3: carries the Run on into Endless.
    func continueEndless() {
        if perform({ try $0.continueEndless() }) { Haptics.warning(); Sound.shared.play(.boon); walkToNextRound() }
    }

    // MARK: Settings and tutorial

    func updateSettings(_ change: (inout Settings) -> Void) {
        change(&settings)
        applySettings()
        if let data = try? SettingsSave.encode(settings) { try? data.write(to: settingsURL, options: .atomic) }
    }

    private func applySettings() {
        Haptics.enabled = settings.haptics
        Sound.shared.effectsOn = settings.soundEffects
        Sound.shared.musicOn = settings.music
    }

    /// The guided Run's step showing now, if this is the guided Run (GDD 14ab).
    var guidedStep: TutorialStep? {
        guard let run, run.state.guided, !settings.guidedRunDone, let script = content?.tutorial else { return nil }
        return script.currentStep(done: settings.tutorialStep, round: run.state.round)?.step
    }

    /// The first-time tip showing now, with its text, when no guided step is (GDD 14ab).
    var firstTimeTip: (topic: TipTopic, text: String)? {
        guard guidedStep == nil, let run, let script = content?.tutorial,
              let topic = TipTopic.next(for: run, seen: settings.seenTips) else { return nil }
        if topic == .sect, let path = run.path { return (topic, "The \(path.name) Sect. \(path.rule)") }
        return script.tips[topic].map { (topic, $0) }
    }

    /// Moves the guided Run on past the steps `fired` finished. The guided Run is done once
    /// its last step is behind the player.
    func tutorialDid(_ fired: Set<TutorialTrigger>) {
        guard let run, run.state.guided, !settings.guidedRunDone, let script = content?.tutorial else { return }
        let done = script.advance(done: settings.tutorialStep, fired: fired, run: run)
        let finished = script.isFinished(done: done, round: run.state.round)
        guard done != settings.tutorialStep || finished else { return }
        updateSettings {
            $0.tutorialStep = done
            if finished { $0.guidedRunDone = true }
        }
    }

    /// Ends the guided Run's scripting; the Run plays on on its seed.
    func skipTutorial() {
        _ = perform { $0.endGuidance() }
        updateSettings { $0.guidedRunDone = true }
    }

    /// Remembers that the first-time tip on `topic` was seen.
    func dismissTip(_ topic: TipTopic) {
        guard let run else { return }
        updateSettings { $0.seenTips.insert(topic.key(pathID: run.state.pathID)) }
    }

    /// Erases every saved Run and all meta progress, and replays the tutorial. Settings stay.
    func resetProgress() {
        try? FileManager.default.removeItem(at: saveURL)
        try? FileManager.default.removeItem(at: metaURL)
        clearPlayback()
        meta = MetaProgress()
        run = nil
        battle = nil
        lastRewards = nil
        updateSettings { $0.replayTutorial() }
        applyTheme()
        screen = .home
    }

    /// Pays Insight once, the moment the Run ends.
    private func recordIfOver() {
        guard let content, let run, let ending = run.ending, lastRewards == nil else { return }
        lastRewards = meta.recordRun(run.state, ending: ending, content: content)
        saveMeta()
        if run.state.guided { updateSettings { $0.guidedRunDone = true } }
    }

    func finishBattle() {
        battle = nil
        clearPlayback()
        walkToNextRound()
    }

    /// After a Round is won or resolved, the Cultivator walks to the next node on the Region
    /// Map, unless the Run moved on to a Breakthrough, a victory or its end.
    private func walkToNextRound() {
        guard let run, battle == nil else { return }
        switch run.state.phase {
        case .shop, .encounter: regionMap = (true, ())
        default: break
        }
    }

    // MARK: Scene (GDD 14af)

    /// The Scene behind the screen. GameCore picks it.
    var scene: SceneDefinition? {
        content?.scene(for: screen == .run ? run : nil, at: battle != nil ? .battle : regionMap != nil ? .regionMap : .round)
    }

    /// Screens about the place itself show the Scene in full. A battle shows it in its arena.
    var showsSceneInFull: Bool {
        guard screen == .run, let run else { return screen == .home }
        return battle == nil && (regionMap != nil || run.state.phase == .encounter)
    }

    func showRegionMap() { regionMap = (false, ()) }
    func closeRegionMap() { regionMap = nil }

    private func clearPlayback() { try? FileManager.default.removeItem(at: playbackURL) }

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
            toast = "Unlock its Sect first"
        } catch {
            Haptics.warning()
            toast = "Not enough Insight"
        }
    }

    // MARK: Cultivators (GDD 14y)

    /// The character sheet a Sect's Cultivator is drawn with outside a Run: the last one played.
    func cultivatorSprite(path: String) -> String {
        guard let content else { return SpriteSheet.cultivatorID(path: path) }
        return meta.cultivatorSprite(path: path, content: content)
    }

    /// The character sheet the Run's own Cultivator is drawn with, in their equipped Skin.
    func cultivatorSprite(run: Run) -> String {
        guard let cultivator = run.cultivator else { return cultivatorSprite(path: run.state.pathID) }
        return sprite(cultivator)
    }

    /// The character sheet a Cultivator is drawn with: their equipped Skin's, else their own.
    func sprite(_ cultivator: CultivatorDefinition) -> String {
        guard let content else { return cultivator.sprite }
        return meta.sprite(cultivator, content: content)
    }

    // MARK: Skins (GDD 14y)

    func buySkin(_ id: String) {
        guard let content, let skin = content.skin(id) else { return }
        do {
            try meta.buy(skin: id, content: content)
            saveMeta()
            Haptics.success()
            toast = "\(skin.name) equipped"
        } catch MetaError.notOwned {
            Haptics.warning()
            toast = "Requires \(content.cultivator(skin.cultivator)?.name ?? skin.cultivator)"
        } catch {
            Haptics.warning()
            toast = "Not enough Immortal Jade"
        }
    }

    // MARK: Fate Lots (GDD 14ad, M49c)

    /// The Fate Lot rules in one line, from the content's numbers.
    var fateLotRules: String {
        guard let f = content?.balance.fateLot else { return "" }
        return "Each draw costs \(f.price) Insight: a Cultivator (\(f.cultivatorPercent)%), a Skin (\(f.skinPercent)%) or \(f.jadeMin) to \(f.jadeMax) Immortal Jade. "
            + "Every \(f.pity)th draw on a Sect without a Cultivator gives one. Anything you already own becomes Jade."
    }

    /// Draws a Fate Lot, using a free one from the Daily Check-In first.
    func drawFateLot(path: String) {
        guard let content else { return }
        // GameCore draws from its own seeded generator; the app only seeds it once (CLAUDE.md).
        if meta.fateLotState == nil { meta.fateLotState = UInt64.random(in: .min ... .max) }
        do {
            let before = meta
            fateLotResult = FateLotSheet.Item(result: try meta.drawFateLot(path: path, content: content))
            metaBeforeFateLot = before
            saveMeta()
        } catch MetaError.pathLocked {
            Haptics.warning()
            toast = "Unlock the Sect first"
        } catch {
            Haptics.warning()
            toast = "Not enough Insight"
        }
    }

    /// Buys a Backpack theme with Immortal Jade and puts it on (GDD 14ad, M49b).
    func buyTheme(_ id: String) {
        guard let content else { return }
        do {
            try meta.buy(cosmetic: id, content: content)
            saveMeta()
            Haptics.success()
            selectTheme(id)
        } catch {
            Haptics.warning()
            toast = "Not enough Immortal Jade"
        }
    }

    /// Equips a Skin, or with nil puts the Cultivator back in their own look.
    func equipSkin(_ id: String?, cultivator: String) {
        guard let content else { return }
        if let id {
            guard (try? meta.equip(skin: id, content: content)) != nil else { return }
        } else {
            meta.unequipSkin(cultivator: cultivator)
        }
        saveMeta()
        Haptics.light()
    }

    func buyCultivator(_ id: String) {
        guard let content, let cultivator = content.cultivator(id) else { return }
        do {
            try meta.buy(cultivator: id, content: content)
            saveMeta()
            Haptics.success()
            toast = "\(cultivator.name) joins you"
        } catch MetaError.pathLocked {
            Haptics.warning()
            toast = "Unlock their Sect first"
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
