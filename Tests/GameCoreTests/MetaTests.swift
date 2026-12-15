import XCTest
@testable import GameCore

final class MetaTests: XCTestCase {
    let content = TestContent.library

    // MARK: Unlocks

    // MARK: Random Sect (GDD 14k)

    func testRandomPathPicksOnlyStartablePaths() {
        var meta = MetaProgress()
        XCTAssertEqual(meta.startablePaths(content).map(\.id), ["sword"])
        for seed in UInt64(1)...50 {
            XCTAssertEqual(meta.randomPath(seed: seed, content: content)?.id, "sword")
        }
        meta.bossesDefeated = 1_000
        let startable = Set(meta.startablePaths(content).map(\.id))
        XCTAssertEqual(startable, Set(content.paths.filter(\.playable).map(\.id)))
        let picked = Set((UInt64(1)...200).compactMap { meta.randomPath(seed: $0, content: content)?.id })
        XCTAssertEqual(picked, startable, "every startable Sect comes up across 200 seeds")
    }

    func testRandomPathIsDeterministicPerSeed() {
        var meta = MetaProgress()
        meta.bossesDefeated = 1_000
        for seed in UInt64(1)...50 {
            XCTAssertEqual(meta.randomPath(seed: seed, content: content)?.id,
                           meta.randomPath(seed: seed, content: content)?.id)
        }
    }

    func testRandomPathIsNilWhenNoPathCanBegin() {
        let library = TestContent.library
        let content = ContentLibrary(items: library.items, enemies: library.enemies, regions: library.regions,
                                     boons: library.boons, paths: [], cosmetics: library.cosmetics,
                                     recipes: library.recipes, patterns: library.patterns, balance: library.balance)
        XCTAssertNil(MetaProgress().randomPath(seed: 7, content: content))
    }

    func testStartingItemsAreTheOnesWithoutACost() {
        let meta = MetaProgress()
        let available = meta.availableItemIDs(content)
        XCTAssertEqual(available, Set(content.shopItems.filter { $0.unlockCost == nil }.map(\.id)))
        XCTAssertEqual(available.count, 39, "13 Sword and neutral, 6 each for Alchemy, Mage and Formation, and the 8 Status Items of GDD 14p")
    }

    func testUnlockSpendsInsight() throws {
        var meta = MetaProgress()
        meta.insight = 30
        try meta.unlock("ghost_needle", content: content)
        XCTAssertEqual(meta.insight, 15)
        XCTAssertTrue(meta.availableItemIDs(content).contains("ghost_needle"))
        XCTAssertThrowsError(try meta.unlock("ghost_needle", content: content)) { XCTAssertEqual($0 as? MetaError, .alreadyUnlocked) }
        XCTAssertThrowsError(try meta.unlock("sword_intent_scroll", content: content)) { XCTAssertEqual($0 as? MetaError, .notEnoughInsight) }
        XCTAssertThrowsError(try meta.unlock("rusty_jian", content: content), "starting Items are never bought")
    }

    func testShopOnlyOffersUnlockedItems() {
        let meta = MetaProgress()
        var run = Run(content: content, seed: 4, unlockedItemIDs: meta.availableItemIDs(content))
        for _ in 0..<30 {
            XCTAssertTrue(run.state.shop.allSatisfy { meta.availableItemIDs(content).contains($0!.itemID) })
            run = Run(content: content, state: { var s = run.state; s.spiritStones = 100; return s }())
            try? run.reroll()
        }
    }

    func testRunWithoutAPoolOffersEveryItem() {
        XCTAssertNil(Run(content: content, seed: 4).state.itemPool)
    }

    func testPathsUnlockByTotalBossesDefeated() {
        var meta = MetaProgress()
        let alchemy = content.path("alchemy")!
        XCTAssertTrue(meta.isUnlocked(content.path("sword")!))
        XCTAssertFalse(meta.isUnlocked(alchemy))
        meta.bossesDefeated = alchemy.unlockAfterBosses
        XCTAssertTrue(meta.isUnlocked(alchemy))
    }

    // MARK: Collection Log

