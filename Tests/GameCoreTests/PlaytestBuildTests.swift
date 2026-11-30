import XCTest
@testable import GameCore

/// The M17 playtest (GDD 14n): a Mage Backpack frozen at Round 6, about five Steam Burst
/// Scrolls and some Echo Scrolls, reached Round 26. A frozen build should fall in Region 2 or 3.
final class PlaytestBuildTests: XCTestCase {
    let content = TestContent.library

    /// The playtest build on the Round 6 grid (the 4 by 3 start plus the 4 bought cells above it).
    /// Steam Burst Scroll is 1 by 2 since M32, so the five of them fill a 4 by 4 block.
    var backpack: Backpack {
        var pack = Backpack(columns: content.balance.backpackColumns, rows: content.balance.backpackRows,
                            unlocked: Set(content.balance.startingCells + (1...4).map { Cell($0, 1) }))
        var id = 1
        func put(_ itemID: String, _ c: Int, _ r: Int) {
            let def = content.item(itemID)!
            try! pack.place(PlacedItem(id: id, itemID: itemID, footprint: def.footprint, origin: Cell(c, r)))
            id += 1
        }
        // Echo Scrolls in the second column, Steam Bursts around them.
        put("steam_burst_scroll", 1, 1); put("echo_scroll", 2, 1); put("steam_burst_scroll", 3, 1); put("steam_burst_scroll", 4, 1)
        put("echo_scroll", 2, 2)
        put("steam_burst_scroll", 1, 3); put("arcane_focus", 2, 3); put("steam_burst_scroll", 3, 3); put("spirit_ink_scroll", 4, 3)
        put("fireball_scroll", 2, 4)
        return pack
    }

    /// The first Round from 7 on whose first fight the frozen build loses, at the health a
    /// win heal would leave it.
    func firstLoss(upTo last: Int = 40) -> Int? {
        let run = Run(content: content, seed: 1, pathID: "mage")
        let regions = run.regionIDs
        for round in 7...last {
            guard let group = content.enemyGroups(round: round, regionIDs: regions).first, !group.isEmpty else { continue }
            let report = BattleSimulator.run(backpack: backpack, content: content, pathID: "mage", modifiers: run.modifiers,
                                             health: run.maxHealth, enemyIDs: group, round: round, seed: UInt64(round))
            if report.outcome == .defeat { return round }
        }
        return nil
    }

    func testTheFrozenPlaytestBuildFallsBeforeEndless() throws {
        let round = try XCTUnwrap(firstLoss(), "the build should not clear every Round to 40")
        print("Playtest build first loses at Round \(round)")
        XCTAssertLessThanOrEqual(round, 18, "a build frozen at Round 6 should fall by the end of Region 3 (GDD 14n)")
    }
}
