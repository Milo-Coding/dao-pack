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

    func testTheEndNoteBreaksADamageTieByTheFirstItem() {
        var a = item("blade_a", effects: [.init(kind: .damage, amount: 5)])
        a.name = "Blade A"
        var b = item("blade_b", effects: [.init(kind: .damage, amount: 5)])
        b.name = "Blade B"
        let r = battle([a, b], [PlacedItem(id: 7, itemID: "blade_b", footprint: [Cell(0, 0)], origin: Cell(0, 0)),
                                PlacedItem(id: 3, itemID: "blade_a", footprint: [Cell(0, 0)], origin: Cell(1, 0))],
                       enemies: [enemy("dummy", health: 100)])
        XCTAssertEqual(r.outcome, .victory)
        XCTAssertTrue(r.endNote.hasSuffix("Blade A dealt the most damage."), r.endNote)
    }

    func testCooldownFiresOnSchedule() {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 1)])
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
        let shell = item("shell", type: .charm, trigger: .battleStart, effects: [.init(kind: .shield, amount: 2)])
        let sword = item("sword", cooldown: 10)
        let report = battle([shell, sword], [placed(1, shell, at: Cell(0, 0)), placed(2, sword, at: Cell(2, 2))],
                            enemies: [enemy("hitter", health: 10, attack: 5, cooldown: 1)])
        XCTAssertEqual(report.contributions[1]?.prevented, 20)
        XCTAssertEqual(report.endHealth, 100 - (45 - 20), "9 hits of 5 before the 10s sword lands")
    }

    func testArmorReducesEachHitAndBurnIgnoresIt() {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.3), .init(kind: .burn, amount: 2)])
        let report = battle([sword], [placed(1, sword, at: Cell(0, 0))],
                            enemies: [enemy("golem", health: 1000, attack: 0, armor: 2)])
        _ = report
        // One second in: hit for 3-2=1, then burn 2. Check through the first second's events.
        let afterFirstSecond = report.events.last { $0.tick == 10 }!
        XCTAssertEqual(afterFirstSecond.enemyHealth[0], 1000 - 1 - 2)
    }

    func testHealingIsCappedAtMaxHealth() {
        let pill = item("pill", type: .pill, trigger: .battleStart, effects: [.init(kind: .heal, amount: 0.5)], consumable: true)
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

    /// `timesPerBattle` caps a trigger: the talisman fires every 0.5s but sets the sword off twice (GDD 14z, M40).
    func testTimesPerBattleCapsAnEffect() {
        let talisman = item("talisman", element: .lightning, type: .charm, cooldown: 0.5,
                            effects: [.init(kind: .triggerAdjacent, tag: .type(.weapon), timesPerBattle: 2)])
        let sword = item("sword", cooldown: 5.0)
        let report = battle([talisman, sword], [placed(1, talisman, at: Cell(0, 0)), placed(2, sword, at: Cell(1, 0))],
                            enemies: [enemy("dummy", health: 1000, attack: 0)])
        let swordFires = report.events.filter { if case .itemFired(2) = $0.kind { return $0.tick <= 70 } else { return false } }
        XCTAssertEqual(swordFires.map(\.tick), [5, 10, 59], "set off at 0.5s and 1s, then its own cooldown, restarted in tick 10")
    }

    /// A battle-start effect on a cooldown Item fires once at the start, and never on the cooldown (GDD 14z, M40).
    func testABattleStartEffectOnACooldownItem() {
        let pill = item("pill", type: .pill, cooldown: 1.0,
                        effects: [.init(kind: .shield, amount: 2.0, trigger: .battleStart), .init(kind: .shield, amount: 0.5)])
        let report = battle([pill], [placed(1, pill, at: Cell(0, 0))],
                            enemies: [enemy("dummy", health: 1000, attack: 0)])
        let shields = report.events.filter { $0.tick <= 30 }
            .flatMap { e in (e.amounts ?? []).filter { $0.kind == .shield }.map { (e.tick, $0.amount) } }
        XCTAssertEqual(shields.map(\.0), [0, 10, 20, 30])
        XCTAssertEqual(shields.map(\.1), [20, 5, 5, 5], "20 at the start (2x Defense), then 5 each second")
    }

    func testEffectTriggersAndLimitsAreValidated() {
        let bad = [
            item("passiveStart", cooldown: 1.0, effects: [.init(kind: .damage, amount: 1, trigger: .passive)]),
            item("startOnStart", trigger: .battleStart, effects: [.init(kind: .damage, amount: 1, trigger: .battleStart)]),
            item("zeroTimes", cooldown: 1.0, effects: [.init(kind: .damage, amount: 1, timesPerBattle: 0)]),
            item("both", cooldown: 1.0, effects: [.init(kind: .damage, amount: 1, oncePerBattle: true, timesPerBattle: 2)]),
        ]
        let problems = TestContent.custom(items: bad, enemies: []).validate()
        XCTAssertTrue(problems.contains("passiveStart: an effect's own trigger can only be battleStart, on a cooldown Item"), "\(problems)")
        XCTAssertTrue(problems.contains("startOnStart: an effect's own trigger can only be battleStart, on a cooldown Item"), "\(problems)")
        XCTAssertTrue(problems.contains("zeroTimes: timesPerBattle needs 1 or more"), "\(problems)")
        XCTAssertTrue(problems.contains("both: use timesPerBattle or oncePerBattle, not both"), "\(problems)")
    }

    func testLimitsAndBattleStartEffectsAreDescribed() {
        let saber = item("saber", cooldown: 2.0, effects: [.init(kind: .damage, amount: 1),
                                                            .init(kind: .triggerAdjacent, tag: .type(.weapon), timesPerBattle: 2)])
        let pill = item("pill", type: .pill, cooldown: 3.0,
                        effects: [.init(kind: .shield, amount: 2.0, trigger: .battleStart), .init(kind: .shield, amount: 0.5)])
        let content = TestContent.custom(items: [saber, pill], enemies: [])
        XCTAssertTrue(Describe.rules(for: saber, content: content).contains { $0.contains("(twice per battle)") },
                      "\(Describe.rules(for: saber, content: content))")
        let lines = Describe.rules(for: pill, content: content)
        XCTAssertTrue(lines.first?.hasPrefix("Battle start: ") ?? false, "\(lines)")
        XCTAssertTrue(lines.contains { $0.hasPrefix("Every 3s: ") }, "\(lines)")
    }

    func mirrorBattle(seed: UInt64, percent: Int = 50, shield: Bool = false) -> BattleReport {
        let torch = item("torch", cooldown: 1.0, effects: [.init(kind: .burn, amount: 3)])
        let ward = item("ward", type: .charm, trigger: .battleStart, effects: [.init(kind: .shield, amount: 100)])
        let content = TestContent.custom(items: [torch, ward],
                                         enemies: [enemy("mirror", health: 1000, attack: 0, reflect: Reflect(burnPercent: percent))])
        var pack = open()
        try! pack.place(placed(1, torch, at: Cell(0, 0)))
        if shield { try! pack.place(placed(2, ward, at: Cell(1, 0))) }
        return BattleSimulator.run(backpack: pack, content: content, pathID: "none", modifiers: RunModifiers(),
                                   health: 100, enemyIDs: ["mirror"], round: 1, seed: seed)
    }

    func bounces(_ r: BattleReport) -> Int {
        r.events.filter { if case .reflect = $0.kind { return true } else { return false } }.count
    }

    func testMirrorSkinBouncesSomeBurnsOntoTheCultivator() {
        let report = mirrorBattle(seed: 3)
        let fires = report.events.filter { if case .itemFired = $0.kind { return true } else { return false } }.count
        let bounced = bounces(report)
        XCTAssertGreaterThan(bounced, 0)
        XCTAssertLessThan(bounced, fires, "about half bounce, not all")
        XCTAssertTrue(report.events.contains { ($0.cultivatorBurn ?? 0) > 0 }, "the Cultivator shows a burn badge")
        XCTAssertTrue(report.events.contains { e in (e.amounts ?? []).contains { $0.enemy == nil && $0.kind == .burn } },
                      "bounced burn ticks on the Cultivator")
        let beforePressure = report.events.last { $0.tick <= 400 }!
        XCTAssertLessThan(beforePressure.cultivatorHealth, 100, "it hurts before Tribulation Pressure starts")
    }

    func testMirrorSkinIsSeededAndNeverBouncesHits() {
        XCTAssertEqual(mirrorBattle(seed: 3), mirrorBattle(seed: 3), "the same seed plays the same battle")
        XCTAssertNotEqual(Set((1...6).map { bounces(mirrorBattle(seed: $0)) }).count, 1, "different seeds differ")
        XCTAssertEqual(bounces(mirrorBattle(seed: 3, percent: 0)), 0)
        let big = item("big", cooldown: 1.0, effects: [.init(kind: .damage, amount: 40)])
        let report = battle([big], [placed(1, big, at: Cell(0, 0))],
                            enemies: [enemy("mirror", health: 400, attack: 0, reflect: Reflect(burnPercent: 100))])
        XCTAssertEqual(report.endHealth, 100, "big hits are no longer reflected")
    }

    func testShieldsAbsorbABouncedBurn() {
        let report = mirrorBattle(seed: 3, shield: true)
        XCTAssertGreaterThan(bounces(report), 0)
        XCTAssertTrue(report.events.filter { $0.tick <= 400 }.allSatisfy { $0.cultivatorHealth == 100 },
                      "the shield takes the burn")
    }

    func testTribulationPressureEndsLongFights() {
        let shield = item("shield", type: .charm, cooldown: 1.0, effects: [.init(kind: .shield, amount: 5)])
        let report = battle([shield], [placed(1, shield, at: Cell(0, 0))],
                            enemies: [enemy("wall", health: 1000, attack: 1)])
        XCTAssertEqual(report.outcome, .defeat)
        XCTAssertLessThan(report.seconds, 60)
        XCTAssertTrue(report.endNote.contains("Tribulation Pressure"))
    }

    func testEventsCarryTheNumbersShown() {
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 1)])
        let salve = item("salve", cooldown: 2.0, effects: [.init(kind: .heal, amount: 0.05), .init(kind: .shield, amount: 0.4)])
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
        let sword = item("sword", cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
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
