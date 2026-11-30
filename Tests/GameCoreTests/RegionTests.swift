import XCTest
@testable import GameCore

final class RegionTests: XCTestCase {
    let content = TestContent.library

    // MARK: Content

    /// The first Region of each slot, as Runs from before M22 have them.
    var defaults: [RegionDefinition] { content.defaultRegionIDs.compactMap(content.region) }

    func testTwoRegionsPerSlotOfSixRoundsEachEndingWithTheirBoss() {
        XCTAssertEqual(content.regionSlots.map { $0.map(\.id) }, [["thunder_peak_foothills", "bamboo_sea"],
                                                                 ["jade_serpent_marsh", "ember_wastes"],
                                                                 ["mirror_palace", "frost_peak_monastery"]])
        XCTAssertEqual(content.balance.rounds, 18)
        XCTAssertEqual(content.roundsPerRegion, 6)
        XCTAssertEqual(content.balance.breakthroughRounds, [6, 12])
        XCTAssertTrue(content.regions.allSatisfy { $0.fights.count == 4 }, "4 fights, 1 Fortuitous Encounter and the Boss")
        for round in 1...18 {
            let region = content.region(round: round)!
            XCTAssertEqual(region.id, defaults[(round - 1) / 6].id, "Round \(round)")
            if round % 6 == 0 {
                XCTAssertEqual(content.enemyGroups(round: round), [[region.boss]])
            } else {
                XCTAssertFalse(content.enemyGroups(round: round).flatMap { $0 }.contains { content.enemy($0)!.boss ?? false })
            }
        }
        XCTAssertEqual(defaults.map(\.boss), ["boss_tribulation", "boss_jade_serpent", "boss_mirror_sovereign"])
        XCTAssertEqual(content.regions.map(\.favoredElement), [.lightning, .wood, .water, .fire, .metal, .water])
        // A slot's second Region favors another Element and features another family (GDD 14p).
        for slot in content.regionSlots {
            XCTAssertNotEqual(slot[0].favoredElement, slot[1].favoredElement)
            XCTAssertNotEqual(Set(slot[0].families), Set(slot[1].families))
        }
    }

    func testFourEnemiesPerFamilyPlusSixSignatureEnemies() {
        let ordinary = content.enemies.filter { $0.boss != true }
        let signatures = Set(content.regions.map(\.signatureEnemy))
        XCTAssertEqual(signatures.count, 6)
        let byFamily = Dictionary(grouping: ordinary.filter { !signatures.contains($0.id) }, by: \.family).mapValues(\.count)
        XCTAssertEqual(byFamily, ["Beasts": 4, "Spirits": 4, "Demons": 4, "Constructs": 4, "Rival Disciples": 4])
        XCTAssertEqual(ordinary.count, 26)
    }

    func testEveryOrdinaryEnemyAppearsInSomeRegion() {
        let used = content.regions.reduce(Set<String>()) { $0.union($1.enemyIDs) }
        for enemy in content.enemies where enemy.boss != true {
            XCTAssertTrue(used.contains(enemy.id), enemy.id)
        }
    }

    // MARK: Run

    func testRunStartsInTheFirstRegionAndFightsItsEnemies() {
        let run = Run(content: content, seed: 7)
        for (slot, id) in zip(content.regionSlots, run.regionIDs) {
            XCTAssertTrue(slot.map(\.id).contains(id), "one Region from each slot")
        }
        XCTAssertEqual(run.region?.id, run.regionIDs[0])
        XCTAssertTrue(run.region!.fights[0].contains(run.state.upcomingEnemies))
    }

    func testTheSeedPicksEitherRegionOfASlot() {
        let firsts = Set((1...40).map { Run(content: content, seed: UInt64($0)).regionIDs[0] })
        XCTAssertEqual(firsts, ["thunder_peak_foothills", "bamboo_sea"])
    }

    func testSavesFromBeforeRegionsGetTheDefaultRegions() throws {
        var state = Run(content: content, seed: 3).state
        state.regionIDs = nil
        state.cellsBought = nil
        let decoded = try RunSave.decode(try RunSave.encode(state))
        let run = Run(content: content, state: decoded)
        XCTAssertEqual(run.regionIDs, content.defaultRegionIDs)
        XCTAssertEqual(run.cellPrice, 4)
    }

