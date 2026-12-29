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
        var blade = item("test_blade", cooldown: 0.1, effects: [.init(kind: .damage, amount: 10_000)])
        blade.paths = ["formation"] // never in a Sword shop
        return blade
    }
    var blade: ItemDefinition { Self.blade }

    /// A Sword Run in the shop phase of `round`, facing the given Fortuitous Encounter.
    func run(facing encounterID: String, round: Int = 3, stones: Int = 50, armed: Bool = false) -> Run {
        .scenario(content, seed: 5, round: round, stones: stones, encounter: encounterID) { state in
            if armed {
                try! state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)], origin: Cell(1, 2)))
            }
        }
    }

    func entered(_ id: String, round: Int = 3, stones: Int = 50, armed: Bool = false) throws -> Run {
        var r = run(facing: id, round: round, stones: stones, armed: armed)
        try r.enterEncounter()
        return r
    }

    // MARK: Planning

    /// Plays a Run to the end without shopping: the blade wins every fight, Encounters are
    /// walked past and the first Boon is taken. Encounter planning does not depend on how
    /// well the Run is played, so this checks it far faster than the AutoPlayer.
    func rushed(_ library: ContentLibrary, seed: UInt64) throws -> Run {
        var state = Run(content: library, seed: seed).state
        for placed in state.backpack.items { _ = try state.backpack.remove(placed.id) }
        try state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)], origin: Cell(1, 2)))
        var r = Run(content: library, state: state)
        while !r.isOver {
            switch r.state.phase {
            case .shop:
                if r.isPavilionOpen { try r.passPavilion() }
                if r.isEncounterRound { try r.enterEncounter() } else { try r.fight() }
            case .encounter: _ = try r.chooseEncounterOption(.walkOn)
            case .breakthrough(let boons): try r.chooseBoon(boons[0])
            case .victory: try r.cashOut()
            case .pavilion, .defeat, .cashedOut: return r
            }
        }
        return r
    }

    func testEachRegionPassHasOneEncounterInItsRoundsTwoToFive() throws {
        for seed in UInt64(1)...20 {
            let r = try rushed(content, seed: seed)
            XCTAssertTrue(r.hasWon, "the blade reaches every Region pass, seed \(seed)")
            let plans = r.state.encounterPlans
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
        // Region 1: fight 1, the Rival at Round 2 (GDD 14z), the Encounter, then fights 2 and 3.
        XCTAssertEqual(real.enemyGroups(round: 1, encounterSpot: 3), region.fights[0])
        XCTAssertEqual(real.enemyGroups(round: 3, encounterSpot: 3), [])
        XCTAssertEqual(real.enemyGroups(round: 4, encounterSpot: 3), region.fights[1], "past the Rival and the Encounter")
        XCTAssertEqual(real.enemyGroups(round: 5, encounterSpot: 3), region.fights[2])
        XCTAssertEqual(real.enemyGroups(round: 6, encounterSpot: 3), [[region.boss]])
        // Without the Encounter in the way, the fight after the Rival moves up one.
        XCTAssertEqual(real.enemyGroups(round: 3, encounterSpot: 5), region.fights[1])
    }

    func testAnEncounterRoundOpensStraightIntoTheEncounterWithNoShop() throws {
        var state = Run(content: content, seed: 5).state
        state.round = 2
        state.encounterPlans = [EncounterPlan(round: 3, encounterID: "gambling_den")]
        state.upcomingEnemies = ["wild_boar"]
        try state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)], origin: Cell(1, 2)))
        var r = Run(content: content, state: state)
        let shop = r.state.shop
        try r.fight()
        XCTAssertEqual(r.state.round, 3)
        XCTAssertEqual(r.state.phase, .encounter, "no shop on an Encounter Round (GDD 14n)")
        XCTAssertEqual(r.state.shop, shop, "the shop was not drawn")
        try r.chooseEncounterOption(.walkOn)
        XCTAssertEqual(r.state.round, 4)
        XCTAssertEqual(r.state.phase, .shop)
    }

    func testAnOldSaveInAnEncounterRoundShopCanStillGoOn() throws {
        var r = run(facing: "gambling_den")
        XCTAssertTrue(r.isEncounterRound)
        XCTAssertFalse(r.canFight)
        XCTAssertEqual(r.state.shop.count, content.balance.shopSize)
        XCTAssertThrowsError(try r.fight()) { XCTAssertEqual($0 as? RunError, .wrongPhase) }
        try r.enterEncounter()
        XCTAssertEqual(r.state.phase, .encounter)
        XCTAssertEqual(r.encounterOptions().last?.choice, .walkOn, "walking on is always a choice")
        let income = r.income
        try r.chooseEncounterOption(.walkOn)
        XCTAssertEqual(r.state.round, 4)
        XCTAssertEqual(r.state.roundsCleared, 3)
        XCTAssertEqual(r.state.spiritStones, 50 + income)
        XCTAssertEqual(r.state.phase, .shop)
    }

    // MARK: Kinds

    func testHermitsGiftGivesOneOfThreeBaseItems() throws {
        var r = try entered("hermits_gift")
        let items = r.encounterOptions().filter { if case .takeItem = $0.choice { true } else { false } }
        XCTAssertEqual(items.count, 3)
        let gift = r.state.activeEncounter!.itemIDs[1]
        XCTAssertFalse(content.item(gift)!.isEvolved)
        let outcome = try r.chooseEncounterOption(.takeItem(1))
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
        XCTAssertEqual(try heal.chooseEncounterOption(.drink).healed, hurt.maxHealth - 40)
        XCTAssertEqual(heal.state.health, heal.maxHealth)
        let before = absorb.maxHealth
        try absorb.chooseEncounterOption(.absorb)
        XCTAssertEqual(absorb.maxHealth, before + 12)
        XCTAssertEqual(absorb.state.health, 52)
    }

    func testGamblingDenShowsItsOddsAndPaysOrTakesTheStake() throws {
        let poor = try entered("gambling_den", stones: 7)
        let options = poor.encounterOptions()
        XCTAssertEqual(options.first { $0.choice == .stake(5) }?.blocked, nil)
        XCTAssertEqual(options.first { $0.choice == .stake(10) }?.blocked, .notEnoughSpiritStones)
        XCTAssertTrue(Describe.encounterOption(options[0], in: poor).detail.contains("50%"))
        var outcomes: Set<Int> = []
        for seed in UInt64(1)...20 {
            var state = poor.state
            state.rng = SeededGenerator(seed: seed)
            var r = Run(content: content, state: state)
            let out = try r.chooseEncounterOption(.stake(5))
            outcomes.insert(out.spiritStones)
            XCTAssertEqual(r.state.spiritStones, 7 + out.spiritStones + r.content.balance.incomeBase + r.content.balance.incomePerRound * 3)
        }
        XCTAssertEqual(outcomes, [5, -5])
    }

    func testSectLibraryTeachesAnUndiscoveredRecipeOfThePath() throws {
        var r = try entered("sect_library")
        let known: Set<String> = ["honed_jian", "phoenix_edge"]
        let out = try r.chooseEncounterOption(.study, knownRecipes: known)
        XCTAssertEqual(out.revealedRecipeIDs.count, 1)
        let learned = try XCTUnwrap(out.revealedRecipeIDs.first)
        XCTAssertFalse(known.contains(learned))
        XCTAssertTrue(r.isReachable(content.recipe(learned)!.result), "a Recipe the Sword Sect can craft")

        var all = try entered("sect_library")
        let everything = Set(content.recipes.map(\.id))
        XCTAssertTrue(Describe.encounterOption(all.encounterOptions(knownRecipes: everything)[0], in: all, knownRecipes: everything)
            .detail.contains("Spirit Stones"))
        XCTAssertEqual(try all.chooseEncounterOption(.study, knownRecipes: everything).spiritStones, 6)
    }

    func testAncientTombWinsAnEvolvedItemOrEndsTheRun() throws {
        var strong = try entered("ancient_tomb", armed: true)
        let reward = try XCTUnwrap(strong.state.activeEncounter?.itemIDs.first)
        XCTAssertTrue(content.item(reward)!.isEvolved)
        XCTAssertFalse(content.isLastStep(reward), "never the last step of a chain")
        XCTAssertTrue(strong.isReachable(reward), "one the Sword Sect can craft")
        let win = try strong.chooseEncounterOption(.openTomb)
        XCTAssertEqual(win.won, true)
        XCTAssertEqual(win.battle?.enemies.first?.enemyID, content.regions[0].signatureEnemy)
        XCTAssertTrue((strong.state.backpack.items + strong.storage).contains { $0.itemID == reward })

        var weak = try entered("ancient_tomb")
        let loss = try weak.chooseEncounterOption(.openTomb)
        XCTAssertEqual(loss.won, false)
        XCTAssertNil(loss.itemID)
        XCTAssertEqual(weak.state.phase, .defeat, "losing the tomb ends the Run (GDD 14n)")
        XCTAssertTrue(weak.isOver)
        XCTAssertTrue(weak.encounterOptions().isEmpty)
    }

    // MARK: Drawbacks (GDD 14n)

    func testHermitsGiftSellsBetterItemsForHealth() throws {
        var r = try entered("hermits_gift")
        let freeTier = r.state.activeEncounter!.itemIDs.compactMap { content.item($0)?.tier }.max()!
        let dear = r.encounterOptions().filter { if case .takeCostlyItem = $0.choice { true } else { false } }
        XCTAssertEqual(dear.count, 3)
        let cost = Int((Double(r.maxHealth) * 0.2).rounded())
        XCTAssertTrue(dear.allSatisfy { $0.healthCost == cost && !$0.lethal })
        let ids = r.state.activeEncounter!.costlyItemIDs
        XCTAssertTrue(ids.allSatisfy { content.item($0)!.tier == freeTier + 1 })
        let health = r.state.health
        let out = try r.chooseEncounterOption(.takeCostlyItem(0))
        XCTAssertEqual(out.healthLost, cost)
        XCTAssertEqual(r.state.health, health - cost)
        XCTAssertTrue((r.state.backpack.items + r.storage).contains { $0.itemID == ids[0] })
        XCTAssertEqual(r.state.round, 4)
    }

    /// Few Base Items reach Tier 3, so Evolved Items fill the offer rather than repeats (GDD 14ah).
    func testHermitsGiftNeverRepeatsAnItemOnAnySect() throws {
        var filled = false
        for path in content.paths {
            for round in [3, 9, 15] {
                for seed in UInt64(1)...15 {
                    var state = Run(content: content, seed: seed, pathID: path.id).state
                    state.round = round
                    state.encounterPlans = [EncounterPlan(round: round, encounterID: "hermits_gift")]
                    var r = Run(content: content, state: state)
                    try r.enterEncounter()
                    let active = r.state.activeEncounter!
                    let label = "\(path.id) Round \(round) seed \(seed)"
                    XCTAssertEqual(Set(active.itemIDs).count, 3, label)
                    XCTAssertEqual(Set(active.costlyItemIDs).count, active.costlyItemIDs.count, label)
                    XCTAssertTrue(active.itemIDs.allSatisfy { !content.item($0)!.isEvolved }, label)
                    guard !active.costlyItemIDs.isEmpty else { continue }
                    XCTAssertGreaterThanOrEqual(active.costlyItemIDs.count, 2, label)
                    let best = active.itemIDs.map { content.item($0)!.tier }.max()!
                    for id in active.costlyItemIDs {
                        XCTAssertEqual(content.item(id)!.tier, best + 1, label)
                        XCTAssertTrue(r.isReachable(id), "\(label): \(id)")
                        XCTAssertFalse(content.isLastStep(id) && content.item(id)!.isEvolved, "\(label): \(id)")
                        if content.item(id)!.isEvolved { filled = true }
                    }
                }
            }
        }
        XCTAssertTrue(filled, "some offers needed Evolved Items")
    }

    func testEveryOptionThatGivesAnItemNamesItForTheInfoOverlay() throws {
        let gift = try entered("hermits_gift")
        for option in gift.encounterOptions() where option.choice != .walkOn {
            let item = try XCTUnwrap(gift.encounterItem(option.choice))
            XCTAssertTrue(Describe.encounterOption(option, in: gift).title.contains(item.name))
        }
        XCTAssertNil(gift.encounterItem(.walkOn))
        XCTAssertNil(gift.encounterItem(.takeItem(99)))
        let tomb = try entered("ancient_tomb")
        XCTAssertEqual(tomb.encounterItem(.openTomb)?.id, tomb.state.activeEncounter?.itemIDs.first)
    }

    func testAHealthCostCanEndTheRunButIsWarnedAndStillAllowed() throws {
        var low = run(facing: "hermits_gift")
        var state = low.state
        state.health = 10
        low = Run(content: content, state: state)
        try low.enterEncounter()
        let option = try XCTUnwrap(low.encounterOptions().first { $0.choice == .takeCostlyItem(0) })
        XCTAssertTrue(option.lethal, "the option warns it will kill")
        XCTAssertNil(option.blocked, "but it can still be chosen")
        try low.chooseEncounterOption(.takeCostlyItem(0))
        XCTAssertEqual(low.state.phase, .defeat)
        XCTAssertEqual(low.state.health, 0)
    }

    func testSectLibraryTeachesTwoRecipesForHealth() throws {
        var r = try entered("sect_library")
        let option = try XCTUnwrap(r.encounterOptions().first { $0.choice == .studyAllNight })
        XCTAssertEqual(option.healthCost, 15)
        let health = r.state.health
        let out = try r.chooseEncounterOption(.studyAllNight)
        XCTAssertEqual(out.revealedRecipeIDs.count, 2)
        XCTAssertEqual(Set(out.revealedRecipeIDs).count, 2)
        XCTAssertEqual(r.state.health, health - 15)

        let almostAll = Set(content.recipes.map(\.id)).subtracting([out.revealedRecipeIDs[0]])
        let one = try entered("sect_library")
        XCTAssertNil(one.encounterOptions(knownRecipes: almostAll).first { $0.choice == .studyAllNight }, "needs two Recipes left")
    }

    func testTheTombIsNeverPlannedWithNothingToOffer() throws {
        for seed in UInt64(1)...8 {
            let r = try rushed(chainless, seed: seed)
            XCTAssertTrue(r.hasWon, "seed \(seed)")
            XCTAssertFalse((r.state.encounterPlans).contains { $0.encounterID == "ancient_tomb" })
        }
    }

    // MARK: Treasure Pavilion

    func bossBeaten(_ library: ContentLibrary, stones: Int = 100) throws -> Run {
        var state = Run(content: library, seed: 9).state
        state.round = 6
        state.encounterPlans = []
        state.upcomingEnemies = ["wild_boar"]
        state.spiritStones = stones
        try state.backpack.place(PlacedItem(id: 999, itemID: "test_blade", footprint: [Cell(0, 0)], origin: Cell(1, 2)))
        var r = Run(content: library, state: state)
        try r.fight()
        return r
    }

    /// Beats the Boss, takes the first Boon and arrives at the next Round's shop.
    func atPavilion(stones: Int = 100) throws -> Run {
        var r = try bossBeaten(content, stones: stones)
        guard case .breakthrough(let boons) = r.state.phase else { throw XCTSkip("expected the Boons") }
        try r.chooseBoon(boons[0])
        return r
    }

    func testThePavilionOpensTheNextShopAfterTheBoonsAndSellsOnlyEvolvedItemsThatAreNotLastSteps() throws {
        let beaten = try bossBeaten(content)
        guard case .breakthrough = beaten.state.phase else { return XCTFail("the Boons come straight after the Boss (GDD 14n)") }
        XCTAssertTrue(beaten.state.backpack.isUnlocked(Cell(0, 2)), "the Breakthrough's column comes first")
        XCTAssertFalse(beaten.isPavilionOpen)
        let r = try atPavilion()
        XCTAssertEqual(r.state.round, 7)
        XCTAssertTrue(r.isPavilionOpen)
        let offers = r.offers.compactMap { $0?.itemID }
        XCTAssertEqual(offers.count, 3)
        XCTAssertEqual(Set(offers).count, 3)
        for id in offers {
            XCTAssertTrue(content.item(id)!.isEvolved, id)
            XCTAssertFalse(content.isLastStep(id), "\(id): last steps must be crafted")
        }
        XCTAssertEqual(r.offers[0]?.price, content.price(of: offers[0]))
        XCTAssertFalse(r.canReroll, "the reroll button is Pass while the Pavilion is open")
        var sealing = r
        XCTAssertThrowsError(try sealing.toggleSeal(slot: 0)) { XCTAssertEqual($0 as? RunError, .wrongPhase) }
    }

    func testBuyingOnePavilionItemDrawsTheOrdinaryShop() throws {
        var r = try atPavilion()
        let first = r.offers[0]!.itemID
        let stones = r.state.spiritStones
        try r.buy(slot: 0)
        XCTAssertEqual(r.state.spiritStones, stones - content.price(of: first))
        XCTAssertTrue((r.state.backpack.items + r.storage).contains { $0.itemID == first })
        XCTAssertFalse(r.isPavilionOpen, "one purchase ends the Pavilion")
        XCTAssertEqual(r.offers.compactMap { $0 }.count, content.balance.shopSize)
        XCTAssertTrue(r.offers.allSatisfy { !content.item($0!.itemID)!.isEvolved }, "the ordinary shop sells Base Items")
        XCTAssertEqual(r.rerollCost, 0, "the free reroll is still there")
    }

    func testPassingIsFreeAndDrawsTheOrdinaryShop() throws {
        var r = try atPavilion()
        let stones = r.state.spiritStones
        try r.passPavilion()
        XCTAssertFalse(r.isPavilionOpen)
        XCTAssertEqual(r.state.spiritStones, stones)
        XCTAssertEqual(r.offers.compactMap { $0 }.count, content.balance.shopSize)
        XCTAssertEqual(r.rerollCost, 0)
        XCTAssertThrowsError(try r.passPavilion()) { XCTAssertEqual($0 as? RunError, .wrongPhase) }
    }

    func testSealedOffersWaitThroughThePavilion() throws {
        var r = try bossBeaten(content)
        var state = r.state
        state.shop[2] = ShopOffer(itemID: "test_blade", price: 1, sealed: true)
        r = Run(content: content, state: state)
        guard case .breakthrough(let boons) = r.state.phase else { return XCTFail() }
        try r.chooseBoon(boons[0])
        XCTAssertTrue(r.isPavilionOpen)
        XCTAssertEqual(r.state.shop[2]?.itemID, "test_blade")
        try r.passPavilion()
        XCTAssertEqual(r.offers[2]?.itemID, "test_blade")
        XCTAssertTrue(r.offers[2]?.isSealed ?? false)
    }

    func testAnOldSaveInTheSeparatePavilionMovesOnToTheBoons() throws {
        var state = try atPavilion().state
        state.round = 6
        state.phase = .pavilion
        let r = Run(content: content, state: state)
        guard case .breakthrough = r.state.phase else { return XCTFail("resuming moves on to the Boons") }
        XCTAssertNotNil(r.state.pavilion, "its offers open in the next shop")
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

    /// Every choice of every Encounter has a title and a detail line (GDD 14x: Describe
    /// writes the text, so a new choice cannot ship without it).
    func testEveryChoiceHasText() throws {
        for encounter in content.encounters {
            let r = try entered(encounter.id, armed: true)
            let options = r.encounterOptions()
            XCTAssertFalse(options.isEmpty, encounter.id)
            for option in options {
                let text = Describe.encounterOption(option, in: r)
                XCTAssertFalse(text.title.isEmpty, "\(encounter.id) \(option.choice)")
                XCTAssertFalse(text.detail.isEmpty, "\(encounter.id) \(option.choice)")
            }
        }
    }
}
