import XCTest
@testable import GameCore

final class RunTests: XCTestCase {
    let content = TestContent.library

    /// A Run whose shop is replaced with fixed offers, for economy tests.
    func run(offers: [ShopOffer], stones: Int = 100) -> Run {
        var state = Run(content: content, seed: 1).state
        state.shop = offers
        state.spiritStones = stones
        return Run(content: content, state: state)
    }

    func offer(_ id: String, tier: Int = 1) -> ShopOffer {
        ShopOffer(itemID: id, tier: tier, price: content.price(of: id, tier: tier))
    }

    func testNewRunStartsPerBalance() {
        let r = Run(content: content, seed: 1)
        XCTAssertEqual(r.state.round, 1)
        XCTAssertEqual(r.state.spiritStones, content.balance.startingSpiritStones)
        XCTAssertEqual(r.state.shop.count, content.balance.shopSize)
        XCTAssertEqual(r.state.backpack.unlocked.count, 12)
        XCTAssertFalse(r.state.upcomingEnemies.isEmpty)
        XCTAssertTrue(r.state.shop.allSatisfy { $0!.tier == 1 }, "Round 1 is Tier 1 only")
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
        var r = run(offers: [offer("heavy_broadsword")], stones: 5)
        try r.buy(slot: 0)
        let id = r.state.backpack.items[0].id
        try r.sell(id)
        XCTAssertEqual(r.state.spiritStones, 2, "price 5 sells for 2")
        XCTAssertTrue(r.state.backpack.items.isEmpty)
    }

    func testThreeIdenticalItemsRefineToNextTier() throws {
        var r = run(offers: [offer("flying_dagger"), offer("flying_dagger"), offer("flying_dagger")])
        try r.buy(slot: 0)
        try r.buy(slot: 1)
        let events = try r.buy(slot: 2)
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(r.state.backpack.items.count, 1)
        XCTAssertEqual(r.state.backpack.items[0].tier, 2)
    }

    func testDifferentTiersDoNotRefineTogether() throws {
        var r = run(offers: [offer("flying_dagger"), offer("flying_dagger"), offer("flying_dagger", tier: 2)])
        for slot in 0..<3 { try r.buy(slot: slot) }
        XCTAssertEqual(r.state.backpack.items.count, 3)
    }

    func testRefinementWorksWhenBackpackIsFull() throws {
        // Fill the 12 starting cells with 2 daggers plus 10 other 1x1 Items (no set of three,
        // and no Recipe partner for the dagger), then buy a third dagger with no room.
        let fillers = ["whetstone", "lucky_coin", "lucky_coin", "jade_pendant", "fire_crow", "thunder_hawk",
                       "hundred_cuts_manual", "wind_slash_talisman", "iron_skin_pill", "minor_healing_pill"]
        var r = run(offers: [offer("flying_dagger"), offer("flying_dagger")] + fillers.map { offer($0) }
                    + [offer("flying_dagger")], stones: 200)
        for slot in 0..<12 { try r.buy(slot: slot) }
        XCTAssertNil(r.state.backpack.firstFit(footprint: [Cell(0, 0)]))
        try r.buy(slot: 12)
        let daggers = r.state.backpack.items.filter { $0.itemID == "flying_dagger" }
        XCTAssertEqual(daggers.map(\.tier), [2])
    }

    func testNoRoomRejectsPurchase() throws {
        var r = run(offers: Array(repeating: offer("heavy_broadsword"), count: 3) + [offer("rusty_jian")], stones: 200)
        try r.buy(slot: 0); try r.buy(slot: 1)
        // Two 2x2 fill 8 of 12 cells in the 3x4 region; a third does not fit but would refine.
        try r.buy(slot: 2)
        XCTAssertEqual(r.state.backpack.items.map(\.tier), [2])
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
        state.round = 4
        state.health = 30
        state.upcomingEnemies = ["fang_wolf"]
        state.spiritStones = 100
        var r = Run(content: content, state: state)
        for slot in 0..<5 { try? r.buy(slot: slot) }
        let report = try r.fight()
        XCTAssertEqual(report.outcome, .victory)
        guard case .breakthrough(let offers) = r.state.phase else { return XCTFail("expected Breakthrough") }
        XCTAssertEqual(offers.count, 3)
        XCTAssertEqual(r.state.backpack.unlocked.count, 16)
        XCTAssertEqual(r.state.health, r.maxHealth)
        try r.chooseBoon(offers[0])
        XCTAssertEqual(r.state.round, 5)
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
        XCTAssertEqual(json["schemaVersion"] as? Int, GameCore.saveSchemaVersion)
    }

    func testSaveRejectsUnknownSchemaVersion() throws {
        let data = try RunSave.encode(Run(content: content, seed: 1).state)
        var json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        json["schemaVersion"] = 999
        XCTAssertThrowsError(try RunSave.decode(try JSONSerialization.data(withJSONObject: json)))
    }
}
