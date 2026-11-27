import XCTest
@testable import GameCore

final class EndlessTests: XCTestCase {
    /// The real content plus one overwhelming test Item, so battles can be won on demand.
    let content: ContentLibrary = {
        let real = TestContent.library
        return TestContent.custom(items: real.items + [item("test_blade", cooldown: 0.1, effects: [.init(kind: .damage, amount: 100_000)])],
                                  enemies: real.enemies, recipes: real.recipes)
    }()

    /// Puts the test Item in the Backpack.
    func armed(_ state: RunState) -> RunState {
        var state = state
        guard state.backpack.item(999) == nil else { return state }
        try! state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)],
                                             origin: Cell(1, 1), rotation: 0))
        return state
    }

    /// A Run that has just beaten Boss 3.
    func victoriousRun(seed: UInt64 = 1) -> Run {
        var state = Run(content: content, seed: seed).state
        state.round = content.balance.rounds
        state.roundsCleared = content.balance.rounds
        state.bossesDefeated = 3
        state.phase = .victory
        return Run(content: content, state: state)
    }

    // MARK: Rounds

    /// Runs saved in Endless before M22 cycle through their Regions and fixed Endless Bosses.
    func testEndlessCyclesThroughTheRegionsWithTheirEndlessBosses() {
        let regions = content.defaultRegionIDs.compactMap(content.region)
        XCTAssertNil(content.endlessBoss(round: 18))
        XCTAssertNil(content.endlessBoss(round: 19))
        XCTAssertEqual(content.endlessBoss(round: 24), regions[0].endlessBoss)
        XCTAssertEqual(content.endlessBoss(round: 30), regions[1].endlessBoss)
        XCTAssertEqual(content.endlessBoss(round: 36), regions[2].endlessBoss)
        XCTAssertEqual(content.endlessBoss(round: 42), regions[0].endlessBoss)
        XCTAssertEqual(content.enemyGroups(round: 24), [[regions[0].endlessBoss]])
        XCTAssertEqual(content.region(round: 19)?.id, regions[0].id)
        XCTAssertEqual(content.region(round: 33)?.id, regions[2].id)
    }

    func testOrdinaryEndlessRoundsUseTheRegionsEndlessGroups() {
        let regions = content.defaultRegionIDs.compactMap(content.region)
        XCTAssertEqual(content.enemyGroups(round: 19), regions[0].endlessGroups)
        XCTAssertEqual(content.enemyGroups(round: 21), regions[0].endlessGroups)
        XCTAssertEqual(content.enemyGroups(round: 33), regions[2].endlessGroups)
        XCTAssertEqual(content.enemyGroups(round: 7), regions[1].fights[0])
    }

    func testEndlessScalesFasterAndBossesStartScaling() {
        let b = content.balance
        XCTAssertEqual(content.scalingSteps(round: 18), 17)
        XCTAssertEqual(content.scalingSteps(round: 19), 17 + b.endless.scalingMultiplier)
        XCTAssertEqual(content.enemyScale(boss: true, round: 18).health, 1)
        XCTAssertEqual(content.enemyScale(boss: true, round: 6).damage, 1)
        let normal19 = content.enemyScale(boss: false, round: 19).health
        let normal18 = content.enemyScale(boss: false, round: 18).health
        XCTAssertEqual(content.enemyScale(boss: true, round: 19).health, normal19 / normal18, accuracy: 1e-9)
        XCTAssertGreaterThan(content.enemyScale(boss: true, round: 30).health, content.enemyScale(boss: true, round: 24).health)
    }

    func testEndlessBossesCombineTwoMechanics() throws {
        for id in content.defaultRegionIDs.compactMap(content.region).map(\.endlessBoss) {
            let boss = try XCTUnwrap(content.enemy(id))
            let mechanics = [boss.enragePercentPerSecond != nil, boss.reflect != nil,
                             boss.abilities.contains { $0.kind == .heal }].filter { $0 }.count
            XCTAssertEqual(mechanics, 2, id)
        }
    }

    // MARK: Random Regions and Ascendant Bosses (GDD 14p)

    func testAnAscendantBossAddsTheOtherBossMechanic() throws {
        let id = ContentLibrary.ascendantID("boss_jade_serpent", with: "boss_mirror_sovereign")
        let boss = try XCTUnwrap(content.enemy(id))
        let base = try XCTUnwrap(content.enemy("boss_jade_serpent"))
        XCTAssertEqual(boss.name, "Ascendant Jade Serpent Matriarch")
        XCTAssertTrue(boss.boss ?? false)
        XCTAssertNotNil(boss.reflect, "Mirror Skin added")
        XCTAssertTrue(boss.abilities.contains { $0.kind == .heal }, "keeps Shedding Skin")
        XCTAssertGreaterThan(boss.health, base.health)
        XCTAssertEqual(boss.spriteID, "boss_jade_serpent")
        XCTAssertNotNil(boss.tip)
        XCTAssertNil(content.enemy("ascendant:nobody:boss_tribulation"))
    }

    func testEndlessPicksASeededRegionEachPassNeverTheSameTwice() throws {
        var run = victoriousRun(seed: 4)
        try run.continueEndless()
        // Win each pass's Boss Round, which starts the next pass.
        for pass in 0..<4 {
            var state = run.state
            state.round = 24 + 6 * pass
            state.phase = .shop
            state.upcomingEnemies = [state.endlessBossIDs![pass]]
            run = Run(content: content, state: armed(state))
            _ = try run.fight()
            if case .breakthrough(let offers) = run.state.phase, let first = offers.first { try run.chooseBoon(first) }
        }
        let endless = run.state.endlessRegionIDs ?? []
        XCTAssertEqual(endless.count, 5)
        var previous = run.state.regionIDs!.last!
        for id in endless {
            XCTAssertNotEqual(id, previous, "never the Region just left")
            XCTAssertNotNil(content.region(id))
            previous = id
        }
        XCTAssertEqual(run.state.endlessBossIDs?.count, endless.count)
        for (region, boss) in zip(endless, run.state.endlessBossIDs ?? []) {
            XCTAssertTrue(boss.hasPrefix("ascendant:\(content.region(region)!.boss):"), boss)
            XCTAssertNotNil(content.enemy(boss))
        }
    }

    func testTheEndlessBossRoundFightsTheAscendantBoss() throws {
        var run = victoriousRun(seed: 9)
        try run.continueEndless()
        run = Run(content: content, state: armed(run.state))
        // Play the pass's Rounds up to its Boss, through its Fortuitous Encounter.
        while run.state.round < 24 {
            if run.state.phase == .encounter { AutoPlayer.resolveEncounter(&run) } else { _ = try run.fight() }
        }
        XCTAssertEqual(run.state.upcomingEnemies, [run.state.endlessBossIDs![0]])
    }

    func testEndlessRegionsAreDeterministic() throws {
        func play() throws -> [String] {
            var run = victoriousRun(seed: 12)
            try run.continueEndless()
            return run.state.endlessRegionIDs ?? []
        }
        XCTAssertEqual(try play(), try play())
        XCTAssertEqual(try play().count, 1, "the first pass is planned on entering Endless")
    }

    // MARK: Phases

    func testBeatingBossThreeOffersAChoiceNotTheEnd() {
        let run = victoriousRun()
        XCTAssertFalse(run.isOver)
        XCTAssertTrue(run.hasWon)
        XCTAssertTrue(run.canCashOut)
        XCTAssertNil(run.ending)
    }

    func testCashOutEndsTheRun() throws {
        var run = victoriousRun()
        try run.cashOut()
        XCTAssertTrue(run.isOver)
        XCTAssertEqual(run.ending, .cashOut)
        XCTAssertThrowsError(try run.cashOut())
    }

    func testCannotCashOutBeforeBossThree() {
        var run = Run(content: content, seed: 1)
        XCTAssertFalse(run.canCashOut)
        XCTAssertThrowsError(try run.cashOut())
    }

    func testContinueIntoEndless() throws {
        var run = victoriousRun()
        try run.continueEndless()
        XCTAssertEqual(run.state.round, 19)
        XCTAssertEqual(run.state.phase, .shop)
        XCTAssertTrue(run.isEndless)
        XCTAssertTrue(run.canCashOut, "Cash Out is offered after any Endless Round")
        XCTAssertEqual(run.state.shop.count, content.balance.shopSize)
        XCTAssertFalse(run.state.upcomingEnemies.isEmpty)
        XCTAssertThrowsError(try run.continueEndless())
    }

    func testWinningAnEndlessRoundGoesOn() throws {
        var run = victoriousRun()
        try run.continueEndless()
        var state = run.state
        state.upcomingEnemies = ["wild_boar"]
        run = Run(content: content, state: armed(state))
        let report = try run.fight()
        XCTAssertEqual(report.outcome, .victory)
        XCTAssertEqual(run.state.round, 20)
        XCTAssertEqual(run.state.roundsCleared, 19)
        XCTAssertEqual(run.state.phase, .shop)
    }

    func testEndlessBossGivesABoonAndFullHealWithoutNewCells() throws {
        var run = victoriousRun()
        try run.continueEndless()
        var state = run.state
        state.round = 24
        state.upcomingEnemies = ["wild_boar"] // a stand-in the Cultivator surely beats
        let cells = state.backpack.unlocked
        run = Run(content: content, state: armed(state))
        try run.fight()
        guard case .breakthrough(let offers) = run.state.phase else { return XCTFail("expected a Boon choice") }
        XCTAssertEqual(offers.count, 3)
        XCTAssertEqual(run.state.backpack.unlocked, cells)
        XCTAssertEqual(run.state.health, run.maxHealth)
        XCTAssertTrue(run.canCashOut)
        try run.chooseBoon(offers[0])
        XCTAssertEqual(run.state.round, 25)
        XCTAssertTrue(run.isPavilionOpen, "the Treasure Pavilion opens the next shop (GDD 14n)")
    }

    func testEndlessBossWithNoBoonsLeftSkipsTheChoice() throws {
        var run = victoriousRun()
        try run.continueEndless()
        var state = run.state
        state.round = 24
        state.upcomingEnemies = ["wild_boar"]
        state.boonIDs = content.boons.map(\.id)
        run = Run(content: content, state: armed(state))
        try run.fight()
        XCTAssertEqual(run.state.phase, .shop)
        XCTAssertEqual(run.state.round, 25)
    }

    func testRunsIntoEndlessAreDeterministicAndEnd() {
        let real = TestContent.library
        let a = AutoPlayer.play(content: real, seed: 7, endless: true)
        let b = AutoPlayer.play(content: real, seed: 7, endless: true)
        XCTAssertEqual(a.state, b.state)
        XCTAssertEqual(a.ending, .defeat, "uncapped scaling ends every Endless Run")
    }

    // MARK: Rewards

    func endlessState(cleared: Int, phase: RunPhase) -> RunState {
        var state = victoriousRun().state
        state.endless = true
        state.round = cleared + 1
        state.roundsCleared = cleared
        state.bossesDefeated = 3 + (19...max(19, cleared)).filter { content.endlessBoss(round: $0) != nil }.count
        state.phase = phase
        return state
    }

    func testCashingOutInEndlessKeepsEverything() {
        let b = content.balance
        var meta = MetaProgress()
        let r = meta.recordRun(endlessState(cleared: 25, phase: .cashedOut), ending: .cashOut, content: content)
        XCTAssertEqual(r.roundsCleared, 25)
        XCTAssertEqual(r.endlessRounds, 7)
        XCTAssertEqual(r.endlessBosses, 1)
        XCTAssertEqual(r.fromRounds, 18 * b.insightPerRoundCleared)
        XCTAssertEqual(r.fromBosses, 3 * b.insightPerBoss)
        XCTAssertEqual(r.fromVictory, b.insightForVictory)
        XCTAssertEqual(r.fromEndless, 7 * b.insightPerRoundCleared + b.insightPerBoss)
        XCTAssertEqual(r.endlessLost, 0)
        XCTAssertEqual(meta.bossesDefeated, 4)
        XCTAssertEqual(meta.victories, 1)
        XCTAssertEqual(meta.bestRound, 25)
    }

    func testFallingInEndlessKeepsTheVictoryButCutsEndlessInsight() {
        let b = content.balance
        var meta = MetaProgress()
        let r = meta.recordRun(endlessState(cleared: 25, phase: .defeat), ending: .defeat, content: content)
        let endless = 7 * b.insightPerRoundCleared + b.insightPerBoss
        XCTAssertEqual(r.fromVictory, b.insightForVictory)
        XCTAssertEqual(r.fromEndless, endless * b.endless.defeatKeepsPercent / 100)
        XCTAssertEqual(r.endlessLost, endless - r.fromEndless)
        XCTAssertEqual(r.total, 18 * b.insightPerRoundCleared + 3 * b.insightPerBoss + b.insightForVictory + r.fromEndless)
        XCTAssertEqual(meta.victories, 1)
        XCTAssertEqual(meta.bestRound, 26, "the Round the Cultivator fell in")
    }

    func testCashOutAtTheLastRoundHasNoEndlessPart() throws {
        var run = victoriousRun()
        try run.cashOut()
        var meta = MetaProgress()
        let r = meta.recordRun(run.state, ending: .cashOut, content: content)
        XCTAssertEqual(r.endlessRounds, 0)
        XCTAssertEqual(r.fromEndless, 0)
        XCTAssertEqual(r.roundsCleared, 18)
    }

    func testSavesFromBeforeEndlessStillLoad() throws {
        let data = try RunSave.encode(Run(content: content, seed: 3).state)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var state = try XCTUnwrap(json["state"] as? [String: Any])
        state.removeValue(forKey: "endless")
        state.removeValue(forKey: "roundsCleared")
        json["state"] = state
        let old = try JSONSerialization.data(withJSONObject: json)
        let loaded = try RunSave.decode(old)
        XCTAssertNil(loaded.endless)
        XCTAssertFalse(Run(content: content, state: loaded).isEndless)
    }
}
