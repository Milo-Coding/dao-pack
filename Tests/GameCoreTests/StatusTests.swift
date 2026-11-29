import XCTest
@testable import GameCore

/// Poison, stun, chill and weaken (GDD 14p, M20).
final class StatusTests: XCTestCase {
    func battle(_ items: [ItemDefinition], _ placements: [PlacedItem], enemies: [EnemyDefinition],
                health: Int = 100, seed: UInt64 = 0) -> BattleReport {
        // Fixed rules, so the tests do not move when balance.json is tuned.
        let content = TestContent.custom(items: items, enemies: enemies) { $0.statuses = .standard }
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BattleSimulator.run(backpack: pack, content: content, pathID: "none", modifiers: RunModifiers(),
                                   health: health, enemyIDs: enemies.map(\.id), round: 1, seed: seed)
    }

    /// Ticks at which enemy `index` attacked.
    func attackTicks(_ report: BattleReport, enemy index: Int = 0) -> [Int] {
        report.events.compactMap { e in
            if case .enemyActed(index, .attack, _) = e.kind { return e.tick } else { return nil }
        }
    }

    func testPoisonNeverFadesAndGoesThroughShieldAndArmor() {
        // 4 poison stacks deal 50% of 4 = 2 damage every second, for good.
        let fang = item("fang", cooldown: 100, effects: [.init(kind: .poison, amount: 4)])
        let starter = item("starter", trigger: .battleStart, effects: [.init(kind: .poison, amount: 4)])
        let wall = enemy("wall", health: 1000, attack: 0, armor: 5, extra: [.init(kind: .shield, amount: 50, cooldown: 0.1)])
        let report = battle([fang, starter], [placed(1, starter, at: Cell(0, 0))], enemies: [wall])
        let at = { (t: Int) in report.events.last { $0.tick <= t }!.enemyHealth[0] }
        XCTAssertEqual(at(10), 998)
        XCTAssertEqual(at(50), 990, "still 2 a second after 5 seconds: poison does not fade")
        XCTAssertEqual(report.events.last { $0.tick <= 50 }!.enemyStatus(.poison, 0), 4)
        let amounts: [BattleAmount] = report.events.flatMap { $0.amounts ?? [] }
        let poisonDealt: Int = amounts.filter { $0.kind == .poison }.map(\.amount).reduce(0, +)
        XCTAssertEqual(report.contributions[1]?.damage, poisonDealt)
    }

    func testOddPoisonCarriesOver() {
        // 3 stacks at 50% is 1.5 a second: 1, then 2, then 1...
        let starter = item("starter", trigger: .battleStart, effects: [.init(kind: .poison, amount: 3)])
        let report = battle([starter], [placed(1, starter, at: Cell(0, 0))], enemies: [enemy("dummy", health: 1000, attack: 0)])
        let at = { (t: Int) in report.events.last { $0.tick <= t }!.enemyHealth[0] }
        XCTAssertEqual(at(10), 999)
        XCTAssertEqual(at(20), 997)
        XCTAssertEqual(at(40), 994)
    }

    func testStunPausesEnemyThenGrantsImmunity() {
        // A 1 s stun at the start: the enemy's 1 s attack slips from tick 10 to tick 20.
        let bell = item("bell", trigger: .battleStart, effects: [.init(kind: .stun, amount: 10)])
        let report = battle([bell], [placed(1, bell, at: Cell(0, 0))], enemies: [enemy("hitter", health: 1000, attack: 1, cooldown: 1)])
        XCTAssertEqual(attackTicks(report).prefix(2), [20, 30])
    }

    func testStunCannotChainWhileImmune() {
        // A stun every 0.1 s would lock the enemy forever; immunity lets it act.
        let spam = item("spam", cooldown: 0.1, effects: [.init(kind: .stun, amount: 10)])
        let report = battle([spam], [placed(1, spam, at: Cell(0, 0))], enemies: [enemy("hitter", health: 1000, attack: 1, cooldown: 1)])
        XCTAssertFalse(attackTicks(report).isEmpty)
    }

