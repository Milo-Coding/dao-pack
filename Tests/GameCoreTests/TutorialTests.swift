import XCTest
@testable import GameCore

/// GDD 14ab: the guided first Run and the first-time tips.
final class TutorialTests: XCTestCase {
    let content = TestContent.shipped
    var script: TutorialScript { content.tutorial! }

    func guidedRun() -> Run {
        Run(content: content, seed: script.seed, pathID: script.path, guided: true)
    }

    func testTheShippedTutorialIsValid() {
        XCTAssertEqual(content.validateTutorial(), [])
        XCTAssertEqual(script.path, "sword")
    }

    func testScriptedRoundsReplaceTheSeedsShopAndEnemies() throws {
        let run = guidedRun()
        let round1 = try XCTUnwrap(script.round(1))
        XCTAssertEqual(run.state.shop.map { $0?.itemID }, round1.shop)
        XCTAssertEqual(run.state.shop.map { $0?.price }, round1.shop.map(content.price))
        XCTAssertEqual(run.state.upcomingEnemies, round1.enemies)
        XCTAssertEqual(run.state.backpack.items.map(\.itemID), ["rusty_jian"])
    }

    func testTheGuidedSeedHasNoEncounterOrRivalInTheScriptedRounds() {
        var run = guidedRun()
        for round in script.rounds.map(\.round) {
            XCTAssertEqual(run.state.round, round)
            XCTAssertFalse(run.isEncounterRound, "Round \(round)")
            XCTAssertNil(run.state.upcomingRival, "Round \(round)")
            // A Sect Disciple is dressed in another Sect's look, as in any fight.
            XCTAssertEqual(run.state.upcomingEnemies.map { String($0.split(separator: "@")[0]) }, script.round(round)!.enemies)
            // Win each fight for the test, so the next scripted Round comes up.
            run.state.upcomingEnemies = []
            XCTAssertNoThrow(try run.fight(), "Round \(round)")
        }
    }

    func testTheRegionMapShowsNoRivalOnAScriptedRound() throws {
        let rivalRound = try XCTUnwrap(content.rivalRounds.first)
        XCTAssertNotNil(script.round(rivalRound), "the first Rival Round is scripted")
        XCTAssertEqual(guidedRun().regionMap.nodes.first { $0.round == rivalRound }?.kind, .fight)
        let plain = Run(content: content, seed: script.seed, pathID: script.path)
        XCTAssertEqual(plain.regionMap.nodes.first { $0.round == rivalRound }?.kind, .rival)
    }

    func testASkippedTutorialKeepsItsScriptedRoundsOffTheRivalOnTheMap() throws {
        let rivalRound = try XCTUnwrap(content.rivalRounds.first)
        var run = guidedRun()
        while run.state.round <= rivalRound {
            run.state.upcomingEnemies = []
            _ = try run.fight()
        }
        run.endGuidance()
        XCTAssertEqual(run.regionMap.nodes.first { $0.round == rivalRound }?.kind, .fight,
                       "the scripted Round fought no Rival, so the map must not show one after a skip")
        let loaded = try JSONDecoder().decode(RunState.self, from: JSONEncoder().encode(run.state))
        XCTAssertEqual(loaded.guidanceEndedRound, run.state.round)
    }

    func testTheIssuedJianAloneBeatsTheFirstScriptedEnemy() throws {
        var run = guidedRun()
        _ = try run.fight()
        XCTAssertEqual(run.state.round, 2)
    }

    func testRoundTwoOffersTheWhetstoneThatRefinesTheIssuedJian() throws {
        var run = guidedRun()
        _ = try run.fight()
        XCTAssertEqual(run.state.round, 2)
        let slot = try XCTUnwrap(run.state.shop.firstIndex { $0?.itemID == "whetstone" })
        let crafted = try run.buy(slot: slot, at: Cell(2, 2))
        XCTAssertEqual(crafted.map(\.recipeID), ["honed_jian"])
    }

    func testAnUnguidedRunAndASkippedRunPlayTheSeed() throws {
        let plain = Run(content: content, seed: script.seed, pathID: script.path)
        XCTAssertNotEqual(plain.state.shop.map { $0?.itemID }, script.round(1)!.shop)
        // Guidance only applies to the tutorial's Sect.
        XCTAssertFalse(Run(content: content, seed: 3, pathID: "mage", guided: true).state.guided)
        var skipped = guidedRun()
        skipped.endGuidance()
        // The Round in hand keeps its script; the next is drawn from the seed.
        XCTAssertEqual(skipped.state.upcomingEnemies, script.round(1)!.enemies)
        _ = try skipped.fight()
        XCTAssertNotEqual(skipped.state.shop.map { $0?.itemID }, script.round(2)!.shop)
    }

