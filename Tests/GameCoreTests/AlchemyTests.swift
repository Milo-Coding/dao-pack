import XCTest
@testable import GameCore

/// The Alchemy Path's grid rule: Clusters and Pill chain reactions (GDD sections 6 and 14d).
final class AlchemyTests: XCTestCase {
    func analysis(_ items: [ItemDefinition], _ placements: [PlacedItem], path: String) -> BuildAnalysis {
        let content = TestContent.custom(items: items)
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BuildAnalysis(backpack: pack, content: content, pathID: path, modifiers: RunModifiers())
    }

    func battle(_ items: [ItemDefinition], _ placements: [PlacedItem], path: String = "alchemy",
                seconds: Double = 3) -> BattleReport {
        let dummy = enemy("dummy", health: 100_000, attack: 0)
        let content = TestContent.custom(items: items, enemies: [dummy]) { $0.maxBattleSeconds = Int(seconds) }
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BattleSimulator.run(backpack: pack, content: content, pathID: path, modifiers: RunModifiers(),
                                   health: 100, enemyIDs: ["dummy"], round: 1)
    }

    func fires(_ report: BattleReport, _ id: Int) -> Int {
        report.events.filter { if case .itemFired(let i) = $0.kind { return i == id } else { return false } }.count
    }

    // MARK: Clusters

    func testClusterNeedsOneTagSharedByEveryMember() {
        // Fire Weapon - Fire Charm - Water Charm - Water Weapon in a row. A Line would chain all
        // four; Clusters only join Items that all share one tag, so the largest is 2.
        let fireWeapon = item("fw", element: .fire, type: .weapon)
        let fireCharm = item("fc", element: .fire, type: .charm)
        let waterCharm = item("wc", element: .water, type: .charm)
        let waterWeapon = item("ww", element: .water, type: .weapon)
        let a = analysis([fireWeapon, fireCharm, waterCharm, waterWeapon],
                         [placed(1, fireWeapon, at: Cell(0, 0)), placed(2, fireCharm, at: Cell(1, 0)),
                          placed(3, waterCharm, at: Cell(2, 0)), placed(4, waterWeapon, at: Cell(3, 0))], path: "alchemy")
        XCTAssertEqual([1, 2, 3, 4].map { a.item($0)!.clusterSize }, [1, 1, 1, 1])
        XCTAssertEqual(a.item(1)!.lineLength, 0, "no Lines on the Alchemy Path")
    }

    func testClusterGrowsInAnyShapeAndAddsPowerPerMember() {
        let pill = item("p", element: .earth, type: .pill)
        // An L of four Pills.
        let a = analysis([pill], [placed(1, pill, at: Cell(0, 0)), placed(2, pill, at: Cell(0, 1)),
                                  placed(3, pill, at: Cell(0, 2)), placed(4, pill, at: Cell(1, 2))], path: "alchemy")
        let percent = TestContent.library.balance.clusterPercent
        for id in 1...4 {
            XCTAssertEqual(a.item(id)!.clusterSize, 3)
            XCTAssertEqual(a.item(id)!.powerPercent, 3 * percent, accuracy: 0.001)
        }
    }

    func testDiagonalItemsAreNotInACluster() {
        let pill = item("p", type: .pill)
        let a = analysis([pill], [placed(1, pill, at: Cell(0, 0)), placed(2, pill, at: Cell(1, 1))], path: "alchemy")
        XCTAssertEqual(a.item(1)!.clusterSize, 0)
    }

    func testNoClustersOnTheSwordPath() {
        let pill = item("p", type: .pill)
        let a = analysis([pill], [placed(1, pill, at: Cell(0, 0)), placed(2, pill, at: Cell(0, 1))], path: "sword")
        XCTAssertEqual(a.item(1)!.clusterSize, 0)
    }

    // MARK: Chain reactions

