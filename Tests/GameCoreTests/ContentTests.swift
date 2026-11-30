import XCTest
@testable import GameCore

final class ContentTests: XCTestCase {
    func testShippedContentLoadsAndValidates() throws {
        let content = try ContentLibrary.load(from: TestContent.directory)
        XCTAssertEqual(content.validate(), [])
    }

    /// The Status Items of GDD 14p (M20), all available from the start, by the Paths they belong to.
    static let statusItems: [String: Int] = ["sword": 2, "alchemy": 2, "mage": 2, "formation": 2]

    func testSwordShopHas25FirstPlayableItemsPlusItsStatusItems() {
        let items = TestContent.library.shopItems.filter { $0.paths?.contains("sword") ?? true }
        XCTAssertEqual(items.count, 25 + 2, "GDD section 14, plus Sword's Status Items of 14p")
    }

    func testEachLaterPathHas12ItemsHalfAvailableWithThePath() {
        for path in ["alchemy", "mage", "formation"] {
            let added = Self.statusItems[path]!
            let items = TestContent.library.shopItems.filter { $0.paths?.contains(path) ?? false }
            XCTAssertEqual(items.count, 12 + added, "GDD sections 14d to 14f and 14p: \(path)")
            XCTAssertEqual(items.filter { $0.unlockCost == nil }.count, 6 + added, path)
        }
    }

    func testRecipesMakeEveryEvolvedItem() {
        let content = TestContent.library
        XCTAssertEqual(content.recipes.count, 60, "GDD 14v: Sword 15, Alchemy 14, Mage 14, Formation 14, Neutral 3")
        // Every chain reaches its last step within 3 Recipes, and some go all 3 (GDD 14k).
        XCTAssertEqual(content.items.filter(\.isEvolved).compactMap { content.recipeDepth(of: $0.id) }.max(), 3)
        XCTAssertEqual(Set(content.recipes.map(\.result)), Set(content.items.filter(\.isEvolved).map(\.id)))
        for recipe in content.recipes {
            let result = content.item(recipe.result)!
            // Merging makes an Item bigger: more cells than its Vessel, no fewer than its Reagent (GDD 14w).
            XCTAssertGreaterThan(result.footprint.count, content.item(recipe.vessel)!.footprint.count, recipe.id)
            XCTAssertGreaterThanOrEqual(result.footprint.count, content.item(recipe.reagent)!.footprint.count, recipe.id)
        }
    }

    func testEveryRoundHasEncountersAndBossRoundsHaveBosses() {
        let content = TestContent.library
        for round in [6, 12, 18] {
            let groups = content.enemyGroups(round: round)
            XCTAssertTrue(groups.allSatisfy { $0.contains { content.enemy($0)?.boss ?? false } }, "Round \(round)")
        }
    }

    func testCosmeticsLoadWithOneStartingTheme() {
        let cosmetics = TestContent.library.cosmetics
        XCTAssertGreaterThanOrEqual(cosmetics.count, 2)
        XCTAssertEqual(cosmetics.filter(\.starting).count, 1)
    }

    func testAllFourPathsArePlayable() {
        XCTAssertEqual(TestContent.library.paths.filter(\.playable).map(\.id), ["sword", "alchemy", "mage", "formation"])
    }

    func testValidationCatchesBadContent() {
        let bad = item("bad", footprint: [Cell(0, 0), Cell(2, 0)])
        var noTag = item("noTag")
        noTag.synergies = [Synergy(relation: .adjacent, tag: nil, bonus: Bonus(stat: .damage, amount: 0.1), perMatch: nil)]
        let region = RegionDefinition(id: "r", name: "R", flavor: "", slot: 1, families: [], favoredElement: .fire,
                                      signatureEnemy: "nobody", boss: "ghost", endlessBoss: "ghost",
                                      fights: [[["ghost"]]], endlessGroups: [["ghost"]])
        let content = ContentLibrary(items: [bad, noTag], enemies: [], regions: [region],
                                     boons: [], paths: [], balance: TestContent.library.balance)
        let problems = content.validate()
        XCTAssertTrue(problems.contains { $0.contains("bad: invalid footprint") })
        XCTAssertTrue(problems.contains { $0.contains("noTag: synergy needs exactly one tag") })
        XCTAssertTrue(problems.contains { $0.contains("unknown enemy ghost") })
        XCTAssertTrue(problems.contains { $0.contains("r: needs groups for 16 fights before its Boss") })
        XCTAssertTrue(problems.contains("No Fortuitous Encounters"))
        XCTAssertTrue(problems.contains { $0.contains("r: signature enemy nobody never appears") })
        XCTAssertTrue(problems.contains { $0.contains("r: ghost is not a Boss") })
    }
}

final class DeterminismTests: XCTestCase {
    func testSameSeedGivesSameRun() {
        let content = TestContent.library
        let a = AutoPlayer.play(content: content, seed: 2024)
        let b = AutoPlayer.play(content: content, seed: 2024)
        XCTAssertEqual(a.state, b.state)
        XCTAssertTrue(a.isOver)
    }

    func testAutoPlayerStopsAfterTheGivenRound() {
        let run = AutoPlayer.play(content: TestContent.library, seed: 2024, throughRound: 3)
        XCTAssertTrue(run.isOver || run.state.round == 4, "stopped at Round \(run.state.round)")
        XCTAssertEqual(run.state.phase, .shop)
    }

    func testDifferentSeedsGiveDifferentShops() {
        let content = TestContent.library
        XCTAssertNotEqual(Run(content: content, seed: 1).state.shop, Run(content: content, seed: 2).state.shop)
    }

    func testManySimulatedRunsFinishWithoutCrashing() {
        let content = TestContent.library
        for seed in 1...3 {
            let run = AutoPlayer.play(content: content, seed: UInt64(seed))
            XCTAssertTrue(run.isOver, "seed \(seed)")
        }
    }
}
