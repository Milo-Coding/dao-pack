import XCTest
@testable import GameCore

final class RunTests: XCTestCase {
    let content = TestContent.library

    /// A Run whose shop is replaced with fixed offers, for economy tests.
    func run(offers: [ShopOffer], stones: Int = 100) -> Run { .scenario(stones: stones, offers: offers) }

    func testNewRunStartsPerBalance() {
        let r = Run(content: content, seed: 1)
        XCTAssertEqual(r.state.round, 1)
        XCTAssertEqual(r.state.spiritStones, content.balance.startingSpiritStones)
        XCTAssertEqual(r.state.shop.count, content.balance.shopSize)
        XCTAssertEqual(r.state.backpack.unlocked.count, 12)
        XCTAssertFalse(r.state.upcomingEnemies.isEmpty)
        XCTAssertTrue(r.state.shop.allSatisfy { content.tier(of: $0!.itemID) == 1 }, "Round 1 is Tier 1 only")
    }

    /// The Simulator's Item check fights trial battles; they must match the real one and change nothing.
    func testTrialFightMatchesFightAndChangesNothing() throws {
        var r = run(offers: [offer("rusty_jian")], stones: 10)
        _ = try r.buy(slot: 0)
        let before = r.state
        let trial = r.trialFight(r.state.backpack)
        XCTAssertEqual(r.state, before)
        let real = try r.fight()
        XCTAssertEqual(trial, real)

        var empty = before.backpack
        for item in empty.items { _ = try empty.remove(item.id) }
        let without = Run(content: content, state: before).trialFight(empty)
        XCTAssertTrue(without.contributions.isEmpty, "an empty Backpack does nothing")
        XCTAssertLessThan(without.endHealth, real.endHealth)
    }

    func testBuyPlacesItemAndCharges() throws {
        var r = run(offers: [offer("rusty_jian")], stones: 10)
        try r.buy(slot: 0)
        XCTAssertEqual(r.state.spiritStones, 7)
        XCTAssertEqual(r.state.backpack.items.count, 1)
        XCTAssertNil(r.state.shop[0])
        XCTAssertThrowsError(try r.buy(slot: 0)) { XCTAssertEqual($0 as? RunError, .soldOut) }
    }

    func testCannotBuyWithoutSpiritStones() {
        var r = run(offers: [offer("heavy_broadsword")], stones: 4)
        XCTAssertThrowsError(try r.buy(slot: 0)) { XCTAssertEqual($0 as? RunError, .notEnoughSpiritStones) }
    }

    func testSellReturnsHalfRoundedDown() throws {
        var r = run(offers: [offer("thunder_saber")], stones: 4)
        try r.buy(slot: 0)
        let id = r.state.backpack.items[0].id
        try r.sell(id)
        XCTAssertEqual(r.state.spiritStones, 2, "price 4 sells for 2")
        XCTAssertTrue(r.state.backpack.items.isEmpty)
    }

    func testNoRoomAnywhereRejectsPurchase() throws {
        var r = run(offers: Array(repeating: offer("heavy_broadsword"), count: 6), stones: 200)
        // Two 2x2 fill 8 of 12 starting cells; the next three go to the Storage Ring.
        for slot in 0..<5 { try r.buy(slot: slot) }
        XCTAssertEqual(r.state.backpack.items.count, 2)
        XCTAssertEqual(r.storage.count, 3)
        XCTAssertThrowsError(try r.buy(slot: 5)) { XCTAssertEqual($0 as? RunError, .noRoom) }
    }

    func testPricesComeFromTierWithOverrides() {
        XCTAssertEqual(content.balance.tierPrices, [3, 6, 10, 15, 21, 28])
        XCTAssertEqual(content.price(of: "rusty_jian"), 3, "Tier 1, no override")
        XCTAssertEqual(content.price(of: "thunder_saber"), 4, "its own price")
        XCTAssertEqual(content.price(of: "honed_jian"), 6, "Tier 2")
        XCTAssertEqual(content.price(of: "twin_dragon_jian"), 15, "Tier 4")
        XCTAssertEqual(content.price(of: "heaven_splitting_sword"), 28, "Tier 6")
        XCTAssertEqual(content.sellValue(of: "minor_healing_pill"), 1, "half, rounded down")
    }

