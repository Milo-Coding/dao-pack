import XCTest
@testable import GameCore

/// The Sect details sheet (GDD 14j): its text, worked examples and starting stats.
final class PathDetailsTests: XCTestCase {
    let content = TestContent.library

    func testEveryPlayablePathHasDetails() {
        for path in content.paths where path.playable {
            let details = try! XCTUnwrap(path.details, path.id)
            XCTAssertFalse(details.rule.isEmpty, path.id)
            XCTAssertTrue((2...3).contains(details.tips.count), path.id)
            XCTAssertFalse(details.example.caption.isEmpty, path.id)
        }
    }

    func testEveryExampleShowsItsRuleWithNoProblems() {
        for path in content.paths where path.playable {
            let showcase = try! XCTUnwrap(content.showcase(pathID: path.id), path.id)
            XCTAssertEqual(showcase.problems, [], path.id)
            XCTAssertTrue(showcase.backpack.isLegal, path.id)
            XCTAssertFalse(showcase.highlighted.isEmpty, path.id)
        }
    }

    func testExamplesUseOnlyItemsAvailableFromTheStart() {
        for path in content.paths where path.playable {
            for entry in path.details!.example.items {
                XCTAssertTrue(content.startingItemIDs.contains(entry.itemID), "\(path.id): \(entry.itemID)")
            }
        }
    }

    func testSwordExampleFormsALine() {
        let showcase = content.showcase(pathID: "sword")!
        XCTAssertGreaterThanOrEqual(showcase.analysis.items.filter { $0.lineLength > 0 }.count, 3)
    }

    func testAlchemyExampleFormsAClusterWithAPillEcho() {
        let showcase = content.showcase(pathID: "alchemy")!
        XCTAssertFalse(showcase.analysis.pillChains.isEmpty)
        XCTAssertTrue(showcase.analysis.items.contains { $0.clusterSize > 0 })
    }

    func testMageExampleHasHeadStartAndALongRangeScroll() {
        let showcase = content.showcase(pathID: "mage")!
        XCTAssertFalse(showcase.headStart.isEmpty)
        XCTAssertTrue(showcase.analysis.items.contains { $0.definition.type == .scroll && $0.range > 1 })
        // The top-left Item has the largest Head Start.
        let first = showcase.backpack.readingOrder.first!.id
        XCTAssertEqual(showcase.headStart[first], showcase.headStart.values.max())
    }

    func testFormationExampleFormsAPattern() {
        let showcase = content.showcase(pathID: "formation")!
        XCTAssertFalse(showcase.analysis.patterns.active.isEmpty)
    }

    func testAnExampleThatBreaksItsRuleIsReported() {
        var paths = content.paths
        let index = paths.firstIndex { $0.id == "sword" }!
        // Two Items far apart share no Line.
        paths[index].details!.example.items = [ExampleItem(itemID: "flying_dagger", origin: Cell(1, 2)),
                                               ExampleItem(itemID: "rusty_jian", origin: Cell(3, 3))]
        let broken = ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions,
                                    boons: content.boons, paths: paths, cosmetics: content.cosmetics,
                                    recipes: content.recipes, patterns: content.patterns, balance: content.balance)
        XCTAssertEqual(broken.showcase(pathID: "sword")!.problems, ["sword example: forms no Line"])
        XCTAssertTrue(broken.validate().contains("sword example: forms no Line"))
    }

    func testAnExampleOffTheStartingCellsIsReported() {
        var paths = content.paths
        let index = paths.firstIndex { $0.id == "sword" }!
        paths[index].details!.example.items.append(ExampleItem(itemID: "flying_dagger", origin: Cell(0, 0)))
        let broken = ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions,
                                    boons: content.boons, paths: paths, cosmetics: content.cosmetics,
                                    recipes: content.recipes, patterns: content.patterns, balance: content.balance)
        XCTAssertTrue(broken.validate().contains("sword example: not a Legal Arrangement on the starting cells"))
    }

    func testStartingStatsComeFromBalance() {
        let b = content.balance
        for path in content.paths {
            let stats = content.startingStats(pathID: path.id)
            XCTAssertEqual(stats.maxHealth, b.baseMaxHealth)
            XCTAssertEqual(stats.spiritStones, b.startingSpiritStones)
            XCTAssertEqual(stats.storageRingSlots, b.storageRingSlots)
            XCTAssertEqual(stats.freeRerollsPerRound, b.freeRerollsPerRound)
            XCTAssertEqual(stats.startingCells, Set(b.startingCells))
            XCTAssertEqual(stats.breakthroughCells.count, b.breakthroughRounds.count)
        }
    }

    /// The Stats tab colors every cell once: start, a Breakthrough, or bought in the shop.
    func testStatsCellGroupsCoverTheGridWithoutOverlap() {
        let stats = content.startingStats(pathID: "sword")
        XCTAssertEqual(stats.buyableCells, Set(content.balance.buyableCells ?? []))
        XCTAssertFalse(stats.buyableCells.isEmpty)
        let groups = [stats.startingCells] + stats.breakthroughCells + [stats.buyableCells]
        XCTAssertEqual(groups.map(\.count).reduce(0, +), stats.columns * stats.rows)
        XCTAssertEqual(groups.reduce(Set<Cell>()) { $0.union($1) }.count, stats.columns * stats.rows)
        // Each Breakthrough's corners are among the buyable cells.
        XCTAssertEqual(stats.buyableAfterBreakthrough.count, stats.breakthroughCells.count)
        for gated in stats.buyableAfterBreakthrough { XCTAssertTrue(gated.isSubset(of: stats.buyableCells)) }
    }

    func testStartingStatsMatchANewRun() {
        let stats = content.startingStats(pathID: "sword")
        let run = Run(content: content, seed: 7, pathID: "sword")
        XCTAssertEqual(stats.spiritStones, run.state.spiritStones)
        XCTAssertEqual(stats.startingCells, run.state.backpack.unlocked)
        XCTAssertEqual(stats.maxHealth, run.maxHealth)
    }
}
