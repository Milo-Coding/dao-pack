import XCTest
@testable import GameCore

/// Rivals (GDD 14z, M43; ADR 0012): a Cultivator of the player's Sect whose Backpack fights
/// under the player's rules, aimed at the Cultivator.
final class RivalTests: XCTestCase {
    /// A charm, so no Sect's Type boost or Innate touches it: 1x Qi (10) damage every second.
    static let charm = item("charm", type: .charm, cooldown: 1.0, effects: [.init(kind: .damage, amount: 1.0)])
    static let ward = item("ward", type: .charm, trigger: .battleStart, effects: [.init(kind: .shield, amount: 2.0)])
    static let venom = item("venom", type: .charm, cooldown: 1.0, effects: [.init(kind: .poison, amount: 3)])
    static let flame = item("flame", type: .charm, cooldown: 1.0, effects: [.init(kind: .burn, amount: 2)])
    let content = TestContent.custom(items: [charm, ward, venom, flame], enemies: [])

    func pack(_ items: [ItemDefinition]) -> Backpack {
        var pack = open()
        for (i, item) in items.enumerated() { try! pack.place(placed(i + 1, item, at: Cell(i, 0))) }
        return pack
    }

    func fight(player: [ItemDefinition], rival: [ItemDefinition], cultivator: String = "sword_disciple", seed: UInt64 = 1) -> BattleReport {
        BattleSimulator.run(backpack: pack(player), content: content, pathID: "none", modifiers: RunModifiers(),
                            health: 100, enemyIDs: [], round: 2, seed: seed,
                            rival: RivalLoadout(cultivatorID: cultivator, backpack: pack(rival)))
    }

    func damageToCultivator(_ r: BattleReport) -> [(tick: Int, amount: Int)] {
        r.events.flatMap { e in (e.amounts ?? []).filter { $0.enemy == nil && $0.kind == .damage }.map { (e.tick, $0.amount) } }
    }

    func testTheRivalIsTheirCultivatorAtTheirOwnNumbers() {
        let report = fight(player: [], rival: [Self.charm])
        XCTAssertEqual(report.enemies.map(\.enemyID), ["sword_disciple"])
        XCTAssertEqual(report.enemies.first?.maxHealth, 100, "the Disciple's maximum health, with no Round scaling")
        XCTAssertEqual(report.outcome, .defeat)
    }

    func testTheRivalsItemsHitTheCultivatorOnTheirCooldown() {
        let hits = damageToCultivator(fight(player: [], rival: [Self.charm]))
        XCTAssertEqual(hits.prefix(3).map(\.tick), [10, 20, 30])
        XCTAssertEqual(hits.prefix(3).map(\.amount), [10, 10, 10], "1x the Rival's Qi")
    }

    /// The same Backpack on both sides lands the same blows; Items fire before enemies, so the
    /// player wins the race with what the tenth blow would have taken.
    func testTheSameBackpackOnBothSidesFightsTheSame() {
        let report = fight(player: [Self.charm], rival: [Self.charm])
        XCTAssertEqual(report.outcome, .victory)
        XCTAssertEqual(report.endHealth, 10, "nine hits of 10 taken before the tenth of the player's lands")
        let dealt = report.events.flatMap { ($0.amounts ?? []).filter { $0.enemy == 0 && $0.kind == .damage }.map(\.amount) }
        XCTAssertEqual(Set(dealt), [10])
    }

    func testShieldsGoOnTheRivalAndStatusesOnTheCultivator() {
        let report = fight(player: [], rival: [Self.ward, Self.venom, Self.flame])
        // The Rival's own Sect rules apply: the three in a row make a Sword Line.
        let side = content.rivalSide(RivalLoadout(cultivatorID: "sword_disciple", backpack: pack([Self.ward, Self.venom, Self.flame])))!
        let shield = side.analysis.items.first { $0.definition.id == "ward" }!.effects[0].amount
        XCTAssertGreaterThan(shield, 20, "2x the Rival's Defense, raised by their Line")
        XCTAssertEqual(report.events.first?.enemyShield.first, shield, "on the Rival at battle start")
        XCTAssertTrue(report.events.contains { $0.cultivatorStatus(.poison) > 0 })
        XCTAssertTrue(report.events.contains { $0.cultivatorStatus(.burn) > 0 })
        XCTAssertFalse(report.endNote.contains("Mirror Skin"), "a Rival's burn is not a bounced one")
    }

    func testTheRivalsInnateOpensWithItsStatusOnTheCultivator() {
        let report = fight(player: [Self.charm], rival: [Self.charm], cultivator: "sword_flying_prodigy")
        XCTAssertNotNil(report.events.first?.stunnedItems, "First Glint stuns one of the player's Items at the start")
    }

    func testARivalBattleIsDeterministic() {
        XCTAssertEqual(fight(player: [Self.charm], rival: [Self.venom, Self.charm], cultivator: "sword_blind_elder", seed: 4),
                       fight(player: [Self.charm], rival: [Self.venom, Self.charm], cultivator: "sword_blind_elder", seed: 4))
    }

    // MARK: In a Run

    func testRivalsAreOtherCultivatorsOfTheSectWithNoRepeats() {
        let real = TestContent.library
        for seed: UInt64 in 1...12 {
            for c in real.cultivators {
                let run = Run(content: real, seed: seed, pathID: c.path, cultivatorID: c.id)
                XCTAssertEqual(run.state.rivalIDs.count, 3, c.id)
                XCTAssertFalse(run.state.rivalIDs.contains(c.id), "never the Cultivator played")
                XCTAssertTrue(run.state.rivalIDs.allSatisfy { real.cultivator($0)?.path == c.path }, "of the player's own Sect")
                XCTAssertEqual(Set(run.state.rivalIDs).count, 3, "no repeats, seed \(seed)")
            }
        }
        XCTAssertEqual(Run(content: real, seed: 9).state.rivalIDs, Run(content: real, seed: 9).state.rivalIDs)
        XCTAssertNotEqual(Set((1...8).map { Run(content: real, seed: $0).state.rivalIDs }).count, 1, "seeds differ")
    }

    func testARivalRoundHasTheRivalAndNoEnemiesAndNeverTheEncounter() {
        let real = TestContent.library
        for seed: UInt64 in 1...20 {
            var run = Run(content: real, seed: seed)
            XCTAssertTrue(run.state.encounterPlans.allSatisfy { $0.round != 2 }, "seed \(seed)")
            run.nextRound()
            XCTAssertEqual(run.state.round, 2)
            XCTAssertEqual(run.state.upcomingRival, run.state.rivalIDs[0], "seed \(seed)")
            XCTAssertEqual(run.state.upcomingEnemies, [])
            XCTAssertTrue(run.hasOpponent)
            run.nextRound()
            XCTAssertNil(run.state.upcomingRival, "Round 3 is not a Rival Round")
        }
    }

    func testARivalRoundIsFoughtWithTheRivalsBackpack() throws {
        let real = TestContent.library
        var run = Run(content: real, seed: 3)
        run.nextRound()
        let rival = try XCTUnwrap(run.state.upcomingRival)
        let report = try run.fight()
        XCTAssertEqual(report.enemies.map(\.enemyID), [rival])
    }

    func testSavesFromBeforeRivalsHaveNone() throws {
        let run = Run(content: TestContent.library, seed: 3)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run.state)) as! [String: Any]
        json.removeValue(forKey: "rivalIDs")
        json.removeValue(forKey: "upcomingRival")
        let old = try JSONDecoder().decode(RunState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.rivalIDs, [])
        XCTAssertNil(Run(content: TestContent.library, state: old).rivalThisRound)
    }
}
