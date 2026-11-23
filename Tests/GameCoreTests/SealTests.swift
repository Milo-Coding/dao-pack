import XCTest
@testable import GameCore

/// Sealing shop offers (GDD 14j): a Sealed offer stays through rerolls and new Rounds.
final class SealTests: XCTestCase {
    let content = TestContent.library

    /// A fresh Run with plenty of Spirit Stones and two Heavy Broadswords, enough to win Round 1.
    func strongRun(seed: UInt64 = 1) -> Run {
        var state = Run(content: content, seed: seed).state
        state.spiritStones = 100
        let sword = content.item("heavy_broadsword")!
        state.backpack = Backpack(columns: state.backpack.columns, rows: state.backpack.rows, unlocked: state.backpack.unlocked,
                                  items: [PlacedItem(id: 900, itemID: sword.id, tier: 2, footprint: sword.footprint, origin: Cell(1, 1)),
                                          PlacedItem(id: 901, itemID: sword.id, tier: 2, footprint: sword.footprint, origin: Cell(1, 3))])
        return Run(content: content, state: state)
    }

    func testSealToggles() throws {
        var run = strongRun()
        try run.toggleSeal(slot: 2)
        XCTAssertTrue(run.state.shop[2]!.isSealed)
        try run.toggleSeal(slot: 2)
        XCTAssertFalse(run.state.shop[2]!.isSealed)
    }

    func testSealedOfferSurvivesAReroll() throws {
        var run = strongRun()
        let kept = run.state.shop[1]!
        try run.toggleSeal(slot: 1)
        try run.reroll()
        XCTAssertEqual(run.state.shop[1]?.itemID, kept.itemID)
        XCTAssertEqual(run.state.shop[1]?.tier, kept.tier)
        XCTAssertEqual(run.state.shop[1]?.price, kept.price)
        XCTAssertTrue(run.state.shop[1]!.isSealed)
        XCTAssertEqual(run.state.shop.count, content.balance.shopSize)
    }

    func testSealedOfferSurvivesANewRound() throws {
        var run = strongRun()
        let kept = run.state.shop[3]!
        try run.toggleSeal(slot: 3)
        let report = try run.fight()
        XCTAssertEqual(report.outcome, .victory)
        XCTAssertEqual(run.state.round, 2)
        XCTAssertEqual(run.state.shop[3]?.itemID, kept.itemID)
        XCTAssertEqual(run.state.shop[3]?.price, kept.price, "keeps its price")
        XCTAssertTrue(run.state.shop[3]!.isSealed, "stays Sealed until bought or unsealed")
    }

    func testBuyingASealedOfferEmptiesTheSlot() throws {
        var run = strongRun()
        try run.toggleSeal(slot: 0)
        try run.buy(slot: 0)
        XCTAssertNil(run.state.shop[0])
        try run.reroll()
        XCTAssertNotNil(run.state.shop[0], "the empty slot is drawn again")
        XCTAssertFalse(run.state.shop[0]!.isSealed)
    }

    func testAllSealedDisablesReroll() throws {
        var run = strongRun()
        for slot in run.state.shop.indices { try run.toggleSeal(slot: slot) }
        XCTAssertFalse(run.canReroll)
        let stones = run.state.spiritStones
        XCTAssertThrowsError(try run.reroll()) { XCTAssertEqual($0 as? RunError, .allSealed) }
        XCTAssertEqual(run.state.spiritStones, stones, "a refused reroll costs nothing")
        try run.toggleSeal(slot: 0)
        XCTAssertTrue(run.canReroll)
    }

    func testSealingAnEmptySlotIsRefused() throws {
        var run = strongRun()
        try run.buy(slot: 0)
        XCTAssertThrowsError(try run.toggleSeal(slot: 0)) { XCTAssertEqual($0 as? RunError, .soldOut) }
    }

    func testUnsealedSlotsDrawExactlyAsWithoutSeals() throws {
        // With no Seals, a reroll draws what it always did: the same seed gives the same shop.
        var a = strongRun(seed: 42), b = strongRun(seed: 42)
        try a.reroll(); try b.reroll()
        XCTAssertEqual(a.state.shop, b.state.shop)
        XCTAssertTrue(a.state.shop.allSatisfy { $0?.sealed == nil })
    }

    func testSealsAreDeterministic() throws {
        var a = strongRun(seed: 9), b = strongRun(seed: 9)
        for run in [0, 1] {
            var r = run == 0 ? a : b
            try r.toggleSeal(slot: 4)
            try r.reroll()
            _ = try r.fight()
            if run == 0 { a = r } else { b = r }
        }
        XCTAssertEqual(a.state.shop, b.state.shop)
    }

    func testOldSavesWithoutSealsStillLoad() throws {
        let json = #"{"itemID":"rusty_jian","tier":1,"price":3}"#
        let offer = try JSONDecoder().decode(ShopOffer.self, from: Data(json.utf8))
        XCTAssertFalse(offer.isSealed)
    }
}
