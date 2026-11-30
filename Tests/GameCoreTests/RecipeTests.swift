import XCTest
@testable import GameCore

/// Recipes (GDD section 5 and 14k, ADR 0006): Refinement by Recipe only, copy Recipes,
/// chains, the result-size rule and where the result goes.
final class RecipeTests: XCTestCase {
    let a = item("a", element: .fire)
    let b = item("b", element: .water, type: .charm)
    let other = item("other", element: .earth)
    var evo: ItemDefinition { evolved("evo", tier: 2) }
    let recipe = RecipeDefinition(id: "r", vessel: "a", reagent: "b", result: "evo")

    /// An Evolved Item, 1 by 2 unless told otherwise: bigger than the 1-cell test Vessels (GDD 14w).
    func evolved(_ id: String, tier: Int, footprint: [Cell] = [Cell(0, 0), Cell(1, 0)]) -> ItemDefinition {
        var d = item(id, footprint: footprint)
        d.evolved = true
        d.tier = tier
        return d
    }

    /// Validation problems about the custom content's own Items and Recipes (the rest of the
    /// real content, such as Regions, does not fit a custom Item list).
    func recipeProblems(_ c: ContentLibrary) -> [String] {
        let ids = Set(c.items.map(\.id) + c.recipes.map(\.id))
        return c.validate().filter { ids.contains(String($0.prefix { $0 != ":" })) }
    }

    func content(result: ItemDefinition? = nil) -> ContentLibrary {
        TestContent.custom(items: [a, b, other, result ?? evo], recipes: [RecipeDefinition(id: "r", vessel: "a", reagent: "b", result: (result ?? evo).id)])
    }

    /// A Run in the shop phase with the given Items placed in an open 5 by 6 Backpack.
    func run(_ content: ContentLibrary, _ items: [PlacedItem], backpack: Backpack = open(), storage: [PlacedItem] = []) -> Run {
        var state = Run(content: content, seed: 1).state
        var pack = backpack
        for i in items { try! pack.place(i) }
        state.backpack = pack
        state.storage = storage
        state.nextInstanceID = 100
        state.shop = []
        return Run(content: content, state: state)
    }