    func testTheGuidedRunIsDeterministicAndSaves() throws {
        var a = guidedRun(), b = guidedRun()
        _ = try a.fight(); _ = try b.fight()
        XCTAssertEqual(a.state, b.state)
        let data = try JSONEncoder().encode(a.state)
        let loaded = try JSONDecoder().decode(RunState.self, from: data)
        XCTAssertTrue(loaded.guided)
        XCTAssertEqual(loaded, a.state)
    }

    func testCurrentStepPassesOverEarlierRoundsAndWaitsForLaterOnes() {
        let steps = [TutorialStep(id: "a", round: 1, text: "a", doneWhen: .buy),
                     TutorialStep(id: "b", round: 1, text: "b", doneWhen: .fight),
                     TutorialStep(id: "c", round: 2, text: "c", doneWhen: .refine)]
        let s = TutorialScript(path: "sword", seed: 1, rounds: [], steps: steps, tips: [:])
        XCTAssertEqual(s.currentStep(done: 0, round: 1)?.step.id, "a")
        XCTAssertEqual(s.currentStep(done: 1, round: 1)?.step.id, "b")
        XCTAssertNil(s.currentStep(done: 2, round: 1), "c waits for Round 2")
        XCTAssertFalse(s.isFinished(done: 2, round: 1))
        XCTAssertEqual(s.currentStep(done: 1, round: 2)?.index, 2, "b is passed over in Round 2")
        XCTAssertNil(s.currentStep(done: 3, round: 2))
        XCTAssertTrue(s.isFinished(done: 3, round: 2))
        XCTAssertTrue(s.isFinished(done: 0, round: 3))
    }

    func testTriggers() throws {
        XCTAssertEqual(TutorialTrigger.of(.buy(slot: 0, origin: Cell(1, 2), rotation: 0)), .buy)
        XCTAssertEqual(TutorialTrigger.of(.buyToStorage(slot: 0, rotation: 0)), .buy)
        XCTAssertEqual(TutorialTrigger.of(.rotate(instanceID: 1)), .rotate)
        XCTAssertEqual(TutorialTrigger.of(.move(instanceID: 1, origin: Cell(1, 2), rotation: 1)), .rotate)
        XCTAssertNil(TutorialTrigger.of(.move(instanceID: 1, origin: Cell(1, 2), rotation: nil)))
        XCTAssertEqual(TutorialTrigger.of(.fight), .fight)
        XCTAssertEqual(TutorialTrigger.of(.store(instanceID: 1)), .store)
        XCTAssertEqual(TutorialTrigger.of(.sell(instanceID: 1)), .sell)
        XCTAssertEqual(TutorialTrigger.of(.toggleSeal(slot: 2)), .seal)
        XCTAssertNil(TutorialTrigger.of(.reroll))

        // The Rusty Jian alone forms no Line; an Iron Spear lying beside it does (both Metal Weapons).
        var run = guidedRun()
        XCTAssertFalse(TutorialTrigger.line.holds(in: run))
        let slot = try XCTUnwrap(run.state.shop.firstIndex { $0?.itemID == "iron_spear" })
        let action = RunAction.buy(slot: slot, origin: Cell(2, 2), rotation: 0)
        try run.apply(action)
        XCTAssertEqual(TutorialTrigger.fired(after: action, refined: false, run: run), [.buy, .line])
        XCTAssertTrue(TutorialTrigger.fired(after: .fight, refined: true, run: run).isSuperset(of: [.fight, .refine]))
    }

