import XCTest
@testable import GameCore

/// M8: free arrangement, the Legal Arrangement, the Storage Ring and buying by dragging
/// (GDD sections 3 and 9, 14i; ADR 0005).
final class ArrangementTests: XCTestCase {
    let content = TestContent.library

    func run(offers: [ShopOffer], stones: Int = 200) -> Run {
        var state = Run(content: content, seed: 1).state
        state.shop = offers
        state.spiritStones = stones
        return Run(content: content, state: state)
    }

    func offer(_ id: String) -> ShopOffer {
        ShopOffer(itemID: id, price: content.price(of: id))
    }

    // MARK: Legal Arrangement

    func testFightIsRefusedUntilTheBackpackIsLegal() throws {
        var r = run(offers: [offer("flying_dagger"), offer("lucky_coin")])
        try r.buy(slot: 0, at: Cell(1, 2))
        try r.buy(slot: 1, at: Cell(1, 2))
        XCTAssertFalse(r.canFight)
        XCTAssertThrowsError(try r.fight()) { XCTAssertEqual($0 as? RunError, .illegalArrangement) }
        let coin = r.state.backpack.items[1].id
        try r.move(coin, to: Cell(0, 0))
        XCTAssertFalse(r.canFight, "(0,0) is locked")
        try r.move(coin, to: Cell(2, 2))
        XCTAssertTrue(r.canFight)
        XCTAssertNoThrow(try r.fight())
    }

    func testDragBuyLandsWhereDroppedWithItsRotation() throws {
        var r = run(offers: [offer("rusty_jian")])
        try r.buy(slot: 0, at: Cell(1, 2), rotation: 1)
        XCTAssertEqual(r.state.backpack.items[0].cells, [Cell(1, 2), Cell(2, 2)], "a 1x2 turned flat")
        XCTAssertNil(r.state.shop[0])
    }

    func testDragBuyOffTheGridIsRefusedAndFree() throws {
        var r = run(offers: [offer("rusty_jian")], stones: 10)
        XCTAssertThrowsError(try r.buy(slot: 0, at: Cell(5, 6))) { XCTAssertEqual($0 as? RunError, .offGrid) }
        XCTAssertEqual(r.state.spiritStones, 10)
        XCTAssertNotNil(r.state.shop[0])
    }

    func testRecipesIgnoreIllegallyPlacedItems() throws {
        // Rusty Jian + Whetstone make Honed Jian when side by side.
        var r = run(offers: [offer("rusty_jian"), offer("whetstone")])
        try r.buy(slot: 0, at: Cell(1, 2))
        // The Whetstone overlaps the jian's lower cell and also touches it: no Recipe.
        let events = try r.buy(slot: 1, at: Cell(1, 3))
        XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(r.state.backpack.items.count, 2)
        let stone = r.state.backpack.items[1].id
        let crafted = try r.move(stone, to: Cell(2, 2))
        XCTAssertEqual(crafted.first?.recipeID, "honed_jian")
    }

    func testThreeCopiesNoLongerRefine() throws {
        // Copy Refinement is gone (ADR 0006): three daggers stay three daggers.
        var r = run(offers: Array(repeating: offer("flying_dagger"), count: 3))
        for slot in 0..<3 { XCTAssertEqual(try r.buy(slot: slot), []) }
        XCTAssertEqual(r.state.backpack.items.map(\.itemID), Array(repeating: "flying_dagger", count: 3))
    }

    // MARK: Storage Ring

    func testBuyGoesToTheStorageRingWhenTheBackpackIsFull() throws {
        var full = run(offers: [offer("heavy_broadsword"), offer("heavy_broadsword"), offer("rusty_jian"),
                                offer("rusty_jian"), offer("flying_dagger")])
        // Two 2 by 2 broadswords and two jians turned flat fill the 4 by 3 start.
        try full.buy(slot: 0, at: Cell(1, 2))
        try full.buy(slot: 1, at: Cell(3, 2))
        try full.buy(slot: 2, at: Cell(1, 4), rotation: 1)
        try full.buy(slot: 3, at: Cell(3, 4), rotation: 1)
        XCTAssertNil(full.state.backpack.firstFit(footprint: [Cell(0, 0)]))
        try full.buy(slot: 4)
        XCTAssertEqual(full.storage.map(\.itemID), ["flying_dagger"])
        XCTAssertEqual(full.state.backpack.items.count, 4)
    }

    func testStorageRingFullRefuses() throws {
        var r = run(offers: [offer("flying_dagger"), offer("lucky_coin"), offer("whetstone"),
                             offer("jade_pendant"), offer("flying_dagger"), offer("flying_dagger")])
        for slot in 0..<3 { try r.buyToStorage(slot: slot) }
        XCTAssertFalse(r.storageHasRoom)
        XCTAssertThrowsError(try r.buyToStorage(slot: 3)) { XCTAssertEqual($0 as? RunError, .storageFull) }
        try r.buy(slot: 4, at: Cell(1, 1))
        XCTAssertThrowsError(try r.buyToStorage(slot: 5)) { XCTAssertEqual($0 as? RunError, .storageFull) }
    }

    func testStoredItemsDoNothingInBattle() throws {
        var r = run(offers: [offer("heavy_broadsword")])
        try r.buyToStorage(slot: 0)
        XCTAssertTrue(r.analysis.items.isEmpty)
        let report = try r.fight()
        XCTAssertTrue(report.contributions.isEmpty || report.contributions.values.allSatisfy { $0.damage == 0 })
    }

    func testStoreMoveOutRotateAndSell() throws {
        var r = run(offers: [offer("rusty_jian"), offer("heavy_broadsword")], stones: 20)
        try r.buy(slot: 0, at: Cell(1, 1))
        let jian = r.state.backpack.items[0].id
        try r.store(jian)
        XCTAssertTrue(r.state.backpack.items.isEmpty)
        XCTAssertEqual(r.storage.map(\.id), [jian])
        try r.rotate(jian)
        XCTAssertEqual(r.storage[0].rotation, 1)
        try r.move(jian, to: Cell(1, 4))
        XCTAssertTrue(r.storage.isEmpty)
        XCTAssertEqual(r.state.backpack.item(jian)?.cells, [Cell(1, 4), Cell(2, 4)], "keeps its rotation")

        try r.buyToStorage(slot: 1)
        let sword = r.storage[0].id
        let before = r.state.spiritStones
        try r.sell(sword)
        XCTAssertEqual(r.state.spiritStones, before + content.sellValue(of: "heavy_broadsword"))
        XCTAssertTrue(r.storage.isEmpty)
    }

    func testStorageRingIsSavedAndOldSavesStillLoad() throws {
        var r = run(offers: [offer("flying_dagger")])
        try r.buyToStorage(slot: 0)
        let restored = try RunSave.decode(try RunSave.encode(r.state))
        XCTAssertEqual(restored.storage?.map(\.itemID), ["flying_dagger"])

        // A save from before M8 has no "storage" key.
        var json = try JSONSerialization.jsonObject(with: try RunSave.encode(Run(content: content, seed: 2).state)) as! [String: Any]
        var state = json["state"] as! [String: Any]
        state.removeValue(forKey: "storage")
        json["state"] = state
        let old = try RunSave.decode(try JSONSerialization.data(withJSONObject: json))
        XCTAssertTrue(Run(content: content, state: old).storage.isEmpty)
    }
}
