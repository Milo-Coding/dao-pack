import XCTest
@testable import GameCore

/// M26 (GDD 14r): Play Styles, test battles when buying and the AutoPlayer's weights.
final class PlayStyleTests: XCTestCase {
    static var big: ItemDefinition {
        var big = item("test_big", effects: [.init(kind: .damage, amount: 6)])
        big.paths = ["sword"]
        return big
    }
    static var small: ItemDefinition { item("test_small", effects: [.init(kind: .damage, amount: 0.2)]) }
    let library: ContentLibrary = {
        let real = TestContent.library
        return TestContent.custom(items: real.items + [big, small], enemies: real.enemies, recipes: real.recipes)
    }()

    /// A Sword Run in the Round 2 shop with an empty Backpack, the given offers and plenty of Spirit Stones.
    func shop(_ offers: [String], round: Int = 2, backpack: [PlacedItem] = []) throws -> Run {
        var state = Run(content: library, seed: 3).state
        for placed in state.backpack.items { _ = try state.backpack.remove(placed.id) }
        for placed in backpack { try state.backpack.place(placed) }
        state.round = round
        state.encounterPlans = []
        state.upcomingEnemies = ["wild_boar"]
        state.spiritStones = 30
        state.shop = offers.map { ShopOffer(itemID: $0, price: 3) }
        return Run(content: library, state: state)
    }

    func held(_ run: Run) -> [String] { run.state.backpack.items.map(\.itemID) + run.storage.map(\.itemID) }

    func testExpertBuysTheBetterOfferAndFavoritesBuysItsFavorite() throws {
        var expert = try shop(["test_big", "test_small"])
        XCTAssertTrue(AutoPlayer.buyBest(&expert, style: .expert))
        XCTAssertEqual(held(expert), ["test_big"])

        var fan = try shop(["test_big", "test_small"])
        XCTAssertTrue(AutoPlayer.buyBest(&fan, style: .favorites(["test_small"])))
        XCTAssertEqual(held(fan), ["test_small"], "a favorite beats any other offer")
    }

    func testCommittedBuysOnlyItsPathsItemsAndRecipePartners() throws {
        let run = try shop([])
        XCTAssertTrue(AutoPlayer.allowed("test_big", run: run, style: .committed), "a Sword Item")
        XCTAssertFalse(AutoPlayer.allowed("test_small", run: run, style: .committed), "a neutral Item with no partner held")
        XCTAssertTrue(AutoPlayer.allowed("test_small", run: run, style: .expert))
        let recipe = try XCTUnwrap(library.recipes.first { recipe in
            recipe.ingredients.contains { library.item($0)?.paths == nil }
                && recipe.ingredients.contains { library.item($0)?.paths?.contains("sword") ?? false }
        }, "a Recipe with a neutral and a Sword ingredient")
        let neutral = recipe.ingredients.first { library.item($0)?.paths == nil }!
        let partner = recipe.ingredients.first { $0 != neutral }!
        let partnerItem = try XCTUnwrap(library.item(partner))
        let holding = try shop([], backpack: [PlacedItem(id: 50, itemID: partner, footprint: partnerItem.footprint, origin: Cell(1, 2))])
        XCTAssertTrue(AutoPlayer.allowed(neutral, run: holding, style: .committed), "the partner of a held Item")
    }

    // MARK: Seals (GDD 14z, M41)

    /// A Sword Run holding one ingredient of a two-Base-Item Recipe, offering the other with no
    /// Spirit Stones left, plus `extra` offers.
    func recipeShop(extra: [String] = []) throws -> (run: Run, partner: String) {
        let recipe = try XCTUnwrap(library.recipes.first { r in
            r.ingredients.count == 2 && r.ingredients.allSatisfy { id in
                let item = library.item(id)
                return !(item?.isEvolved ?? true) && (item?.paths == nil || item!.paths!.contains("sword")) && item!.footprint.count <= 2
            }
        })
        let held = try XCTUnwrap(library.item(recipe.ingredients[0]))
        let partner = recipe.ingredients[1]
        var run = try shop([partner] + extra, backpack: [PlacedItem(id: 50, itemID: held.id, footprint: held.footprint, origin: Cell(1, 2))])
        run.state.spiritStones = 0
        return (run, partner)
    }

    func sealed(_ run: Run) -> [String] { run.offers.compactMap { $0 }.filter(\.isSealed).map(\.itemID) }

    func testExpertSealsAnOfferThatCompletesARecipe() throws {
        var (run, partner) = try recipeShop(extra: ["test_big"])
        AutoPlayer.seal(&run, style: .expert)
        XCTAssertEqual(sealed(run), [partner], "the Recipe partner, not the merely good offer")
        XCTAssertEqual(held(run).count, 1, "Sealing buys nothing")
    }

    func testNoviceNeverSeals() throws {
        var (run, _) = try recipeShop()
        AutoPlayer.seal(&run, style: .novice)
        XCTAssertEqual(sealed(run), [])
    }

    func testASealedOfferOutOfReachIsUnsealed() throws {
        var (run, partner) = try recipeShop()
        AutoPlayer.seal(&run, style: .expert)
        XCTAssertEqual(sealed(run), [partner])
        run.state.shop = run.state.shop.map { $0.map { ShopOffer(itemID: $0.itemID, price: 99, sealed: $0.isSealed) } }
        AutoPlayer.seal(&run, style: .expert)
        XCTAssertEqual(sealed(run), [], "priced beyond next Round's Spirit Stones")
    }

