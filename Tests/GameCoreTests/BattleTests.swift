import XCTest
@testable import GameCore

final class BattleTests: XCTestCase {
    func battle(_ items: [ItemDefinition], _ placements: [PlacedItem], enemies: [EnemyDefinition],
                health: Int = 100) -> BattleReport {
        let content = TestContent.custom(items: items, enemies: enemies)
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BattleSimulator.run(backpack: pack, content: content, pathID: "none", modifiers: RunModifiers(),
                                   health: health, enemyIDs: enemies.map(\.id), round: 1)
    }

    func testCooldownFiresOnSchedule() {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 10)])
        let report = battle([sword], [placed(1, sword, at: Cell(0, 0))], enemies: [enemy("dummy", health: 30, attack: 0)])
        XCTAssertEqual(report.outcome, .victory)
        XCTAssertEqual(report.ticks, 30, "three hits at 1.0s, 2.0s and 3.0s")
        XCTAssertEqual(report.contributions[1]?.damage, 30)
    }

    func testSameTickResolvesInReadingOrder() {
        let a = item("a", cooldown: 1.0)
        let report = battle([a], [placed(1, a, at: Cell(3, 2)), placed(2, a, at: Cell(0, 0)), placed(3, a, at: Cell(1, 2))],
                            enemies: [enemy("dummy", health: 1000, attack: 0)])
        let order = report.events.compactMap { e -> Int? in
            if case .itemFired(let id) = e.kind, e.tick == 10 { return id } else { return nil }
        }
        XCTAssertEqual(order, [2, 3, 1])
    }

    func testSpeedBonusShortensCooldown() {
        let fast = item("fast", cooldown: 1.0, synergies: [Synergy(relation: .adjacent, tag: .type(.charm), bonus: Bonus(stat: .speed, amount: 100), perMatch: nil)])
        let charm = item("charm", type: .charm, trigger: .passive)
        let report = battle([fast, charm], [placed(1, fast, at: Cell(0, 0)), placed(2, charm, at: Cell(1, 0))],
                            enemies: [enemy("dummy", health: 20, attack: 0)])
        XCTAssertEqual(report.ticks, 10, "fires every 0.5s, so two hits by 1.0s")
    }

    func testShieldAbsorbsAndCountsAsPrevented() {
        let shell = item("shell", type: .charm, trigger: .battleStart, effects: [.init(kind: .shield, amount: 20)])
        let sword = item("sword", cooldown: 10)
        let report = battle([shell, sword], [placed(1, shell, at: Cell(0, 0)), placed(2, sword, at: Cell(2, 2))],
                            enemies: [enemy("hitter", health: 10, attack: 5, cooldown: 1)])
        XCTAssertEqual(report.contributions[1]?.prevented, 20)
        XCTAssertEqual(report.endHealth, 100 - (45 - 20), "9 hits of 5 before the 10s sword lands")
    }

    func testArmorReducesEachHitAndBurnIgnoresIt() {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 3), .init(kind: .burn, amount: 2)])
        let report = battle([sword], [placed(1, sword, at: Cell(0, 0))],
                            enemies: [enemy("golem", health: 1000, attack: 0, armor: 2)])
        _ = report
        // One second in: hit for 3-2=1, then burn 2. Check through the first second's events.
        let afterFirstSecond = report.events.last { $0.tick == 10 }!
        XCTAssertEqual(afterFirstSecond.enemyHealth[0], 1000 - 1 - 2)
    }

    func testHealingIsCappedAtMaxHealth() {
        let pill = item("pill", type: .pill, trigger: .battleStart, effects: [.init(kind: .heal, amount: 50)], consumable: true)
        let sword = item("sword")
        let report = battle([pill, sword], [placed(1, pill, at: Cell(0, 0)), placed(2, sword, at: Cell(2, 0))],
                            enemies: [enemy("dummy", health: 10, attack: 0)], health: 80)
        XCTAssertEqual(report.contributions[1]?.healing, 20)
        XCTAssertEqual(report.consumed, [1])
    }

    func testTriggerAdjacentFiresNeighborWeapons() {
        let talisman = item("talisman", element: .lightning, type: .charm, cooldown: 0.5,
                            effects: [.init(kind: .triggerAdjacent, tag: .type(.weapon), oncePerBattle: true)])
        let sword = item("sword", cooldown: 5.0)
        let report = battle([talisman, sword], [placed(1, talisman, at: Cell(0, 0)), placed(2, sword, at: Cell(1, 0))],
                            enemies: [enemy("dummy", health: 1000, attack: 0)])
        let swordFires = report.events.filter { if case .itemFired(2) = $0.kind { return $0.tick <= 50 } else { return false } }
        XCTAssertEqual(swordFires.map(\.tick), [5], "fired early once at 0.5s, then its cooldown restarted")
    }

    func testReflectPunishesBigHits() {
        let big = item("big", cooldown: 1.0, effects: [.init(kind: .damage, amount: 40)])
        let report = battle([big], [placed(1, big, at: Cell(0, 0))],
                            enemies: [enemy("mirror", health: 40, attack: 0, reflect: Reflect(threshold: 25, percent: 50))])
        XCTAssertEqual(report.endHealth, 80)
    }

    func testTribulationPressureEndsLongFights() {
        let shield = item("shield", type: .charm, cooldown: 1.0, effects: [.init(kind: .shield, amount: 50)])
        let report = battle([shield], [placed(1, shield, at: Cell(0, 0))],
                            enemies: [enemy("wall", health: 1000, attack: 1)])
        XCTAssertEqual(report.outcome, .defeat)
        XCTAssertLessThan(report.seconds, 60)
        XCTAssertTrue(report.endNote.contains("Tribulation Pressure"))
    }

    func testEventsCarryTheNumbersShown() {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 10)])
        let salve = item("salve", cooldown: 2.0, effects: [.init(kind: .heal, amount: 5), .init(kind: .shield, amount: 4)])
        let report = battle([sword, salve], [placed(1, sword, at: Cell(0, 0)), placed(2, salve, at: Cell(1, 0))],
                            enemies: [enemy("dummy", health: 40, attack: 3)], health: 50)
        let swordHit = report.events.first { if case .itemFired(1) = $0.kind { return true } else { return false } }
        XCTAssertEqual(swordHit?.amounts, [BattleAmount(enemy: 0, kind: .damage, amount: 10)])
        let salveFired = report.events.first { if case .itemFired(2) = $0.kind { return true } else { return false } }
        XCTAssertEqual(salveFired?.amounts, [BattleAmount(enemy: nil, kind: .heal, amount: 5),
                                            BattleAmount(enemy: nil, kind: .shield, amount: 4)])
        let enemyHit = report.events.first { if case .enemyActed(0, .attack, _) = $0.kind { return true } else { return false } }
        XCTAssertEqual(enemyHit?.amounts, [BattleAmount(enemy: nil, kind: .damage, amount: 3)])
    }

    func testEventsCarryBurnStacks() {
        let torch = item("torch", cooldown: 1.0, effects: [.init(kind: .burn, amount: 3)])
        let report = battle([torch], [placed(1, torch, at: Cell(0, 0))], enemies: [enemy("dummy", health: 1000, attack: 0)])
        // The torch lands 3 stacks at 1.0s; burns tick after Items in the same second, leaving 2.
        let at10 = report.events.filter { $0.tick == 10 }
        XCTAssertEqual(at10.first?.enemyBurn, [3])
        XCTAssertEqual(at10.last?.enemyBurn, [2])
        XCTAssertEqual(at10.last?.amounts, [BattleAmount(enemy: 0, kind: .burn, amount: 3)])
    }

    func testCooldownFillIsReportedAndResetsWhenFiring() throws {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 1)])
        let report = battle([sword], [placed(1, sword, at: Cell(0, 0))], enemies: [enemy("dummy", health: 1000, attack: 0)])
        XCTAssertEqual(try XCTUnwrap(report.cooldownRates?[1]), 0.1, accuracy: 1e-9)
        let fired = try XCTUnwrap(report.events.first { if case .itemFired(1) = $0.kind { return true } else { return false } })
        XCTAssertEqual(fired.itemProgress?[1], 0)
    }

    func testActiveAurasListPassiveItemsWithATarget() {
        let sword = item("sword", cooldown: 1.0)
        let banner = item("banner", type: .charm, trigger: .passive,
                          auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .power, amount: 10))])
        let lonely = item("lonely", type: .charm, trigger: .passive,
                          auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .power, amount: 10))])
        let report = battle([sword, banner, lonely],
                            [placed(1, sword, at: Cell(0, 0)), placed(2, banner, at: Cell(1, 0)), placed(3, lonely, at: Cell(3, 3))],
                            enemies: [enemy("dummy", health: 5, attack: 0)])
        XCTAssertEqual(report.activeAuras, [2])
    }

    func testSameInputsGiveSameReport() {
        let content = TestContent.library
        var run = Run(content: content, seed: 7)
        try? run.buy(slot: 0); try? run.buy(slot: 1)
        let s = run.state
        let a = BattleSimulator.run(backpack: s.backpack, content: content, pathID: s.pathID, modifiers: run.modifiers,
                                    health: s.health, enemyIDs: s.upcomingEnemies, round: s.round)
        let b = BattleSimulator.run(backpack: s.backpack, content: content, pathID: s.pathID, modifiers: run.modifiers,
                                    health: s.health, enemyIDs: s.upcomingEnemies, round: s.round)
        XCTAssertEqual(a, b)
    }
}
