import XCTest
@testable import GameCore

final class RecipeTests: XCTestCase {
    let a = item("a", element: .fire)
    let b = item("b", element: .water, type: .charm)
    let other = item("other", element: .earth)
    var evo: ItemDefinition { var d = item("evo"); d.evolved = true; return d }
    let recipe = RecipeDefinition(id: "r", ingredients: ["a", "b"], result: "evo")

    func content(result: ItemDefinition? = nil) -> ContentLibrary {
        TestContent.custom(items: [a, b, other, result ?? evo], recipes: [RecipeDefinition(id: "r", ingredients: ["a", "b"], result: (result ?? evo).id)])
    }

    /// A Run in the shop phase with the given Items placed in an open 5 by 6 Backpack.
    func run(_ content: ContentLibrary, _ items: [PlacedItem], backpack: Backpack = open()) -> Run {
        var state = Run(content: content, seed: 1).state
        var pack = backpack
        for i in items { try! pack.place(i) }
        state.backpack = pack
        state.nextInstanceID = 100
        state.shop = []
        return Run(content: content, state: state)
    }

    func testAdjacentIngredientsRefineIntoEvolvedItemAtOlderSpot() throws {
        let c = content()
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(2, 0))])
        XCTAssertEqual(r.recipeHints, [RecipeHint(recipeID: "r", instanceIDs: [1, 2])])
        let events = try r.move(2, to: Cell(1, 0))
        XCTAssertEqual(events, [RefinementEvent(itemID: "evo", newTier: 2, instanceID: 1, recipeID: "r")])
        XCTAssertEqual(r.state.backpack.items.count, 1)
        let made = r.state.backpack.items[0]
        XCTAssertEqual(made.itemID, "evo")
        XCTAssertEqual(made.tier, 2, "evolved Items start at Tier 2")
        XCTAssertEqual(made.origin, Cell(0, 0))
        XCTAssertEqual(r.recipeHints, [])
    }

    func testDiagonalIngredientsDoNotRefine() throws {
        var r = run(content(), [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(3, 3))])
        try r.move(2, to: Cell(1, 1))
        XCTAssertEqual(Set(r.state.backpack.items.map(\.itemID)), ["a", "b"])
        XCTAssertEqual(r.recipeHints.count, 1)
    }

    func testOtherItemsDoNotRefine() throws {
        var r = run(content(), [placed(1, a, at: Cell(0, 0)), placed(2, other, at: Cell(2, 0))])
        XCTAssertEqual(try r.move(2, to: Cell(1, 0)), [])
        XCTAssertEqual(r.recipeHints, [])
    }

    func testEvolvedTierIsOneAboveTheHigherIngredientCappedAtThree() throws {
        for (tiers, expected) in [((1, 1), 2), ((2, 1), 3), ((1, 2), 3), ((3, 3), 3)] {
            var r = run(content(), [placed(1, a, at: Cell(0, 0), tier: tiers.0), placed(2, b, at: Cell(2, 0), tier: tiers.1)])
            try r.move(2, to: Cell(1, 0))
            XCTAssertEqual(r.state.backpack.items.map(\.tier), [expected], "\(tiers)")
        }
    }

    func testBuyingTheSecondIngredientNextToTheFirstRefines() throws {
        let c = content()
        var r = run(c, [placed(1, a, at: Cell(0, 0))])
        r = { var s = r.state; s.shop = [ShopOffer(itemID: "b", tier: 1, price: 3)]; s.spiritStones = 10; return Run(content: c, state: s) }()
        let events = try r.buy(slot: 0)
        XCTAssertEqual(events.map(\.recipeID), ["r"], "first fit is next to the Item at the top-left")
        XCTAssertEqual(r.state.backpack.items.map(\.itemID), ["evo"])
    }

    func testEvolvedItemGoesToTheOtherSpotOrAnywhereItFits() throws {
        var big = item("big", footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1), Cell(1, 1)])
        big.evolved = true
        let c = content(result: big)
        // The older ingredient sits in the bottom-right corner, where a 2 by 2 cannot go.
        var r = run(c, [placed(1, a, at: Cell(4, 5)), placed(2, b, at: Cell(0, 0))])
        try r.move(2, to: Cell(3, 5))
        let made = try XCTUnwrap(r.state.backpack.items.first)
        XCTAssertEqual(made.itemID, "big")
        XCTAssertTrue(made.cells.contains(Cell(4, 5)), "covers the older ingredient's cell")
    }

    func testNoRoomLeavesTheIngredientsAlone() throws {
        var big = item("big", footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1), Cell(1, 1)])
        big.evolved = true
        let c = content(result: big)
        let strip = Backpack(columns: 5, rows: 6, unlocked: [Cell(0, 0), Cell(1, 0), Cell(2, 0)])
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(2, 0))], backpack: strip)
        XCTAssertEqual(try r.move(2, to: Cell(1, 0)), [])
        XCTAssertEqual(Set(r.state.backpack.items.map(\.itemID)), ["a", "b"])
    }

    func testThreeEvolvedItemsRefineByTier() throws {
        let c = content()
        var r = run(c, [placed(1, evo, at: Cell(0, 0), tier: 2), placed(2, evo, at: Cell(0, 2), tier: 2),
                        placed(3, a, at: Cell(0, 4)), placed(4, b, at: Cell(4, 4))])
        let events = try r.move(4, to: Cell(1, 4))
        XCTAssertEqual(events.map(\.recipeID), ["r", nil])
        XCTAssertEqual(r.state.backpack.items.map(\.tier), [3])
    }

    func testShopNeverOffersEvolvedItems() throws {
        let content = TestContent.library
        XCTAssertFalse(content.startingItemIDs.contains { content.item($0)!.isEvolved })
        var r = Run(content: content, seed: 7)
        var s = r.state
        s.spiritStones = 10_000
        r = Run(content: content, state: s)
        for _ in 0..<60 {
            XCTAssertFalse(r.state.shop.contains { content.item($0!.itemID)!.isEvolved })
            try r.reroll()
        }
    }

    func testRecipeDiscoveryPaysInsightOnce() {
        let content = TestContent.library
        var meta = MetaProgress()
        let event = RefinementEvent(itemID: "honed_jian", newTier: 2, instanceID: 1, recipeID: "honed_jian")
        XCTAssertEqual(meta.record([event], content: content), content.balance.insightPerRecipe)
        XCTAssertTrue(meta.isDiscovered(recipe: "honed_jian"))
        XCTAssertEqual(meta.collection["honed_jian"]?.bestTier, 2)
        XCTAssertEqual(meta.record([event], content: content), 0)
        XCTAssertEqual(meta.insight, content.balance.insightPerRecipe)
    }

    func testValidationCatchesBadRecipes() {
        var notEvolved = item("plain")
        notEvolved.evolved = nil
        let recipes = [
            RecipeDefinition(id: "same", ingredients: ["a", "a"], result: "evo"),
            RecipeDefinition(id: "ghost", ingredients: ["a", "nope"], result: "evo"),
            RecipeDefinition(id: "chain", ingredients: ["evo", "b"], result: "plain"),
            RecipeDefinition(id: "dupe", ingredients: ["b", "a"], result: "evo"),
            RecipeDefinition(id: "dupe2", ingredients: ["a", "b"], result: "evo"),
        ]
        let problems = TestContent.custom(items: [a, b, evo, notEvolved], recipes: recipes).validate()
        XCTAssertTrue(problems.contains("same: needs two different ingredients"))
        XCTAssertTrue(problems.contains("ghost: unknown ingredient nope"))
        XCTAssertTrue(problems.contains("chain: evolved Item evo cannot be an ingredient"))
        XCTAssertTrue(problems.contains("chain: result plain must be evolved"))
        XCTAssertTrue(problems.contains("dupe2: another Recipe uses the same ingredients"))
        XCTAssertTrue(problems.contains("evo: evolved Items need exactly one Recipe"))
    }

    func testAdjacentWeaponsThatFireEachOtherCanBeScored() {
        // Two Storm Sabers fire each other's Weapons; scoring them once looped forever.
        let content = TestContent.library
        let saber = content.item("storm_saber")!
        var state = Run(content: content, seed: 1).state
        var pack = open()
        try! pack.place(placed(1, saber, at: Cell(0, 0), tier: 2))
        try! pack.place(placed(2, saber, at: Cell(1, 0), tier: 2))
        state.backpack = pack
        XCTAssertGreaterThan(AutoPlayer.score(Run(content: content, state: state)), 0)
    }
}