    func testGreedySkipsTierOneItemsLater() throws {
        XCTAssertTrue(AutoPlayer.allowed("test_small", run: try shop([], round: 3), style: .greedy))
        XCTAssertFalse(AutoPlayer.allowed("test_small", run: try shop([], round: 4), style: .greedy))
    }

    func testArrangingLeavesFixedItemsWhereTheyAre() throws {
        var run = try shop([], backpack: [
            PlacedItem(id: 1, itemID: "test_small", footprint: [Cell(0, 0)], origin: Cell(2, 2)),
            PlacedItem(id: 2, itemID: "test_big", footprint: [Cell(0, 0)], origin: Cell(1, 2)),
        ])
        AutoPlayer.arrange(&run, fixed: ["test_small"])
        XCTAssertEqual(run.state.backpack.item(1)?.origin, Cell(2, 2))
    }

    func testFavoritesSwapsAWeakFavoriteAfterABoss() throws {
        let run = try shop([], round: 7, backpack: [
            PlacedItem(id: 1, itemID: "test_small", footprint: [Cell(0, 0)], origin: Cell(2, 2)),
            PlacedItem(id: 2, itemID: "test_big", footprint: [Cell(0, 0)], origin: Cell(1, 2)),
        ])
        var style = PlayStyle.favorites(["test_small"])
        AutoPlayer.updateFavorites(run, &style)
        XCTAssertEqual(style.favorites, ["test_big"], "the first shop of a Region")
        var early = PlayStyle.favorites(["test_small"])
        AutoPlayer.updateFavorites(try shop([], round: 8, backpack: run.state.backpack.items), &early)
        XCTAssertEqual(early.favorites, ["test_small"], "only right after a Boss")
    }

    func testScorePartsAddUpToTheScore() {
        for pathID in ["sword", "alchemy", "mage", "formation"] {
            let run = AutoPlayer.play(content: TestContent.library, seed: 5, pathID: pathID, throughRound: 5)
            let parts = AutoPlayer.scoreParts(run)
            let weights = AutoPlayer.Weights(TestContent.library).byKind
            let weighted = zip(AutoPlayer.weightedKinds, parts).reduce(0) { $0 + (weights[$1.0] ?? 0) * $1.1 }
            XCTAssertEqual(weighted + AutoPlayer.scoreRest(run), AutoPlayer.score(run), accuracy: 1e-6 * max(1, AutoPlayer.score(run)), pathID)
        }
    }

    func testBalanceWeightsChangeTheScore() throws {
        let real = TestContent.library
        let heavy = TestContent.custom(items: real.items + [Self.big], enemies: real.enemies, recipes: real.recipes) {
            $0.autoPlayerWeights = ["damage": 2]
        }
        var state = try shop([], backpack: [PlacedItem(id: 2, itemID: "test_big", footprint: [Cell(0, 0)], origin: Cell(1, 2))]).state
        state.encounterPlans = []
        let normal = Run(content: library, state: state)
        let doubled = Run(content: heavy, state: state)
        let effect = AutoPlayer.score(normal) - AutoPlayer.scoreRest(normal)
        XCTAssertGreaterThan(effect, 0)
        XCTAssertEqual(AutoPlayer.score(doubled) - AutoPlayer.scoreRest(doubled), 2 * effect, accuracy: 1e-9)
    }

    func testTheFittedWeightsNameRealEffectKindsAndAreNotNegative() {
        for (name, weight) in TestContent.library.balance.autoPlayerWeights ?? [:] {
            XCTAssertTrue(AutoPlayer.weightedKinds.map(\.rawValue).contains(name), name)
            XCTAssertGreaterThanOrEqual(weight, 0, name)
        }
    }

    func testEveryPlayStyleIsDeterministicAndNoviceBuysNoCells() {
        for style in PlayStyle.all(favorites: ["flying_dagger"]) {
            let a = AutoPlayer.play(content: TestContent.library, seed: 21, throughRound: 6, style: style)
            let b = AutoPlayer.play(content: TestContent.library, seed: 21, throughRound: 6, style: style)
            XCTAssertEqual(a.state, b.state, style.id)
        }
        let novice = AutoPlayer.play(content: TestContent.library, seed: 21, throughRound: 6, style: .novice)
        XCTAssertEqual(novice.state.cellsBought, 0)
    }

    func testPlayStylesPlayDifferently() {
        let backpacks = PlayStyle.all(favorites: ["flying_dagger"]).map {
            AutoPlayer.play(content: TestContent.library, seed: 21, throughRound: 6, style: $0).state.backpack
        }
        XCTAssertGreaterThan(Set(backpacks).count, 3, "most Play Styles end the first Region with their own Backpack")
    }

    /// `score()` keeps its own arithmetic for speed and so play stays the same, but it must be
    /// the weighted sum of `scoreParts` plus `scoreRest`, or the weights the Simulator fits
    /// would not be the weights that play (GDD 14x).
    func testScoreIsTheWeightedSumOfItsParts() {
        let content = TestContent.library
        let weights = AutoPlayer.Weights(content)
        for path in ["sword", "alchemy", "mage", "formation"] {
            for round in [3, 9] {
                let run = AutoPlayer.play(content: content, seed: 2, pathID: path, throughRound: round)
                let parts = AutoPlayer.scoreParts(run)
                let weighted = zip(AutoPlayer.weightedKinds, parts).reduce(0.0) { $0 + $1.1 * (weights.byKind[$1.0] ?? 0) }
                let expected = weighted + AutoPlayer.scoreRest(run)
                XCTAssertEqual(AutoPlayer.score(run), expected, accuracy: 1e-9 * max(1, abs(expected)), "\(path) Round \(round)")
            }
        }
    }
}