    func testFirstPurchaseDiscoversAndPaysOnce() {
        var meta = MetaProgress()
        XCTAssertEqual(meta.recordPurchase("rusty_jian", content: content), content.balance.insightPerDiscovery)
        XCTAssertEqual(meta.recordPurchase("rusty_jian", content: content), 0)
        XCTAssertEqual(meta.collection["rusty_jian"], CollectionEntry(timesBought: 2))
        XCTAssertFalse(meta.isDiscovered("flying_dagger"))
    }

    // MARK: Run rewards

    func testDefeatPaysForRoundsClearedAndBosses() {
        var state = Run(content: content, seed: 1).state
        state.round = 6
        state.roundsCleared = 5
        state.bossesDefeated = 1
        var meta = MetaProgress()
        let r = meta.recordRun(state, ending: .defeat, content: content)
        let b = content.balance
        XCTAssertEqual(r.total, 5 * b.insightPerRoundCleared + b.insightPerBoss)
        XCTAssertEqual(meta.insight, r.total)
        XCTAssertEqual(meta.bossesDefeated, 1)
        XCTAssertEqual(meta.runsFinished, 1)
        XCTAssertEqual(meta.bestRound, 6)
    }

    func testVictoryPaysTheBonus() {
        var state = Run(content: content, seed: 1).state
        state.round = 18
        state.roundsCleared = 18
        state.bossesDefeated = 3
        state.phase = .cashedOut
        var meta = MetaProgress()
        let r = meta.recordRun(state, ending: .cashOut, content: content)
        let b = content.balance
        XCTAssertEqual(r.total, 18 * b.insightPerRoundCleared + 3 * b.insightPerBoss + b.insightForVictory)
        XCTAssertEqual(meta.victories, 1)
    }

    func testAbandonPaysPartialButIsNotAFinishedRun() {
        var state = Run(content: content, seed: 1).state
        state.round = 3
        state.roundsCleared = 2
        var meta = MetaProgress()
        let r = meta.recordRun(state, ending: .abandoned, content: content)
        XCTAssertEqual(r.total, 2 * content.balance.insightPerRoundCleared)
        XCTAssertEqual(meta.runsFinished, 0)
    }

    func testRunCountsBossesItBeats() throws {
        var state = Run(content: content, seed: 9).state
        state.round = 4
        state.upcomingEnemies = ["fang_wolf"]
        var run = Run(content: content, state: state)
        try run.fight()
        XCTAssertEqual(run.state.bossesDefeated, 0, "fang_wolf is not a Boss")

        state.upcomingEnemies = ["boss_tribulation"]
        state.spiritStones = 200
        run = Run(content: content, state: state)
        for _ in 0..<4 { for slot in 0..<5 { try? run.buy(slot: slot) }; try? run.reroll() }
        let report = try run.fight()
        XCTAssertEqual(run.state.bossesDefeated, report.outcome == .victory ? 1 : 0)
    }

    // MARK: Daily Check-In

    func testCheckInOncePerDay() {
        var meta = MetaProgress()
        XCTAssertNotNil(meta.checkIn(today: 100, content: content))
        XCTAssertNil(meta.checkIn(today: 100, content: content))
        XCTAssertFalse(meta.canCheckIn(today: 100))
        XCTAssertTrue(meta.canCheckIn(today: 101))
    }

    func testSevenDayCycleGivesInsightJadeAndAFreeFateLot() {
        // GDD 14ad, M49d (tune).
        XCTAssertEqual(content.balance.checkInRewards,
                       [.insight(5), .insight(5), .jade(10), .insight(8), .insight(10), .jade(10), .fateLot(1)])
        var meta = MetaProgress()
        for (index, reward) in content.balance.checkInRewards.enumerated() {
            let result = meta.checkIn(today: index + 1, content: content)!
            XCTAssertEqual(result.day, index + 1)
            XCTAssertEqual(result.reward, reward)
        }
        XCTAssertEqual(meta.insight, 28)
        XCTAssertEqual(meta.jade, 20)
        XCTAssertEqual(meta.freeFateLots, 1)
        XCTAssertTrue(meta.ownedCosmetics.isEmpty, "day 7 no longer gives a theme")
        XCTAssertEqual(meta.checkIn(today: 8, content: content)?.day, 1, "cycle restarts")
    }