    func testAdvanceDoesTheStepShowingAndAnyThatAlreadyHold() throws {
        var run = guidedRun()
        XCTAssertEqual(script.advance(done: 0, fired: [.buy], run: run), 0, "the first step wants Got it")
        XCTAssertEqual(script.advance(done: 0, fired: [.gotIt], run: run), 1)
        XCTAssertEqual(script.advance(done: 1, fired: [.buy], run: run), 2)
        XCTAssertEqual(script.advance(done: 1, fired: [.buy, .rotate], run: run), 3, "buying a turned offer does both")
        // In Round 2 with a Line already laid, Refinement is next, then the Line step passes at once.
        let slot = try XCTUnwrap(run.state.shop.firstIndex { $0?.itemID == "iron_spear" })
        try run.apply(.buy(slot: slot, origin: Cell(2, 2), rotation: 0))
        _ = try run.fight()
        let refine = try XCTUnwrap(script.steps.firstIndex { $0.id == "refine" })
        XCTAssertEqual(script.currentStep(done: 2, round: run.state.round)?.index, refine, "Round 1's leftovers are passed over")
        XCTAssertEqual(script.advance(done: 2, fired: [], run: run), 2)
        XCTAssertEqual(script.advance(done: 2, fired: [.refine], run: run), refine + 2)
    }

    func testFirstTimeTipsWaitForTheScriptedRoundsAndShowOnce() {
        let guided = guidedRun()
        XCTAssertNil(TipTopic.next(for: guided, seen: []))
        let plain = Run(content: content, seed: 4, pathID: "mage")
        XCTAssertEqual(TipTopic.next(for: plain, seen: []), .sect)
        XCTAssertEqual(TipTopic.next(for: plain, seen: ["sect.mage"]), .cells)
        XCTAssertNil(TipTopic.next(for: plain, seen: ["sect.mage", "cells"]))
    }

    func testTipTopicsFollowTheRun() throws {
        let run = Run(content: content, seed: 4, pathID: "sword")
        let topics = TipTopic.applying(to: run)
        XCTAssertTrue(topics.contains(.sect))
        XCTAssertTrue(topics.contains(.cells))
        XCTAssertFalse(topics.contains(.statuses))
        XCTAssertFalse(topics.contains(.breakthrough))
        XCTAssertEqual(TipTopic.sect.key(pathID: "mage"), "sect.mage")
        XCTAssertEqual(TipTopic.boss.key(pathID: "mage"), "boss")

        let bossID = content.regions[0].boss
        let boss = Run.scenario(round: content.roundsPerRegion, edit: { $0.upcomingEnemies = [bossID] })
        XCTAssertTrue(TipTopic.applying(to: boss).contains(.boss))
        XCTAssertFalse(TipTopic.applying(to: boss).contains(.sect))

        let burning = Run.scenario(edit: { state in
            try! state.backpack.place(PlacedItem(id: 90, itemID: "fire_crow", footprint: [Cell(0, 0)], origin: Cell(2, 2)))
        })
        XCTAssertTrue(TipTopic.applying(to: burning).contains(.statuses))
    }

    func testValidationCatchesABadScript() {
        let bad = TutorialScript(path: "sword", seed: 1,
                                 rounds: [TutorialRound(round: 1, shop: ["honed_jian", "nope", "thunder_saber", "fire_pill"], enemies: ["ghost"]),
                                          TutorialRound(round: content.roundsPerRegion, shop: [], enemies: [])],
                                 steps: [TutorialStep(id: "x", round: 2, text: "", doneWhen: .buy),
                                         TutorialStep(id: "x", round: 1, text: "y", doneWhen: .buy)],
                                 tips: [:])
        let c = content
        let lib = ContentLibrary(items: c.items, enemies: c.enemies, regions: c.regions, boons: c.boons, paths: c.paths,
                                 cosmetics: c.cosmetics, recipes: c.recipes, patterns: c.patterns, encounters: c.encounters,
                                 cultivators: c.cultivators, skins: c.skins, rivals: c.rivals, tutorial: bad, balance: c.balance)
        let problems = Set(lib.validateTutorial())
        for expected in ["tutorial round 1: needs 5 shop Items", "tutorial round 1: honed_jian is not sold in the shop",
                         "tutorial round 1: unknown Item nope", "tutorial round 1: thunder_saber must not need unlocking",
                         "tutorial round 1: fire_pill is not a Sword Item", "tutorial round 1: unknown enemy ghost",
                         "tutorial round 6: a Boss Round can't be scripted", "tutorial round 6: needs an enemy",
                         "tutorial: duplicate step ids", "tutorial: steps must be in Round order",
                         "tutorial step x: needs text", "tutorial: no tip for cells"] {
            XCTAssertTrue(problems.contains(expected), expected)
        }
    }
}
