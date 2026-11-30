import XCTest
@testable import GameCore

/// Item numbers are multiples of the Cultivator's stats, and some effects are conditional
/// (GDD 14v, ADR 0008).
final class StatScalingTests: XCTestCase {
    func analyze(_ items: [ItemDefinition], _ placements: [PlacedItem],
                 tweak: (inout BalanceConfig) -> Void = { _ in }) -> BuildAnalysis {
        let content = TestContent.custom(items: items, tweak: tweak)
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BuildAnalysis(backpack: pack, content: content, pathID: "none", modifiers: RunModifiers())
    }

    func battle(_ items: [ItemDefinition], _ placements: [PlacedItem], enemies: [EnemyDefinition],
                health: Int = 100) -> BattleReport {
        let content = TestContent.custom(items: items, enemies: enemies)
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BattleSimulator.run(backpack: pack, content: content, pathID: "none", modifiers: RunModifiers(),
                                   health: health, enemyIDs: enemies.map(\.id), round: 1)
    }

    func testEachKindScalesWithItsStat() {
        let gear = item("gear", effects: [.init(kind: .damage, amount: 1.5), .init(kind: .shield, amount: 0.5),
                                          .init(kind: .heal, amount: 0.1), .init(kind: .burn, amount: 3)])
        let a = analyze([gear], [placed(1, gear, at: Cell(0, 0))]) { $0.qi = 20; $0.defense = 6; $0.baseMaxHealth = 150 }
        XCTAssertEqual(a.item(1)?.effects.map(\.amount), [30, 3, 15, 3], "Qi, Defense, max health, flat burn")
    }

    func testHealUsesMaxHealthAfterItemBonuses() {
        let pendant = item("pendant", type: .charm, trigger: .passive, bonuses: [Bonus(stat: .maxHealth, amount: 50)])
        let pill = item("pill", type: .pill, effects: [.init(kind: .heal, amount: 0.1)])
        // The pill comes first in reading order; the pendant's health still counts.
        let a = analyze([pendant, pill], [placed(1, pill, at: Cell(0, 0)), placed(2, pendant, at: Cell(1, 0))])
        XCTAssertEqual(a.maxHealth, 150)
        XCTAssertEqual(a.item(1)?.effects.first?.amount, 15)
    }