    func testFiringPillSetsOffConnectedPills() {
        let fast = item("fast", type: .pill, cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
        let slow = item("slow", type: .pill, cooldown: 10.0, effects: [.init(kind: .damage, amount: 0.1)])
        let placements = [placed(1, fast, at: Cell(0, 0)), placed(2, slow, at: Cell(1, 0)), placed(3, slow, at: Cell(2, 0))]
        let alchemy = battle([fast, slow], placements)
        XCTAssertEqual(fires(alchemy, 1), 3)
        XCTAssertEqual(fires(alchemy, 2), 1, "echoes when the fast Pill fires, then waits for its 10s cooldown")
        XCTAssertEqual(fires(alchemy, 3), 1, "the chain spreads through Pill 2 to Pill 3")
        let sword = battle([fast, slow], placements, path: "sword")
        XCTAssertEqual(fires(sword, 2), 0)
    }

    func testChainStopsAtNonPillsAndDoesNotRepeat() {
        let fast = item("fast", type: .pill, cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
        let slow = item("slow", type: .pill, cooldown: 10.0, effects: [.init(kind: .damage, amount: 0.1)])
        let charm = item("charm", type: .charm, cooldown: 10.0, effects: [.init(kind: .damage, amount: 0.1)])
        // Pill 1, a charm, then Pill 3: the charm breaks the chain.
        let report = battle([fast, slow, charm], [placed(1, fast, at: Cell(0, 0)), placed(2, charm, at: Cell(1, 0)),
                                                   placed(3, slow, at: Cell(2, 0))])
        XCTAssertEqual(fires(report, 2), 0)
        XCTAssertEqual(fires(report, 3), 0)
        // Two fast Pills side by side: each fires on its own timer and echoes when the other
        // fires, at most once per its own cooldown.
        let pair = battle([fast], [placed(1, fast, at: Cell(0, 0)), placed(2, fast, at: Cell(1, 0))])
        XCTAssertEqual(fires(pair, 1), 6)
        XCTAssertEqual(fires(pair, 2), 6)
    }

    func testAPillEchoesAtMostOncePerItsCooldown() {
        // Four fast Pills around a slow one: the slow Pill echoes once, then waits 10 seconds.
        let fast = item("fast", type: .pill, cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.1)])
        let slow = item("slow", type: .pill, cooldown: 10.0, effects: [.init(kind: .damage, amount: 0.1)])
        let report = battle([fast, slow], [placed(1, fast, at: Cell(1, 0)), placed(2, fast, at: Cell(0, 1)),
                                           placed(3, slow, at: Cell(1, 1)), placed(4, fast, at: Cell(2, 1)),
                                           placed(5, fast, at: Cell(1, 2))])
        XCTAssertEqual(fires(report, 3), 1)
    }

    func testEchoesFireAtReducedPower() {
        let fast = item("fast", type: .pill, cooldown: 1.0, effects: [.init(kind: .damage, amount: 1)])
        let slow = item("slow", type: .pill, cooldown: 10.0, effects: [.init(kind: .damage, amount: 10)])
        let report = battle([fast, slow], [placed(1, fast, at: Cell(0, 0)), placed(2, slow, at: Cell(1, 0))])
        let balance = TestContent.library.balance
        // The two Pills are also a Cluster of 2, so the slow Pill's hit includes one Cluster bonus.
        let hit = Int((100 * (1 + balance.clusterPercent / 100)).rounded())
        let echoed = Int((Double(hit) * balance.chainEchoPercent / 100).rounded())
        XCTAssertEqual(report.contributions[2]?.damage, echoed, "one echo per 10s cooldown, no own firing yet")
    }

    func testBattleStartPillsFireOnceAtFullPowerAndSetOffTheChain() {
        let opener = item("opener", type: .pill, trigger: .battleStart, effects: [.init(kind: .shield, amount: 0.5)], consumable: true)
        let slow = item("slow", type: .pill, cooldown: 10.0, effects: [.init(kind: .damage, amount: 0.1)])
        let report = battle([opener, slow], [placed(1, opener, at: Cell(0, 0)), placed(2, opener, at: Cell(1, 0)),
                                             placed(3, slow, at: Cell(2, 0))])
        XCTAssertEqual(fires(report, 1), 1)
        XCTAssertEqual(fires(report, 2), 1, "battle-start Pills never echo")
        XCTAssertEqual(fires(report, 3), 1, "echoes once, then waits for its cooldown")
        XCTAssertEqual(Set(report.consumed), [1, 2])
    }

    // MARK: Meta and Runs

    func testAlchemyItemsCannotBeUnlockedBeforeThePath() throws {
        let content = TestContent.library
        var meta = MetaProgress()
        meta.insight = 1000
        XCTAssertThrowsError(try meta.unlock("venom_pill", content: content)) { XCTAssertEqual($0 as? MetaError, .pathLocked) }
        meta.bossesDefeated = content.path("alchemy")!.unlockAfterBosses
        try meta.unlock("venom_pill", content: content)
        XCTAssertTrue(meta.unlockedItemIDs.contains("venom_pill"))
    }

    func testAlchemyShopOffersAlchemyAndNeutralItemsOnly() throws {
        let content = TestContent.library
        var r = Run(content: content, seed: 3, pathID: "alchemy")
        var s = r.state
        s.spiritStones = 10_000
        r = Run(content: content, state: s)
        for _ in 0..<40 {
            for offer in r.state.shop.compactMap({ $0 }) {
                let paths = content.item(offer.itemID)!.paths
                XCTAssertTrue(paths == nil || paths!.contains("alchemy"), offer.itemID)
            }
            try r.reroll()
        }
    }

    /// The first Region only: the full-Run determinism test is in ContentTests.
    func testAlchemyRunIsDeterministic() {
        let content = TestContent.library
        let a = AutoPlayer.play(content: content, seed: 11, pathID: "alchemy", throughRound: 6)
        let b = AutoPlayer.play(content: content, seed: 11, pathID: "alchemy", throughRound: 6)
        XCTAssertTrue(a.state.round > 6 || a.isOver, "the first Region is played")
        XCTAssertEqual(a.state, b.state)
    }
}
