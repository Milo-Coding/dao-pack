import XCTest
@testable import GameCore

/// The Mage Sect's grid rule: Scroll range and the head start from the top-left corner
/// (GDD sections 6 and 14e).
final class MageTests: XCTestCase {
    let balance = TestContent.library.balance

    func analysis(_ items: [ItemDefinition], _ placements: [PlacedItem], path: String = "mage",
                  backpack: Backpack = open(), modifiers: RunModifiers = RunModifiers()) -> BuildAnalysis {
        // Range is pinned to 2 so these tests check the geometry, not the tuned number.
        let content = TestContent.custom(items: items) { $0.scrollRange = 2 }
        var pack = backpack
        for p in placements { try! pack.place(p) }
        return BuildAnalysis(backpack: pack, content: content, pathID: path, modifiers: modifiers)
    }

    let booster = item("booster", type: .scroll, trigger: .passive,
                       auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .power, amount: 50))])
    let blade = item("blade", type: .weapon, cooldown: 10)

    // MARK: Range

    func testScrollAurasReachTwoCellsOnTheMagePath() {
        // Scroll at column 0; blades 2 and 3 cells away along the row.
        let placements = [placed(1, booster, at: Cell(0, 0)), placed(2, blade, at: Cell(2, 0)), placed(3, blade, at: Cell(3, 0))]
        let mage = analysis([booster, blade], placements)
        XCTAssertEqual(mage.item(2)!.powerPercent, 50)
        XCTAssertEqual(mage.item(3)!.powerPercent, 0, "3 cells away is out of range")
        XCTAssertEqual(mage.item(1)!.range, 2)
        XCTAssertEqual(mage.reach[1], [2])
        let other = analysis([booster, blade], placements, path: "none")
        XCTAssertEqual(other.item(2)!.powerPercent, 0, "plain adjacency on other Sects")
    }

    func testRangeIsCountedInStepsNotDiagonals() {
        let placements = [placed(1, booster, at: Cell(0, 0)), placed(2, blade, at: Cell(1, 1)), placed(3, blade, at: Cell(2, 1))]
        let a = analysis([booster, blade], placements)
        XCTAssertEqual(a.item(2)!.powerPercent, 50, "one across and one down is 2 steps")
        XCTAssertEqual(a.item(3)!.powerPercent, 0, "3 steps")
    }

    func testOnlyScrollsGainRange() {
        let charm = item("charm", type: .charm, trigger: .passive,
                         auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .power, amount: 50))])
        let a = analysis([charm, blade], [placed(1, charm, at: Cell(0, 0)), placed(2, blade, at: Cell(2, 0))])
        XCTAssertEqual(a.item(2)!.powerPercent, 0)
    }

    func testFarSightBoonAddsRange() {
        var mods = RunModifiers()
        mods.scrollRangeBonus = 1
        let a = analysis([booster, blade], [placed(1, booster, at: Cell(0, 0)), placed(3, blade, at: Cell(3, 0))], modifiers: mods)
        XCTAssertEqual(a.item(3)!.powerPercent, 50)
    }

    func testAScrollThatFiresItemsKeepsPlainAdjacency() {
        let caller = item("caller", type: .scroll, cooldown: 1.0, effects: [.init(kind: .triggerAdjacent, tag: .type(.weapon))])
        let slow = item("slow", element: .earth, type: .weapon, cooldown: 100, effects: [.init(kind: .damage, amount: 0.1)])
        let dummy = enemy("dummy", health: 100_000, attack: 0)
        let content = TestContent.custom(items: [caller, slow], enemies: [dummy]) { $0.maxBattleSeconds = 3 }
        var pack = open()
        // The caller sits far from the corner so neither Item gets a head start worth noting.
        try! pack.place(placed(1, caller, at: Cell(4, 5)))
        try! pack.place(placed(2, slow, at: Cell(2, 5)))
        let report = BattleSimulator.run(backpack: pack, content: content, pathID: "mage", modifiers: RunModifiers(),
                                         health: 100, enemyIDs: ["dummy"], round: 1)
        let fired = report.events.filter { if case .itemFired(2) = $0.kind { return true } else { return false } }
        XCTAssertEqual(fired.count, 0, "2 cells away is out of reach: firing Items ignores Range (GDD 14n)")
        try! pack.remove(2)
        try! pack.place(placed(2, slow, at: Cell(3, 5)))
        let near = BattleSimulator.run(backpack: pack, content: content, pathID: "mage", modifiers: RunModifiers(),
                                       health: 100, enemyIDs: ["dummy"], round: 1)
        let nearFired = near.events.filter { if case .itemFired(2) = $0.kind { return true } else { return false } }
        XCTAssertEqual(nearFired.count, 3, "set off by the Scroll every second when adjacent")
        XCTAssertEqual(analysis([caller, slow], [placed(1, caller, at: Cell(0, 0))]).item(1)!.range, 1)
    }

    func testTheItemThatFiresAnotherIsCreditedWithItsDamage() {
        let caller = item("caller", type: .scroll, cooldown: 1.0, effects: [.init(kind: .triggerAdjacent, tag: .type(.weapon))])
        let slow = item("slow", element: .earth, type: .weapon, cooldown: 100, effects: [.init(kind: .damage, amount: 0.5)])
        let dummy = enemy("dummy", health: 100_000, attack: 0)
        let content = TestContent.custom(items: [caller, slow], enemies: [dummy]) { $0.maxBattleSeconds = 3 }
        var pack = open()
        try! pack.place(placed(1, caller, at: Cell(4, 5)))
        try! pack.place(placed(2, slow, at: Cell(3, 5)))
        let report = BattleSimulator.run(backpack: pack, content: content, pathID: "mage", modifiers: RunModifiers(),
                                         health: 100, enemyIDs: ["dummy"], round: 1)
        XCTAssertEqual(report.contributions[1]?.damage, 15, "three firings set off by the caller count for the caller")
        XCTAssertEqual(report.contributions[2]?.damage ?? 0, 0, "the fired Item never fired on its own cooldown")
    }

    // MARK: Head start

    func testHeadStartFallsOffFromTheTopLeftCorner() {
        let a = analysis([blade], [placed(1, blade, at: Cell(0, 0)), placed(2, blade, at: Cell(1, 0)),
                                   placed(3, blade, at: Cell(2, 2)), placed(4, blade, at: Cell(4, 5))])
        XCTAssertEqual(a.item(1)!.headStartPercent, balance.headStartPercent)
        XCTAssertEqual(a.item(2)!.headStartPercent, balance.headStartPercent - balance.headStartFalloffPercent)
        XCTAssertEqual(a.item(3)!.headStartPercent, max(0, balance.headStartPercent - 4 * balance.headStartFalloffPercent))
        XCTAssertEqual(a.item(4)!.headStartPercent, 0)
        XCTAssertEqual(analysis([blade], [placed(1, blade, at: Cell(0, 0))], path: "sword").item(1)!.headStartPercent, 0)
    }

    func testCornerIsTheTopLeftOfTheUnlockedRegion() {
        let region = Backpack(columns: 5, rows: 6, unlocked: Set((1...3).flatMap { c in (1...4).map { Cell(c, $0) } }))
        let a = analysis([blade], [placed(1, blade, at: Cell(1, 1))], backpack: region)
        XCTAssertEqual(a.item(1)!.headStartPercent, balance.headStartPercent)
    }

    func testHeadStartMakesTheCornerItemFireFirst() {
        let quick = item("quick", type: .weapon, cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
        let dummy = enemy("dummy", health: 100_000, attack: 0)
        let content = TestContent.custom(items: [quick], enemies: [dummy]) { $0.maxBattleSeconds = 2 }
        var pack = open()
        try! pack.place(placed(1, quick, at: Cell(4, 5)))
        try! pack.place(placed(2, quick, at: Cell(0, 0)))
        let report = BattleSimulator.run(backpack: pack, content: content, pathID: "mage", modifiers: RunModifiers(),
                                         health: 100, enemyIDs: ["dummy"], round: 1)
        let first = report.events.first { if case .itemFired = $0.kind { return true } else { return false } }
        XCTAssertEqual(first?.kind, .itemFired(instanceID: 2))
        let expected = Int((10 * (1 - balance.headStartPercent / 100)).rounded())
        XCTAssertEqual(first?.tick, expected, "a 1s cooldown that starts half charged fires at 0.5s")
    }

    // MARK: Runs

    func testMageShopOffersMageAndNeutralItemsOnly() throws {
        let content = TestContent.library
        var r = Run(content: content, seed: 5, pathID: "mage")
        var s = r.state
        s.spiritStones = 10_000
        r = Run(content: content, state: s)
        for _ in 0..<40 {
            for offer in r.state.shop.compactMap({ $0 }) {
                let paths = content.item(offer.itemID)!.paths
                XCTAssertTrue(paths == nil || paths!.contains("mage"), offer.itemID)
            }
            try r.reroll()
        }
    }

    /// The first Region only: the full-Run determinism test is in ContentTests.
    func testMageRunIsDeterministic() {
        let content = TestContent.library
        let a = AutoPlayer.play(content: content, seed: 13, pathID: "mage", throughRound: 6)
        let b = AutoPlayer.play(content: content, seed: 13, pathID: "mage", throughRound: 6)
        XCTAssertTrue(a.state.round > 6 || a.isOver, "the first Region is played")
        XCTAssertEqual(a.state, b.state)
    }
}
