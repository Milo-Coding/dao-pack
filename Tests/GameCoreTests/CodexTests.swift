import XCTest
@testable import GameCore

/// The Item info overlay's Recipe strip (GDD 14k, M15).
final class CodexTests: XCTestCase {
    let content = TestContent.library

    func meta(found: [String], crafted: [String] = [], unlocked: [String] = []) -> MetaProgress {
        var m = MetaProgress()
        for id in found { m.collection[id] = CollectionEntry(timesBought: 1) }
        m.discoveredRecipes = Set(crafted)
        m.unlockedItemIDs = Set(unlocked)
        return m
    }

    func testNoStripUntilTheItemIsDiscovered() {
        XCTAssertEqual(ItemCodex(content: content, meta: meta(found: [])).strip(for: "rusty_jian"), [])
    }

    func testPartnersAndResultsAreSilhouettesUntilFoundOrCrafted() throws {
        // Rusty Jian + Whetstone make Honed Jian.
        let codex = ItemCodex(content: content, meta: meta(found: ["rusty_jian"]))
        let entry = try XCTUnwrap(codex.strip(for: "rusty_jian").first { $0.recipeID == "honed_jian" })
        XCTAssertEqual(entry.ingredients.map(\.shown), [true, false], "the Whetstone is not found yet")
        XCTAssertEqual(entry.ingredients[1].tap, .none, "a silhouetted Base Item does nothing")
        XCTAssertFalse(entry.result.shown)
        XCTAssertEqual(entry.result.tap, .recipe, "a silhouetted result opens its own Recipe")
        XCTAssertFalse(entry.known)

        let later = ItemCodex(content: content, meta: meta(found: ["rusty_jian", "whetstone", "honed_jian"], crafted: ["honed_jian"]))
        let known = try XCTUnwrap(later.strip(for: "rusty_jian").first { $0.recipeID == "honed_jian" })
        XCTAssertEqual(known.ingredients.map(\.shown), [true, true])
        XCTAssertTrue(known.result.shown)
        XCTAssertEqual(known.result.tap, .info)
    }

    func testLockedPartnersStaySilhouettes() throws {
        // Flying Dagger + Ghost Needle; Ghost Needle costs Insight to unlock.
        XCTAssertNotNil(content.item("ghost_needle")?.unlockCost)
        let codex = ItemCodex(content: content, meta: meta(found: ["flying_dagger", "ghost_needle"]))
        let entry = try XCTUnwrap(codex.strip(for: "flying_dagger").first)
        XCTAssertEqual(entry.ingredients.map(\.shown), [true, false])
        let unlocked = ItemCodex(content: content, meta: meta(found: ["flying_dagger", "ghost_needle"], unlocked: ["ghost_needle"]))
        XCTAssertEqual(unlocked.strip(for: "flying_dagger").first?.ingredients.map(\.shown), [true, true])
    }

    func testAnEvolvedItemsStripStartsWithItsOwnRecipe() {
        let codex = ItemCodex(content: content, meta: meta(found: ["honed_jian"]))
        let strip = codex.strip(for: "honed_jian")
        XCTAssertEqual(strip.first?.recipeID, "honed_jian")
        XCTAssertTrue(strip.first?.result.shown ?? false, "the Item itself")
    }

    func testATappedSilhouetteShowsItsRecipe() throws {
        let codex = ItemCodex(content: content, meta: meta(found: ["whetstone"]))
        let entry = try XCTUnwrap(codex.recipe(making: "honed_jian"))
        XCTAssertEqual(entry.ingredients.map(\.itemID), ["rusty_jian", "whetstone"])
        XCTAssertEqual(entry.ingredients.map(\.shown), [false, true])
        XCTAssertFalse(entry.result.shown)
        XCTAssertNil(codex.recipe(making: "rusty_jian"), "a Base Item has no Recipe")
    }

    func testALearnedRecipeShowsItsResult() throws {
        var m = meta(found: ["rusty_jian"])
        m.reveal(recipe: "honed_jian")
        let entry = try XCTUnwrap(ItemCodex(content: content, meta: m).strip(for: "rusty_jian").first { $0.recipeID == "honed_jian" })
        XCTAssertTrue(entry.result.shown)
        XCTAssertTrue(entry.known)
    }
}