    func testChillSlowsEnemyCooldowns() {
        // 5 chill at 8% a stack slows by 40% (60 a tick), and 4 stacks after a second (68 a
        // tick): 600 + 6 x 68 fills the 1 s cooldown at tick 16.
        let lotus = item("lotus", trigger: .battleStart, effects: [.init(kind: .chill, amount: 5)])
        let plain = battle([], [], enemies: [enemy("hitter", health: 1000, attack: 1, cooldown: 1)])
        let chilled = battle([lotus], [placed(1, lotus, at: Cell(0, 0))], enemies: [enemy("hitter", health: 1000, attack: 1, cooldown: 1)])
        XCTAssertEqual(attackTicks(plain).first, 10)
        XCTAssertEqual(attackTicks(chilled).first, 16)
    }

    func testWeakenLowersEnemyDamageAndCountsAsPrevented() {
        // 5 weaken is 40% less: a 10 hit becomes 6, and the 4 counts as prevented.
        let mud = item("mud", trigger: .battleStart, effects: [.init(kind: .weaken, amount: 5)])
        let report = battle([mud], [placed(1, mud, at: Cell(0, 0))], enemies: [enemy("hitter", health: 1000, attack: 10, cooldown: 0.5)])
        let first = report.events.first { if case .enemyActed(0, .attack, _) = $0.kind { return true } else { return false } }!
        if case .enemyActed(_, _, let amount) = first.kind { XCTAssertEqual(amount, 6) }
        XCTAssertGreaterThan(report.contributions[1]?.prevented ?? 0, 0)
    }

    func testEnemyPoisonHurtsTheCultivatorThroughShields() {
        let shell = item("shell", type: .charm, trigger: .battleStart, effects: [.init(kind: .shield, amount: 50)])
        let imp = enemy("imp", health: 1000, attack: 0, cooldown: 100, extra: [.init(kind: .poison, amount: 4, cooldown: 1)])
        let report = battle([shell], [placed(1, shell, at: Cell(0, 0))], enemies: [imp])
        XCTAssertLessThan(report.endHealth, 100)
        XCTAssertGreaterThan(report.events.last!.cultivatorStatus(.poison), 0)
    }

    func testEnemyStunPausesOnlyOneItem() {
        let a = item("a", cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
        let golem = enemy("golem", health: 1000, attack: 0, cooldown: 100, extra: [.init(kind: .stun, amount: 30, cooldown: 0.5)])
        let report = battle([a], [placed(1, a, at: Cell(0, 0)), placed(2, a, at: Cell(2, 0)), placed(3, a, at: Cell(4, 0))],
                            enemies: [golem])
        for e in report.events {
            XCTAssertLessThanOrEqual(e.stunnedItems?.count ?? 0, 1, "only one Item stunned at once")
        }
        XCTAssertTrue(report.events.contains { !($0.stunnedItems ?? []).isEmpty })
    }

    func testEnemyChillSlowsTheCultivatorsItems() {
        let a = item("a", cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
        let wisp = enemy("wisp", health: 1000, attack: 0, cooldown: 100, extra: [.init(kind: .chill, amount: 6, cooldown: 0.1)])
        let report = battle([a], [placed(1, a, at: Cell(0, 0))], enemies: [wisp])
        let fired = report.events.filter { if case .itemFired = $0.kind { return true } else { return false } }
        XCTAssertGreaterThan(fired.first!.tick, 10)
    }

    func testStatusBattlesAreDeterministic() {
        let a = item("a", cooldown: 0.7, effects: [.init(kind: .damage, amount: 0.2), .init(kind: .chill, amount: 1)])
        let golem = enemy("golem", health: 300, attack: 3, cooldown: 1, extra: [.init(kind: .stun, amount: 10, cooldown: 2), .init(kind: .poison, amount: 1, cooldown: 3)])
        let pack = [placed(1, a, at: Cell(0, 0)), placed(2, a, at: Cell(2, 0)), placed(3, a, at: Cell(4, 0))]
        XCTAssertEqual(battle([a], pack, enemies: [golem], seed: 7), battle([a], pack, enemies: [golem], seed: 7))
    }
}
