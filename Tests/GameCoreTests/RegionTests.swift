import XCTest
@testable import GameCore

final class RegionTests: XCTestCase {
    let content = TestContent.library

    // MARK: Content

    func testThreeRegionsOfSixRoundsEachEndingWithTheirBoss() {
        XCTAssertEqual(content.regions.map(\.id), ["thunder_peak_foothills", "jade_serpent_marsh", "mirror_palace"])
        XCTAssertEqual(content.balance.rounds, 18)
        XCTAssertEqual(content.roundsPerRegion, 6)
        XCTAssertEqual(content.balance.breakthroughRounds, [6, 12])
        XCTAssertTrue(content.regions.allSatisfy { $0.fights.count == 4 }, "4 fights, 1 Fortuitous Encounter and the Boss")
        for round in 1...18 {
            let region = content.region(round: round)!
            XCTAssertEqual(region.id, content.regions[(round - 1) / 6].id, "Round \(round)")
            if round % 6 == 0 {
                XCTAssertEqual(content.enemyGroups(round: round), [[region.boss]])
            } else {
                XCTAssertFalse(content.enemyGroups(round: round).flatMap { $0 }.contains { content.enemy($0)!.boss ?? false })
            }
        }
        XCTAssertEqual(content.regions.map(\.boss), ["boss_tribulation", "boss_jade_serpent", "boss_mirror_sovereign"])
        XCTAssertEqual(content.regions.map(\.favoredElement), [.lightning, .water, .metal])
    }

    func testFourEnemiesPerFamilyPlusThreeSignatureEnemies() {
        let ordinary = content.enemies.filter { $0.boss != true }
        let signatures = Set(content.regions.map(\.signatureEnemy))
        XCTAssertEqual(signatures.count, 3)
        let byFamily = Dictionary(grouping: ordinary.filter { !signatures.contains($0.id) }, by: \.family).mapValues(\.count)
        XCTAssertEqual(byFamily, ["Beasts": 4, "Spirits": 4, "Demons": 4, "Constructs": 4, "Rival Disciples": 4])
        XCTAssertEqual(ordinary.count, 23)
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
        XCTAssertEqual(run.regionIDs, content.defaultRegionIDs)
        XCTAssertEqual(run.region?.id, "thunder_peak_foothills")
        XCTAssertTrue(content.regions[0].fights[0].contains(run.state.upcomingEnemies))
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
        XCTAssertEqual(run.buyableCells, [Cell(1, 0), Cell(2, 0), Cell(3, 0), Cell(1, 5), Cell(2, 5), Cell(3, 5)])
    }

    func testBuyingCellsUnlocksThemAtRisingPrices() throws {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 100
        var run = Run(content: content, state: state)
        XCTAssertEqual(run.cellPrice, 4)
        try run.buyCell(Cell(1, 0))
        XCTAssertTrue(run.state.backpack.isUnlocked(Cell(1, 0)))
        XCTAssertEqual(run.state.spiritStones, 96)
        XCTAssertEqual(run.cellPrice, 6)
        // The corner now touches a bought cell.
        XCTAssertTrue(run.buyableCells.contains(Cell(0, 0)))
        try run.buyCell(Cell(0, 0))
        XCTAssertEqual(run.state.spiritStones, 90)
        XCTAssertEqual(run.cellPrice, 8)
        XCTAssertEqual(run.state.cellsBought, 2)
    }

    func testCellsNotForSaleAreRefused() {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 100
        var run = Run(content: content, state: state)
        XCTAssertThrowsError(try run.buyCell(Cell(0, 0))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertThrowsError(try run.buyCell(Cell(2, 2))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertThrowsError(try run.buyCell(Cell(0, 2))) { XCTAssertEqual($0 as? RunError, .cellNotForSale) }
        XCTAssertEqual(run.state.spiritStones, 100)
    }

    func testBuyingACellNeedsSpiritStones() {
        var state = Run(content: content, seed: 1).state
        state.spiritStones = 3
        var run = Run(content: content, state: state)
        XCTAssertThrowsError(try run.buyCell(Cell(1, 0))) { XCTAssertEqual($0 as? RunError, .notEnoughSpiritStones) }
        XCTAssertFalse(run.state.backpack.isUnlocked(Cell(1, 0)))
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