    func testRerollCostsRiseAfterTheFreeOne() throws {
        var r = run(offers: [], stones: 10)
        XCTAssertEqual(r.rerollCost, 0)
        try r.reroll()
        XCTAssertEqual(r.state.spiritStones, 10)
        XCTAssertEqual(r.rerollCost, 1)
        try r.reroll()
        XCTAssertEqual(r.rerollCost, 2)
        try r.reroll()
        XCTAssertEqual(r.state.spiritStones, 7)
    }

    func testWinningAdvancesRoundAndPaysIncome() throws {
        var state = Run(content: content, seed: 3).state
        state.upcomingEnemies = ["fang_wolf"]
        var r = Run(content: content, state: state)
        for _ in 0..<3 { try? r.buy(slot: r.state.shop.firstIndex { $0 != nil && $0!.price <= r.state.spiritStones } ?? 0) }
        let stonesBefore = r.state.spiritStones
        let income = r.income
        let report = try r.fight()
        XCTAssertEqual(report.outcome, .victory)
        XCTAssertEqual(r.state.round, 2)
        XCTAssertEqual(r.state.spiritStones, stonesBefore + income)
        XCTAssertEqual(r.state.rerollsThisRound, 0)
    }

    func testEmptyBackpackLosesAndEndsTheRun() throws {
        var r = Run(content: content, seed: 5)
        let report = try r.fight()
        XCTAssertEqual(report.outcome, .defeat)
        XCTAssertEqual(r.state.phase, .defeat)
        XCTAssertThrowsError(try r.fight())
    }

    func testBreakthroughUnlocksCellsHealsAndOffersBoons() throws {
        var state = Run(content: content, seed: 9).state
        state.round = 6
        // Enough health to outlast the wolf, but not full, so the Breakthrough's heal shows.
        state.health = 90
        state.upcomingEnemies = ["fang_wolf"]
        state.spiritStones = 100
        // A strong sword in the first unlocked cells, so the win does not hang on the shop.
        let sword = content.item("heaven_splitting_sword")!
        let origin = state.backpack.unlocked.sorted { ($0.row, $0.column) < ($1.row, $1.column) }.first!
        try state.backpack.place(placed(state.nextInstanceID, sword, at: origin))
        state.nextInstanceID += 1
        var r = Run(content: content, state: state)
        let report = try r.fight()
        XCTAssertEqual(report.outcome, .victory, report.endNote)
        guard case .breakthrough(let offers) = r.state.phase else { return XCTFail("expected Breakthrough") }
        XCTAssertEqual(offers.count, 3)
        XCTAssertEqual(r.state.backpack.unlocked.count, 17, "12 at the start and the 5-cell left column")
        XCTAssertEqual(r.state.health, r.maxHealth)
        try r.chooseBoon(offers[0])
        XCTAssertEqual(r.state.round, 7)
        XCTAssertEqual(r.state.boonIDs, [offers[0]])
        XCTAssertEqual(r.state.phase, .shop)
    }

    func testSaveRoundTrips() throws {
        var r = Run(content: content, seed: 11)
        try? r.buy(slot: 0)
        let data = try RunSave.encode(r.state)
        let restored = try RunSave.decode(data)
        XCTAssertEqual(restored, r.state)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        XCTAssertEqual(json["schemaVersion"] as? Int, GameCore.runSchemaVersion)
    }

    func testSaveRejectsUnknownSchemaVersion() throws {
        let data = try RunSave.encode(Run(content: content, seed: 1).state)
        var json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        json["schemaVersion"] = 999
        XCTAssertThrowsError(try RunSave.decode(try JSONSerialization.data(withJSONObject: json)))
        XCTAssertThrowsError(try RunSave.load(try JSONSerialization.data(withJSONObject: json)), "newer than this build")
    }