    func testFlatBonusesAreStatMultiplesToo() {
        let stone = item("stone", type: .charm, trigger: .passive,
                         auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .damage, amount: 0.3))])
        let sword = item("sword", effects: [.init(kind: .damage, amount: 1)])
        let a = analyze([stone, sword], [placed(1, sword, at: Cell(0, 0)), placed(2, stone, at: Cell(1, 0))]) { $0.qi = 20 }
        XCTAssertEqual(a.item(1)?.effects.first?.amount, 26, "(1 + 0.3) x 20 Qi")
    }

    func testEveryNthFiringAppliesOnlyThen() {
        // 1 damage each firing, and 10 more on every 3rd: 1, 1, 11, 1, 1, 11.
        let blade = item("blade", cooldown: 1, effects: [.init(kind: .damage, amount: 0.1), .init(kind: .damage, amount: 1, every: 3)])
        let report = battle([blade], [placed(1, blade, at: Cell(0, 0))], enemies: [enemy("dummy", health: 26, attack: 0)])
        XCTAssertEqual(report.outcome, .victory)
        XCTAssertEqual(report.seconds, 6, accuracy: 0.01)
    }

    func testOnHitNeedsThisFiringsDamageToLand() {
        let blade = item("blade", effects: [.init(kind: .damage, amount: 1), .init(kind: .shield, amount: 1, condition: .onHit)])
        let ward = item("ward", type: .charm, effects: [.init(kind: .shield, amount: 1, condition: .onHit)])
        let report = battle([blade, ward], [placed(1, blade, at: Cell(0, 0)), placed(2, ward, at: Cell(1, 0))],
                            enemies: [enemy("dummy", health: 1000, attack: 0)])
        let fired = report.events.compactMap { e -> (Int, [BattleAmount])? in
            if case .itemFired(let id) = e.kind { return (id, e.amounts ?? []) } else { return nil }
        }
        XCTAssertTrue(fired.first { $0.0 == 1 }!.1.contains { $0.kind == .shield && $0.amount == 10 }, "the blade hit, so it shields")
        XCTAssertFalse(fired.first { $0.0 == 2 }!.1.contains { $0.kind == .shield }, "a shield with no damage never hits")
    }

    func testBelowHalfHealthAppliesOnlyUnderHalf() {
        // 1 damage a second, plus 10 while under half health: at 49 of 100 the 55-health dummy
        // falls in 5 s; at 50 it is not below half and takes far longer.
        let blade = item("blade", effects: [.init(kind: .damage, amount: 0.1), .init(kind: .damage, amount: 1, condition: .belowHalf)])
        let hurt = battle([blade], [placed(1, blade, at: Cell(0, 0))], enemies: [enemy("dummy", health: 55, attack: 0)], health: 49)
        let healthy = battle([blade], [placed(1, blade, at: Cell(0, 0))], enemies: [enemy("dummy", health: 55, attack: 0)], health: 50)
        XCTAssertEqual(hurt.seconds, 5, accuracy: 0.01)
        XCTAssertGreaterThan(healthy.seconds, 20)
    }

    /// Numbers as raised for M32's bigger shapes (GDD 14w).
    func testItemTextShowsTheWorkedNumberAndTheMultiple() {
        let content = TestContent.library
        let honed = Describe.rules(for: content.item("honed_jian")!, content: content)
        XCTAssertEqual(honed.first, "Every 1.9s: 13 damage (1.25x Qi).")
        let twin = Describe.rules(for: content.item("twin_dragon_jian")!, content: content)
        XCTAssertTrue(twin.contains("Every 3rd firing: 18 damage (1.75x Qi)."), "\(twin)")
        let sword = Describe.rules(for: content.item("heaven_splitting_sword")!, content: content)
        XCTAssertTrue(sword.contains("On hit: fire adjacent Weapon Items."), "\(sword)")
        XCTAssertTrue(sword.contains("Weapon Items in the same row get +2 damage (0.2x Qi)."), "\(sword)")
        let ward = Describe.rules(for: content.item("jade_ward_blade")!, content: content)
        XCTAssertTrue(ward.contains("Below half health: 9 shield (0.85x Defense)."), "\(ward)")
    }

    /// M31's Evolved Items for the other Paths read the same way.
    func testOtherPathEvolvedItemsDescribeTheirConditions() {
        let content = TestContent.library
        let cauldron = Describe.rules(for: content.item("heaven_fire_cauldron")!, content: content)
        XCTAssertTrue(cauldron.contains("Every 2nd firing: fire adjacent Pill Items."), "\(cauldron)")
        let starfall = Describe.rules(for: content.item("starfall_scripture")!, content: content)
        XCTAssertTrue(starfall.contains("Every 3rd firing: fire adjacent Scroll Items."), "\(starfall)")
        let qilin = Describe.rules(for: content.item("guardian_qilin")!, content: content)
        XCTAssertTrue(qilin.contains("On hit: 7 shield (0.65x Defense)."), "\(qilin)")
    }

    func testValidationCatchesUnconvertedFlatNumbersAndBadEvery() {
        let flat = item("flat", effects: [.init(kind: .damage, amount: 46)])
        let never = item("never", effects: [.init(kind: .damage, amount: 1, every: 1)])
        let problems = TestContent.custom(items: [flat, never]).validate()
        XCTAssertTrue(problems.contains("flat: damage is a multiple of a stat, at most 8.0"), "\(problems)")
        XCTAssertTrue(problems.contains("never: every needs 2 or more"))
    }
}
