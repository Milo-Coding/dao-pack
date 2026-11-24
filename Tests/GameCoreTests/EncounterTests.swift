import XCTest
@testable import GameCore

/// M14 (GDD 14k): 6-Round Regions with a Fortuitous Encounter each, and the Treasure Pavilion.
final class EncounterTests: XCTestCase {
    /// The real content, with its Recipe chains, plus an overwhelming blade.
    let content: ContentLibrary = {
        let real = TestContent.library
        return TestContent.custom(items: real.items + [blade], enemies: real.enemies, recipes: real.recipes)
    }()

    /// The same with no Recipes, so no Evolved Item can be had.
    let chainless: ContentLibrary = {
        let real = TestContent.library
        return TestContent.custom(items: real.items + [blade], enemies: real.enemies, recipes: [])
    }()

    static var blade: ItemDefinition {
        var blade = item("test_blade", effects: [.init(kind: .damage, amount: 100_000)])
        blade.paths = ["formation"] // never in a Sword shop
        return blade
    }
    var blade: ItemDefinition { Self.blade }

    /// A Sword Run in the shop phase of `round`, facing the given Fortuitous Encounter.
    func run(facing encounterID: String, round: Int = 3, stones: Int = 50, armed: Bool = false) -> Run {
        var state = Run(content: content, seed: 5).state
        state.round = round
        state.encounterPlans = [EncounterPlan(round: round, encounterID: encounterID)]
        state.upcomingEnemies = []
        state.spiritStones = stones
        if armed {
            try! state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)], origin: Cell(1, 1)))
        }
        return Run(content: content, state: state)
    }

    func entered(_ id: String, round: Int = 3, stones: Int = 50, armed: Bool = false) throws -> Run {
        var r = run(facing: id, round: round, stones: stones, armed: armed)
        try r.enterEncounter()
        return r
    }

    // MARK: Planning

    func testEachRegionPassHasOneEncounterInItsRoundsTwoToFive() {
        for seed in UInt64(1)...20 {
            let r = AutoPlayer.play(content: TestContent.library, seed: seed)
            let plans = r.state.encounterPlans ?? []
            XCTAssertFalse(plans.isEmpty)
            for (pass, plan) in plans.enumerated() {
                XCTAssertEqual((plan.round - 1) / 6, pass, "one per Region pass, seed \(seed)")
                XCTAssertTrue((2...5).contains((plan.round - 1) % 6 + 1), "seed \(seed)")
            }
            XCTAssertEqual(Set(plans.map(\.encounterID)).count, plans.count, "no repeats within a Run, seed \(seed)")
        }
    }

    func testTheEncounterRoundHasNoBattleAndFightsShiftAround() {
        let real = TestContent.library
        let region = real.regions[0]
        XCTAssertEqual(real.enemyGroups(round: 3, encounterSpot: 3), [])
        XCTAssertEqual(real.enemyGroups(round: 2, encounterSpot: 3), region.fights[1])
        XCTAssertEqual(real.enemyGroups(round: 4, encounterSpot: 3), region.fights[2], "the fight after it moves up")
        XCTAssertEqual(real.enemyGroups(round: 5, encounterSpot: 3), region.fights[3])
        XCTAssertEqual(real.enemyGroups(round: 6, encounterSpot: 3), [[region.boss]])
    }

    func testAnEncounterReplacesTheBattleButNotTheShop() throws {
        var r = run(facing: "gambling_den")
        XCTAssertTrue(r.isEncounterRound)
        XCTAssertFalse(r.canFight)
        XCTAssertEqual(r.state.shop.count, content.balance.shopSize)
        XCTAssertThrowsError(try r.fight()) { XCTAssertEqual($0 as? RunError, .wrongPhase) }
        try r.enterEncounter()
        XCTAssertEqual(r.state.phase, .encounter)
        XCTAssertEqual(r.encounterOptions().last?.id, "leave", "walking on is always a choice")
        let income = r.income
        try r.chooseEncounterOption("leave")
        XCTAssertEqual(r.state.round, 4)
        XCTAssertEqual(r.state.roundsCleared, 3)
        XCTAssertEqual(r.state.spiritStones, 50 + income)
        XCTAssertEqual(r.state.phase, .shop)
    }

    // MARK: Kinds

    func testHermitsGiftGivesOneOfThreeBaseItems() throws {
        var r = try entered("hermits_gift")
        let items = r.encounterOptions().filter { $0.id.hasPrefix("item:") }
        XCTAssertEqual(items.count, 3)
        let gift = r.state.activeEncounter!.itemIDs[1]
        XCTAssertFalse(content.item(gift)!.isEvolved)
        let outcome = try r.chooseEncounterOption("item:1")
        XCTAssertEqual(outcome.itemID, gift)
        XCTAssertTrue((r.state.backpack.items + r.storage).contains { $0.itemID == gift })
    }

    func testSpiritSpringHealsOrRaisesMaximumHealth() throws {
        var hurt = run(facing: "spirit_spring")
        var state = hurt.state
        state.health = 40
        hurt = Run(content: content, state: state)
        try hurt.enterEncounter()
        var heal = hurt, absorb = hurt
        XCTAssertEqual(try heal.chooseEncounterOption("heal").healed, hurt.maxHealth - 40)
        XCTAssertEqual(heal.state.health, heal.maxHealth)
        let before = absorb.maxHealth
        try absorb.chooseEncounterOption("absorb")
        XCTAssertEqual(absorb.maxHealth, before + 12)
        XCTAssertEqual(absorb.state.health, 52)
    }

    func testGamblingDenShowsItsOddsAndPaysOrTakesTheStake() throws {
        let poor = try entered("gambling_den", stones: 7)
        let options = poor.encounterOptions()
        XCTAssertEqual(options.first { $0.id == "stake:5" }?.unavailable, nil)
        XCTAssertNotNil(options.first { $0.id == "stake:10" }?.unavailable)
        XCTAssertTrue(options[0].detail.contains("50%"))
        var outcomes: Set<Int> = []
        for seed in UInt64(1)...20 {
            var state = poor.state
            state.rng = SeededGenerator(seed: seed)
            var r = Run(content: content, state: state)
            let out = try r.chooseEncounterOption("stake:5")
            outcomes.insert(out.spiritStones)
            XCTAssertEqual(r.state.spiritStones, 7 + out.spiritStones + r.content.balance.incomeBase + r.content.balance.incomePerRound * 3)
        }
        XCTAssertEqual(outcomes, [5, -5])
    }

    func testSectLibraryTeachesAnUndiscoveredRecipeOfThePath() throws {
        var r = try entered("sect_library")
        let known: Set<String> = ["honed_jian", "phoenix_edge"]
        let out = try r.chooseEncounterOption("study", knownRecipes: known)
        let learned = try XCTUnwrap(out.revealedRecipeID)
        XCTAssertFalse(known.contains(learned))
        XCTAssertTrue(r.isReachable(content.recipe(learned)!.result), "a Recipe the Sword Path can craft")

        var all = try entered("sect_library")
        let everything = Set(content.recipes.map(\.id))
        XCTAssertTrue(all.encounterOptions(knownRecipes: everything)[0].detail.contains("Spirit Stones"))
        XCTAssertEqual(try all.chooseEncounterOption("study", knownRecipes: everything).spiritStones, 6)
    }

    func testAncientTombWinsAnEvolvedItemOrFleesAlive() throws {
        var strong = try entered("ancient_tomb", armed: true)
        let reward = try XCTUnwrap(strong.state.activeEncounter?.itemIDs.first)
        XCTAssertTrue(content.item(reward)!.isEvolved)
        XCTAssertFalse(content.isLastStep(reward), "never the last step of a chain")
        XCTAssertTrue(strong.isReachable(reward), "one the Sword Path can craft")
        let win = try strong.chooseEncounterOption("enter")
        XCTAssertEqual(win.won, true)
        XCTAssertEqual(win.battle?.enemies.first?.enemyID, content.regions[0].signatureEnemy)
        XCTAssertTrue((strong.state.backpack.items + strong.storage).contains { $0.itemID == reward })

        var weak = try entered("ancient_tomb")
        let loss = try weak.chooseEncounterOption("enter")
        XCTAssertEqual(loss.won, false)
        XCTAssertNil(loss.itemID)
        XCTAssertGreaterThanOrEqual(weak.state.health, 1)
        XCTAssertFalse(weak.isOver, "losing the tomb fight never ends the Run")
    }

    func testTheTombIsNeverPlannedWithNothingToOffer() {
        for seed in UInt64(1)...8 {
            let r = AutoPlayer.play(content: chainless, seed: seed)
            XCTAssertFalse((r.state.encounterPlans ?? []).contains { $0.encounterID == "ancient_tomb" })
        }
    }

    // MARK: Treasure Pavilion

    func bossBeaten(_ library: ContentLibrary, stones: Int = 100) throws -> Run {
        var state = Run(content: library, seed: 9).state
        state.round = 6
        state.encounterPlans = []
        state.upcomingEnemies = ["wild_boar"]
        state.spiritStones = stones
        try state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)], origin: Cell(1, 1)))
        var r = Run(content: library, state: state)
        try r.fight()
        return r
    }

    func testThePavilionFollowsABossAndSellsOnlyEvolvedItemsThatAreNotLastSteps() throws {
        var r = try bossBeaten(content)
        XCTAssertEqual(r.state.phase, .pavilion)
        XCTAssertTrue(r.state.backpack.isUnlocked(Cell(0, 2)), "the Breakthrough's column comes first")
        let offers = r.pavilionOffers.compactMap { $0?.itemID }
        XCTAssertEqual(offers.count, 3)
        XCTAssertEqual(Set(offers).count, 3)
        for id in offers {
            XCTAssertTrue(content.item(id)!.isEvolved, id)
            XCTAssertFalse(content.isLastStep(id), "\(id): last steps must be crafted")
        }
        let first = offers[0]
        XCTAssertEqual(r.pavilionOffers[0]?.price, content.price(of: first))
        let stones = r.state.spiritStones
        try r.buyFromPavilion(slot: 0)
        XCTAssertEqual(r.state.spiritStones, stones - content.price(of: first))
        XCTAssertTrue((r.state.backpack.items + r.storage).contains { $0.itemID == first })
        XCTAssertThrowsError(try r.buyFromPavilion(slot: 0)) { XCTAssertEqual($0 as? RunError, .soldOut) }
        try r.leavePavilion()
        guard case .breakthrough = r.state.phase else { return XCTFail("the Boons follow the Pavilion") }
    }

    func testNoPavilionWhenNothingCanBeOffered() throws {
        let r = try bossBeaten(chainless)
        guard case .breakthrough = r.state.phase else { return XCTFail("straight to the Boons") }
    }

    func testEncountersAndThePavilionAreSaved() throws {
        let r = try entered("hermits_gift")
        XCTAssertEqual(try RunSave.decode(try RunSave.encode(r.state)), r.state)
        let p = try bossBeaten(content)
        XCTAssertEqual(try RunSave.decode(try RunSave.encode(p.state)), p.state)
    }
}