    func testMissingDaysDoesNotResetTheCycle() {
        var meta = MetaProgress()
        _ = meta.checkIn(today: 1, content: content)
        _ = meta.checkIn(today: 2, content: content)
        XCTAssertEqual(meta.checkIn(today: 30, content: content)?.day, 3)
    }

    func testFreeFateLotsAddUpAndSurviveASave() throws {
        var meta = MetaProgress()
        for week in 0..<2 { for day in 1...7 { _ = meta.checkIn(today: week * 7 + day, content: content) } }
        XCTAssertEqual(meta.freeFateLots, 2)
        XCTAssertEqual(try MetaSave.decode(MetaSave.encode(meta)).freeFateLots, 2)
    }

    // MARK: Cosmetics

    func testCosmeticsMustBeOwnedToSelect() throws {
        var meta = MetaProgress()
        let locked = content.cosmetics.first { !$0.starting }!
        XCTAssertThrowsError(try meta.select(cosmetic: locked.id, content: content))
        XCTAssertTrue(meta.activeCosmetic(content)!.starting)
        meta.ownedCosmetics.insert(locked.id)
        try meta.select(cosmetic: locked.id, content: content)
        XCTAssertEqual(meta.activeCosmetic(content)?.id, locked.id)
    }

    // MARK: Saving

    func testMetaSaveRoundTrips() throws {
        var meta = MetaProgress()
        meta.insight = 42
        meta.recordPurchase("whetstone", content: content)
        _ = meta.checkIn(today: 5, content: content)
        XCTAssertEqual(try MetaSave.decode(try MetaSave.encode(meta)), meta)
    }

    func testCollectionFromBeforeM13Loads() throws {
        // "best Tier" became "times crafted" (GDD 14k).
        let data = Data(#"{"timesBought": 3, "bestTier": 2}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(CollectionEntry.self, from: data), CollectionEntry(timesBought: 3))
    }
}

final class SettingsTests: XCTestCase {
    func testSettingsRoundTrip() throws {
        var settings = Settings()
        settings.music = false
        settings.tutorialStep = 2
        settings.seenTips = ["boss", "sect.mage"]
        XCTAssertEqual(try SettingsSave.decode(SettingsSave.encode(settings)), settings)
    }

    func testMissingKeysTakeDefaults() throws {
        let data = Data(#"{"schemaVersion": \#(GameCore.saveSchemaVersion), "settings": {"music": false}}"#.utf8)
        let settings = try SettingsSave.decode(data)
        XCTAssertFalse(settings.music)
        XCTAssertTrue(settings.haptics)
        XCTAssertTrue(settings.soundEffects)
        XCTAssertEqual(settings.tutorialStep, 0)
        XCTAssertFalse(settings.guidedRunDone)
        XCTAssertEqual(settings.seenTips, [])
    }

    func testWrongSchemaVersionIsRefused() {
        let data = Data(#"{"schemaVersion": 999, "settings": {}}"#.utf8)
        XCTAssertThrowsError(try SettingsSave.decode(data))
    }

    /// GDD 14ab: a player who saw all four pre-M47 tips is not given the guided Run.
    func testOldTutorialProgressCarriesOver() throws {
        func load(_ step: Int) throws -> Settings {
            try SettingsSave.decode(Data(#"{"schemaVersion": \#(GameCore.saveSchemaVersion), "settings": {"tutorialStep": \#(step)}}"#.utf8))
        }
        XCTAssertTrue(try load(4).guidedRunDone)
        XCTAssertFalse(try load(2).guidedRunDone)
    }

    func testReplayTutorial() {
        var settings = Settings()
        settings.tutorialStep = 5
        settings.guidedRunDone = true
        settings.seenTips = ["cells"]
        settings.replayTutorial()
        XCTAssertEqual(settings.tutorialStep, 0)
        XCTAssertFalse(settings.guidedRunDone)
        XCTAssertTrue(settings.seenTips.isEmpty)
    }
}
