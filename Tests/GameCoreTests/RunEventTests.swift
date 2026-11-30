import XCTest
@testable import GameCore

/// Run actions report what counts beyond the Run, and MetaProgress applies it, so Insight and
/// discovery rules are tested without the app (GDD 14x).
final class RunEventTests: XCTestCase {
    let content = TestContent.library

    func testBuyingReportsTheItemThenItsRefinements() throws {
        let r0 = Run.scenario(stones: 100, offers: [offer("rusty_jian")])
        var r = r0
        try r.buy(slot: 0)
        XCTAssertEqual(r.takeEvents(), [.bought(itemID: "rusty_jian")])
        XCTAssertEqual(r.takeEvents(), [], "taken once")
    }

    func testApplyPaysForFirstDiscoveriesAndFirstRecipesOnly() {
        var meta = MetaProgress()
        let event = RefinementEvent(itemID: "x", instanceID: 1, recipeID: content.recipes[0].id)
        let first = meta.apply([.bought(itemID: "rusty_jian"), .refined(event)], content: content)
        XCTAssertEqual(first.itemInsight["rusty_jian"], content.balance.insightPerDiscovery)
        XCTAssertEqual(first.recipeInsight, content.balance.insightPerRecipe)
        XCTAssertEqual(meta.insight, first.insight)
        let again = meta.apply([.found(itemID: "rusty_jian"), .refined(event)], content: content)
        XCTAssertEqual(again.insight, 0)
        XCTAssertEqual(meta.collection["rusty_jian"]?.timesBought, 1, "found is not bought")
    }

    func testARevealedRecipeIsKnownButStillPaysWhenCrafted() {
        var meta = MetaProgress()
        let id = content.recipes[0].id
        meta.apply([.revealed(recipeID: id)], content: content)
        XCTAssertTrue(meta.isDiscovered(recipe: id))
        let crafted = meta.apply([.refined(RefinementEvent(itemID: "x", instanceID: 1, recipeID: id))], content: content)
        XCTAssertEqual(crafted.recipeInsight, content.balance.insightPerRecipe)
    }

    func testAWholeAutoPlayedRunEarnsInsight() {
        var run = AutoPlayer.play(content: content, seed: 3, throughRound: 6)
        var meta = MetaProgress()
        let gains = meta.apply(run.takeEvents(), content: content)
        XCTAssertGreaterThan(gains.itemInsight.count, 3, "several Items bought or found")
        XCTAssertEqual(meta.insight, gains.insight)
    }
}