    /// A Run saved before M13 (schema 1, with Tiers on Items and offers) cannot carry on, but
    /// is read far enough to pay partial rewards (GDD 14k).
    func testOldSchemaRunIsOutdatedButReadableForRewards() throws {
        var state = Run(content: content, seed: 4).state
        state.round = 6
        state.roundsCleared = 5
        state.bossesDefeated = 1
        var json = try JSONSerialization.jsonObject(with: try RunSave.encode(state)) as! [String: Any]
        json["schemaVersion"] = 1
        var saved = json["state"] as! [String: Any]
        saved["shop"] = [["itemID": "rusty_jian", "tier": 2, "price": 6]]
        json["state"] = saved
        let data = try JSONSerialization.data(withJSONObject: json)
        XCTAssertThrowsError(try RunSave.decode(data))
        guard case .outdated(let old?) = try RunSave.load(data) else { return XCTFail("expected an outdated Run") }
        var meta = MetaProgress()
        let rewards = meta.recordRun(old, ending: .abandoned, content: content)
        XCTAssertEqual(rewards.roundsCleared, 5)
        XCTAssertEqual(rewards.bossesDefeated, 1)
        XCTAssertGreaterThan(meta.insight, 0)
    }

    /// A version 2 Run (before M33) cannot carry on either. Fields that older saves left out
    /// get their starting values when read, so even the oldest is read for its rewards.
    func testVersion2RunMissingLaterFieldsIsReadForRewards() throws {
        var state = Run(content: content, seed: 4).state
        state.round = 7
        state.phase = .breakthrough(offers: [])
        state.bossesDefeated = 1
        var json = try JSONSerialization.jsonObject(with: try RunSave.encode(state)) as! [String: Any]
        json["schemaVersion"] = 2
        var saved = json["state"] as! [String: Any]
        for key in ["itemPool", "bossesDefeated", "endless", "roundsCleared", "storage", "regionIDs", "endlessRegionIDs",
                    "endlessBossIDs", "cellsBought", "encounterPlans", "bonusMaxHealth"] {
            saved.removeValue(forKey: key)
        }
        json["state"] = saved
        guard case .outdated(let old?) = try RunSave.load(try JSONSerialization.data(withJSONObject: json)) else {
            return XCTFail("expected an outdated Run")
        }
        XCTAssertEqual(old.roundsCleared, 7, "a Round in its Boons is won")
        XCTAssertEqual(old.bossesDefeated, 0)
        XCTAssertFalse(old.endless)
        XCTAssertTrue(old.storage.isEmpty)
        XCTAssertEqual(old.cellsBought, 0)
    }

    // MARK: Questions the views ask (ADR 0009)

    func testCanAffordFollowsSpiritStonesAndSoldOutSlots() throws {
        var r = run(offers: [offer("flying_dagger"), offer("heavy_broadsword")], stones: content.price(of: "flying_dagger"))
        XCTAssertTrue(r.canAfford(slot: 0))
        XCTAssertEqual(r.canAfford(slot: 1), content.price(of: "heavy_broadsword") <= content.price(of: "flying_dagger"))
        XCTAssertFalse(r.canAfford(slot: 5), "no such slot")
        try r.buy(slot: 0)
        XCTAssertFalse(r.canAfford(slot: 0), "sold out")
    }

    func testCellPriceRiseAndAffordability() throws {
        var r = Run.scenario(stones: 0)
        XCTAssertFalse(r.canAffordCell)
        XCTAssertEqual(r.cellPriceRise, content.cellPrice(bought: 1) - content.cellPrice(bought: 0))
        r = .scenario(stones: r.cellPrice)
        XCTAssertTrue(r.canAffordCell)
        XCTAssertEqual(Describe.cellOffer(r), "Yours for the rest of the Run. Next one +\(r.cellPriceRise).")
    }

    func testRuleTextIsWrittenFromTheNumbers() {
        XCTAssertEqual(Describe.regionShape(content),
                       "Each Region is 6 Rounds: four fights, one Fortuitous Encounter in place of a battle, then the Region's Boss.")
        XCTAssertTrue(Describe.endlessOffer(content).contains("keep only \(content.balance.endless.defeatKeepsPercent)%"))
    }
}