    func testAdjacentIngredientsRefineIntoEvolvedItemAtOlderSpot() throws {
        let c = content()
        XCTAssertEqual(recipeProblems(c), [])
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(2, 0))])
        XCTAssertEqual(r.recipeHints, [RecipeHint(recipeID: "r", instanceIDs: [1, 2])])
        let events = try r.move(2, to: Cell(1, 0))
        XCTAssertEqual(events, [RefinementEvent(itemID: "evo", instanceID: 1, recipeID: "r")])
        XCTAssertEqual(r.state.backpack.items.count, 1)
        let made = r.state.backpack.items[0]
        XCTAssertEqual(made.itemID, "evo")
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

    func testTwoCopiesOfOneItemRefine() throws {
        let twin = evolved("twin", tier: 2)
        let c = TestContent.custom(items: [a, b, twin], recipes: [RecipeDefinition(id: "twins", vessel: "a", reagent: "a", result: "twin")])
        XCTAssertEqual(recipeProblems(c), [])
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, a, at: Cell(3, 0)), placed(3, a, at: Cell(4, 4))])
        XCTAssertEqual(r.recipeHints, [RecipeHint(recipeID: "twins", instanceIDs: [1, 2])])
        XCTAssertEqual(try r.move(2, to: Cell(1, 0)).map(\.recipeID), ["twins"])
        XCTAssertEqual(r.state.backpack.items.map(\.itemID).sorted(), ["a", "twin"], "the third copy is left alone")
        XCTAssertEqual(r.recipeHints, [], "one copy alone is no hint")
    }

    func testChainsCraftInOneGo() throws {
        // a + b make evo (Tier 2); evo + other make top (Tier 3).
        let top = evolved("top", tier: 3, footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1)])
        let c = TestContent.custom(items: [a, b, other, evo, top], recipes: [
            recipe, RecipeDefinition(id: "r2", vessel: "evo", reagent: "other", result: "top")])
        XCTAssertEqual(recipeProblems(c), [])
        XCTAssertEqual(c.recipeDepth(of: "top"), 2)
        XCTAssertTrue(c.isLastStep("top"))
        XCTAssertFalse(c.isLastStep("evo"))
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, other, at: Cell(0, 1)), placed(3, b, at: Cell(3, 3))])
        let events = try r.move(3, to: Cell(1, 0))
        XCTAssertEqual(events.map(\.recipeID), ["r", "r2"])
        XCTAssertEqual(r.state.backpack.items.map(\.itemID), ["top"])
    }

    func testResultGoesOnTheVesselAndFreesTheReagent() throws {
        let long = item("long", footprint: [Cell(0, 0), Cell(0, 1)])
        let made = evolved("made", tier: 2, footprint: [Cell(0, 0), Cell(0, 1)])
        let c = TestContent.custom(items: [a, long, made], recipes: [RecipeDefinition(id: "r", vessel: "a", reagent: "long", result: "made")])
        // The 1x1 Vessel sits at (0,0); the bigger 1x2 Reagent moves to (1,0)-(1,1).
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, long, at: Cell(3, 0))])
        let events = try r.move(2, to: Cell(1, 0))
        XCTAssertEqual(events.first?.instanceID, 1, "the result keeps the Vessel's instance")
        XCTAssertEqual(r.state.backpack.items.first?.cells, [Cell(0, 0), Cell(0, 1)], "on the Vessel's cell, not the larger Reagent's")
        XCTAssertTrue(r.state.backpack.canOccupy([Cell(1, 0), Cell(1, 1)]), "the Reagent's cells are freed")
    }

    func testTheFirstPlacedCopyIsTheVessel() throws {
        let twin = evolved("twin", tier: 2)
        let c = TestContent.custom(items: [a, twin], recipes: [RecipeDefinition(id: "twins", vessel: "a", reagent: "a", result: "twin")])
        var r = run(c, [placed(5, a, at: Cell(3, 3)), placed(9, a, at: Cell(0, 0))])
        let events = try r.move(9, to: Cell(3, 2))
        XCTAssertEqual(events.first?.instanceID, 5)
        XCTAssertTrue(r.state.backpack.items.first?.cells.contains(Cell(3, 3)) ?? false, "covers the first copy's cell")
    }

    func testABiggerResultCoversTheVesselAndGrowsIntoFreeCells() throws {
        let big = evolved("big", tier: 2, footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1), Cell(1, 1)])
        let c = TestContent.custom(items: [a, b, big], recipes: [RecipeDefinition(id: "r", vessel: "a", reagent: "b", result: "big")])
        var r = run(c, [placed(1, a, at: Cell(2, 2)), placed(2, b, at: Cell(0, 0))])
        _ = try r.move(2, to: Cell(3, 2))
        XCTAssertTrue(r.state.backpack.items.first!.cells.contains(Cell(2, 2)), "it still covers the Vessel's cell")
    }

    func testEvolvedItemGoesAnywhereItFitsThenTheStorageRing() throws {
        let big = evolved("big", tier: 2, footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1), Cell(1, 1)])
        let c = content(result: big)
        // The ingredients sit in the bottom-right corner, where a 2 by 2 cannot cover them.
        var r = run(c, [placed(1, a, at: Cell(4, 5)), placed(2, b, at: Cell(0, 0))])
        try r.move(2, to: Cell(3, 5))
        XCTAssertEqual(r.state.backpack.items.map(\.itemID), ["big"])

        let strip = Backpack(columns: 5, rows: 6, unlocked: [Cell(0, 0), Cell(1, 0), Cell(2, 0)])
        var s = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(2, 0))], backpack: strip)
        let events = try s.move(2, to: Cell(1, 0))
        XCTAssertEqual(events, [RefinementEvent(itemID: "big", instanceID: 1, recipeID: "r", stored: true)])
        XCTAssertTrue(s.state.backpack.items.isEmpty)
        XCTAssertEqual(s.storage.map(\.itemID), ["big"])
    }

    func testNoRoomAnywhereWaitsWithAHint() throws {
        let big = evolved("big", tier: 2, footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1), Cell(1, 1)])
        let c = content(result: big)
        let strip = Backpack(columns: 5, rows: 6, unlocked: [Cell(0, 0), Cell(1, 0), Cell(2, 0)])
        let full = (0..<3).map { placed(50 + $0, other, at: Cell(0, 0)) }
        var r = run(c, [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(2, 0))], backpack: strip, storage: full)
        XCTAssertEqual(try r.move(2, to: Cell(1, 0)), [])
        XCTAssertEqual(Set(r.state.backpack.items.map(\.itemID)), ["a", "b"])
        XCTAssertEqual(r.recipeHints, [RecipeHint(recipeID: "r", instanceIDs: [1, 2], noRoom: true)])
        // Selling from the ring makes room, and the Recipe goes ahead.
        try r.sell(50)
        XCTAssertEqual(r.storage.map(\.itemID), ["other", "other", "big"])
    }

    func testBuyingTheSecondIngredientNextToTheFirstRefines() throws {
        let c = content()
        var r = run(c, [placed(1, a, at: Cell(0, 0))])
        r = { var s = r.state; s.shop = [ShopOffer(itemID: "b", price: 3)]; s.spiritStones = 10; return Run(content: c, state: s) }()
        let events = try r.buy(slot: 0)
        XCTAssertEqual(events.map(\.recipeID), ["r"], "first fit is next to the Item at the top-left")
        XCTAssertEqual(r.state.backpack.items.map(\.itemID), ["evo"])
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

    func testShopOffersOnlyTiersWithOdds() throws {
        // Round 1 weighs only Tier 1, so a Tier 2 Base Item never shows.
        var t2 = item("t2", element: .wood)
        t2.tier = 2
        let c = TestContent.custom(items: [a, b, other, t2, item("d"), item("e"), item("f")]) {
            $0.tierOdds = [TierOdds(fromRound: 1, weights: [100, 0])]
        }
        var r = Run(content: c, seed: 3)
        var s = r.state
        s.spiritStones = 10_000
        r = Run(content: c, state: s)
        for _ in 0..<40 {
            XCTAssertFalse(r.state.shop.contains { $0!.itemID == "t2" })
            try r.reroll()
        }
    }

    func testRecipeDiscoveryPaysInsightOnceAndCountsCrafts() {
        let content = TestContent.library
        var meta = MetaProgress()
        let event = RefinementEvent(itemID: "honed_jian", instanceID: 1, recipeID: "honed_jian")
        XCTAssertEqual(meta.record([event], content: content), content.balance.insightPerRecipe)
        XCTAssertTrue(meta.isDiscovered(recipe: "honed_jian"))
        XCTAssertEqual(meta.record([event], content: content), 0)
        XCTAssertEqual(meta.collection["honed_jian"]?.timesCrafted, 2)
        XCTAssertEqual(meta.insight, content.balance.insightPerRecipe)
    }

    func testValidationCatchesBadRecipes() {
        var notEvolved = item("plain")
        notEvolved.evolved = nil
        let wrongTier = evolved("wrongTier", tier: 4)
        let small = evolved("small", tier: 2)
        let wide = item("wide", footprint: [Cell(0, 0), Cell(1, 0)])
        var loopA = evolved("loopA", tier: 2); loopA.tier = 2
        var strong = item("strong"); strong.tier = 3
        let weak = evolved("weak", tier: 2)
        let tiny = evolved("tiny", tier: 2, footprint: [Cell(0, 0)])
        let recipes = [
            RecipeDefinition(id: "ghost", vessel: "a", reagent: "nope", result: "evo"),
            RecipeDefinition(id: "notEvolved", vessel: "b", reagent: "b", result: "plain"),
            RecipeDefinition(id: "dupe", vessel: "b", reagent: "a", result: "evo"),
            RecipeDefinition(id: "dupe2", vessel: "a", reagent: "b", result: "evo"),
            RecipeDefinition(id: "tier", vessel: "a", reagent: "other", result: "wrongTier"),
            RecipeDefinition(id: "size", vessel: "wide", reagent: "a", result: "small"),
            RecipeDefinition(id: "bigReagent", vessel: "b", reagent: "wide", result: "tiny"),
            RecipeDefinition(id: "reagent", vessel: "a", reagent: "strong", result: "weak"),
            RecipeDefinition(id: "loop", vessel: "loopA", reagent: "a", result: "loopA"),
        ]
        let problems = TestContent.custom(items: [a, b, other, evo, notEvolved, wrongTier, small, wide, loopA, strong, weak, tiny], recipes: recipes).validate()
        XCTAssertTrue(problems.contains("ghost: unknown ingredient nope"), "\(problems)")
        XCTAssertTrue(problems.contains("notEvolved: result plain must be evolved"))
        XCTAssertTrue(problems.contains("dupe2: another Recipe uses the same ingredients"))
        XCTAssertTrue(problems.contains("evo: evolved Items need exactly one Recipe"))
        XCTAssertTrue(problems.contains("tier: result Tier must be one or two above its Vessel"))
        XCTAssertTrue(problems.contains("reagent: result Tier must be above both ingredients"))
        XCTAssertTrue(problems.contains("size: result must cover more cells than its Vessel"))
        XCTAssertTrue(problems.contains("bigReagent: result must cover at least as many cells as its Reagent"))
        XCTAssertTrue(problems.contains("loop: an Item cannot make itself"))
        XCTAssertTrue(problems.contains("loopA: its Recipe chain loops back on itself"))
    }

    func testValidationLimitsTiersAndChainDepth() {
        var highBase = item("high")
        highBase.tier = 4
        let e2 = evolved("e2", tier: 2), e3 = evolved("e3", tier: 3), e4 = evolved("e4", tier: 4), e5 = evolved("e5", tier: 5)
        let recipes = [
            RecipeDefinition(id: "s1", vessel: "a", reagent: "b", result: "e2"),
            RecipeDefinition(id: "s2", vessel: "e2", reagent: "b", result: "e3"),
            RecipeDefinition(id: "s3", vessel: "e3", reagent: "b", result: "e4"),
            RecipeDefinition(id: "s4", vessel: "e4", reagent: "b", result: "e5"),
        ]
        let problems = TestContent.custom(items: [a, b, highBase, e2, e3, e4, e5], recipes: recipes).validate()
        XCTAssertTrue(problems.contains("high: Base Items are Tier 1 to 3"))
        XCTAssertTrue(problems.contains("e5: Recipe chain is deeper than 3 steps"))
        XCTAssertFalse(problems.contains { $0.hasPrefix("e4:") }, "3 steps is allowed")
    }

    func testRealContentFollowsTheRecipeRules() {
        let content = TestContent.library
        XCTAssertEqual(content.validate(), [])
        for recipe in content.recipes {
            let result = content.item(recipe.result)!
            XCTAssertGreaterThan(result.tier, recipe.ingredients.map { content.tier(of: $0) }.max()!, recipe.id)
            XCTAssertTrue((1...2).contains(result.tier - content.tier(of: recipe.vessel)), recipe.id)
        }
        XCTAssertTrue(content.items.filter { !$0.isEvolved }.allSatisfy { (1...3).contains($0.tier) })
    }

    func testTheAutoPlayerMovesIngredientsTogether() throws {
        // An expert knows every Recipe (GDD 14k): Rusty Jian and Whetstone apart get crafted.
        let content = TestContent.library
        var state = Run(content: content, seed: 1).state
        state.shop = []
        var r = Run(content: content, state: state)
        r = { var s = r.state; s.shop = [ShopOffer(itemID: "rusty_jian", price: 3), ShopOffer(itemID: "whetstone", price: 3)]; s.spiritStones = 10; return Run(content: content, state: s) }()
        try r.buy(slot: 0, at: Cell(1, 1))
        try r.buy(slot: 1, at: Cell(3, 4))
        XCTAssertEqual(r.recipeHints.map(\.recipeID), ["honed_jian"])
        AutoPlayer.craftRecipes(&r)
        XCTAssertEqual(r.state.backpack.items.map(\.itemID), ["honed_jian"])
    }

    func testAdjacentWeaponsThatFireEachOtherCanBeScored() {
        // Two Storm Sabers fire each other's Weapons; scoring them once looped forever.
        let content = TestContent.library
        let saber = content.item("storm_saber")!
        var state = Run(content: content, seed: 1).state
        var pack = open()
        try! pack.place(placed(1, saber, at: Cell(0, 0)))
        try! pack.place(placed(2, saber, at: Cell(1, 0)))
        state.backpack = pack
        XCTAssertGreaterThan(AutoPlayer.score(Run(content: content, state: state)), 0)
    }
}
