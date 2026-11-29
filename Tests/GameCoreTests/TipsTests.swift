import XCTest
@testable import GameCore

final class TipsTests: XCTestCase {
    func testHealerGetsBurstTip() {
        let healer = enemy("healer", attack: 3, cooldown: 2, boss: false, extra: [.init(kind: .heal, amount: 0.05, cooldown: 4)])
        XCTAssertEqual(Tips.forEnemy(healer).first, "Heals every 4 s: bring burst damage.")
    }

    func testHandWrittenTipWins() {
        var e = enemy("x", boss: false, extra: [.init(kind: .heal, amount: 0.05, cooldown: 4)])
        e.tip = "Custom."
        XCTAssertEqual(Tips.forEnemy(e).first, "Custom.")
    }

    func testBossComesFirstAndGroupsAreCounted() {
        var boss = enemy("b", attack: 3, cooldown: 2)
        boss.tip = "Boss tip."
        let wolf = enemy("w", attack: 2, cooldown: 0.8, boss: false)
        XCTAssertEqual(Tips.forEncounter([wolf, boss], limit: 3),
                       ["Boss tip.", "Attacks fast: shields and healing pay off.", "2 enemies: damage to all enemies pays off."])
    }

    func testTipsAreNotRepeated() {
        let wolf = enemy("w", attack: 2, cooldown: 0.8, boss: false)
        XCTAssertEqual(Tips.forEncounter([wolf, wolf], limit: 3).count, 2)
    }

    /// Every enemy in the content has at least one tip, and every Boss a hand-written one.
    func testEveryEnemyHasATip() {
        for e in TestContent.library.enemies {
            XCTAssertFalse(Tips.forEnemy(e).isEmpty, "\(e.id) has no tip")
            if e.boss ?? false { XCTAssertNotNil(e.tip, "\(e.id) needs a hand-written tip") }
        }
    }
}