    func testShopFavorsTheRegionsElement() {
        func count(_ element: Element, round: Int, weight: Double) -> Int {
            let library = TestContent.custom(items: content.items, enemies: content.enemies) { $0.regionFavoredWeight = weight }
            var total = 0
            for seed in 1...150 {
                var state = Run(content: library, seed: UInt64(seed)).state
                state.regionIDs = library.defaultRegionIDs
                state.round = round
                var run = Run(content: library, state: state)
                try? run.reroll()
                total += run.state.shop.compactMap { $0 }.filter { library.item($0.itemID)!.element == element }.count
            }
            return total
        }
        // Lightning in Thunder Peak, Water in the Marsh.
        XCTAssertGreaterThan(Double(count(.lightning, round: 2, weight: 2)), Double(count(.lightning, round: 2, weight: 1)) * 1.4)
        XCTAssertGreaterThan(Double(count(.water, round: 8, weight: 2)), Double(count(.water, round: 8, weight: 1)) * 1.4)
    }

    // MARK: Buying cells

    func testBuyableCellsTouchAnUnlockedCell() {
        let run = Run(content: content, seed: 1)
        // The 4 by 3 start (columns 1 to 4, rows 2 to 4) touches rows 1 and 5 (GDD 14w).
        XCTAssertEqual(run.buyableCells, [1, 2, 3, 4].flatMap { [Cell($0, 1), Cell($0, 5)] }.sorted())
    }

    func testBuyingCellsUnlocksThemAtRisingPrices() throws {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 100
        var run = Run(content: content, state: state)
        XCTAssertEqual(run.cellPrice, 4)
        try run.buyCell(Cell(1, 1))
        XCTAssertTrue(run.state.backpack.isUnlocked(Cell(1, 1)))
        XCTAssertEqual(run.state.spiritStones, 96)
        XCTAssertEqual(run.cellPrice, 6)
        // The top row opens once the row below it is bought.
        XCTAssertTrue(run.buyableCells.contains(Cell(1, 0)))
        try run.buyCell(Cell(1, 0))
        XCTAssertEqual(run.state.spiritStones, 90)
        XCTAssertEqual(run.cellPrice, 8)
        XCTAssertEqual(run.state.cellsBought, 2)
    }

    func testCornersWaitForTheirBreakthroughColumn() throws {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 200
        var run = Run(content: content, state: state)
        try run.buyCell(Cell(1, 1))
        try run.buyCell(Cell(1, 0))
        try run.buyCell(Cell(4, 5))
        try run.buyCell(Cell(4, 6))
        // Each corner touches a bought cell, but its side column is still locked.
        XCTAssertFalse(run.buyableCells.contains(Cell(0, 0)))
        XCTAssertFalse(run.buyableCells.contains(Cell(5, 6)))
        XCTAssertThrowsError(try run.buyCell(Cell(0, 0))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        // Breakthrough 1 opens the left column and with it the left corners only.
        var after = run.state
        after.backpack.unlock(content.balance.breakthroughUnlocks[0])
        run = Run(content: content, state: after)
        XCTAssertTrue(run.buyableCells.contains(Cell(0, 0)))
        XCTAssertTrue(run.buyableCells.contains(Cell(0, 6)))
        XCTAssertFalse(run.buyableCells.contains(Cell(5, 6)))
        after.backpack.unlock(content.balance.breakthroughUnlocks[1])
        run = Run(content: content, state: after)
        XCTAssertTrue(run.buyableCells.contains(Cell(5, 6)))
    }

    func testOlderSmallerGridsOnlySellCellsThatFit() {
        var state = Run(content: content, seed: 1).state
        state.backpack = Backpack(columns: 5, rows: 6, unlocked: Set((1...3).flatMap { c in (1...4).map { Cell(c, $0) } }))
        let run = Run(content: content, state: state)
        XCTAssertFalse(run.buyableCells.isEmpty)
        XCTAssertTrue(run.buyableCells.allSatisfy(run.state.backpack.contains))
    }

    func testCellsNotForSaleAreRefused() {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 100
        var run = Run(content: content, state: state)
        XCTAssertThrowsError(try run.buyCell(Cell(0, 0))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertThrowsError(try run.buyCell(Cell(2, 2))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertThrowsError(try run.buyCell(Cell(0, 2))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertThrowsError(try run.buyCell(Cell(1, 0))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertEqual(run.state.spiritStones, 100)
    }

    func testBuyingACellNeedsSpiritStones() {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 3
        var run = Run(content: content, state: state)
        XCTAssertThrowsError(try run.buyCell(Cell(1, 1))) { XCTAssertEqual($0 as? RunError, .notEnoughSpiritStones) }
        XCTAssertFalse(run.state.backpack.isUnlocked(Cell(1, 1)))
    }

    func testBoughtCellsAreSaved() throws {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 100
        var run = Run(content: content, state: state)
        try run.buyCell(Cell(3, 5))
        let loaded = Run(content: content, state: try RunSave.decode(try RunSave.encode(run.state)))
        XCTAssertTrue(loaded.state.backpack.isUnlocked(Cell(3, 5)))
        XCTAssertEqual(loaded.cellPrice, 6)
    }
}
