import XCTest
@testable import GameCore

/// GDD 14ab: every Run starts with its Sect's Issued Item in the Backpack.
final class IssuedItemTests: XCTestCase {
    let content = TestContent.shipped

    func testEveryRunStartsWithItsSectsIssuedItem() throws {
        let expected = ["sword": "rusty_jian", "alchemy": "fire_pill", "mage": "fireball_scroll", "formation": "command_flag"]
        for (sect, itemID) in expected {
            let run = Run(content: content, seed: 7, pathID: sect)
            XCTAssertEqual(run.state.backpack.items.map(\.itemID), [itemID], sect)
            let issued = try XCTUnwrap(content.path(sect)?.issuedItem)
            XCTAssertEqual(run.state.backpack.items.first?.origin, issued.origin, sect)
            XCTAssertTrue(run.state.backpack.isLegal, sect)
        }
    }

    func testTheSwordJianStandsUprightInTheLeftColumn() throws {
        let run = Run(content: content, seed: 1, pathID: "sword")
        let jian = try XCTUnwrap(run.state.backpack.items.first)
        XCTAssertEqual(jian.cells.sorted(), [Cell(1, 2), Cell(1, 3)])
    }

    func testTheIssuedItemCountsAsFound() {
        var run = Run(content: content, seed: 3, pathID: "mage")
        XCTAssertEqual(run.takeEvents(), [.found(itemID: "fireball_scroll")])
    }

    func testTheIssuedItemIsAnOrdinaryItem() throws {
        var run = Run(content: content, seed: 5, pathID: "sword")
        let jian = try XCTUnwrap(run.state.backpack.items.first)
        let stones = run.state.spiritStones
        let value = run.sellValue(of: jian.id)
        try run.sell(jian.id)
        XCTAssertTrue(run.state.backpack.items.isEmpty)
        XCTAssertEqual(run.state.spiritStones, stones + value)
    }

    func testEveryCultivatorStartsWithIt() {
        for cultivator in content.cultivators {
            let run = Run(content: content, seed: 11, pathID: cultivator.path, cultivatorID: cultivator.id)
            XCTAssertEqual(run.state.backpack.items.map(\.itemID), [content.path(cultivator.path)!.issuedItem!.itemID], cultivator.id)
        }
    }

    func testTheSameSeedGivesTheSameRunWithTheIssuedItem() throws {
        let a = AutoPlayer.play(content: content, seed: 99, throughRound: 4)
        let b = AutoPlayer.play(content: content, seed: 99, throughRound: 4)
        XCTAssertEqual(a.state.backpack, b.state.backpack)
        XCTAssertEqual(a.state.health, b.state.health)
        XCTAssertEqual(a.state.spiritStones, b.state.spiritStones)
    }

    func testValidationChecksTheIssuedItem() {
        func problems(_ issued: ExampleItem?, sect: String = "sword") -> [String] {
            let c = content
            let paths = c.paths.map { p -> PathDefinition in
                var p = p
                if p.id == sect { p.issuedItem = issued }
                return p
            }
            return ContentLibrary(items: c.items, enemies: c.enemies, regions: c.regions, boons: c.boons, paths: paths,
                                  cosmetics: c.cosmetics, recipes: c.recipes, patterns: c.patterns,
                                  encounters: c.encounters, cultivators: c.cultivators, skins: c.skins,
                                  rivals: c.rivals, balance: c.balance).validate()
        }
        XCTAssertEqual(problems(ExampleItem(itemID: "rusty_jian", origin: Cell(1, 2))), [])
        XCTAssertTrue(problems(nil).contains("sword: needs an Issued Item"))
        XCTAssertTrue(problems(ExampleItem(itemID: "nope", origin: Cell(1, 2))).contains("sword: unknown Issued Item nope"))
        XCTAssertTrue(problems(ExampleItem(itemID: "honed_jian", origin: Cell(1, 2))).contains("sword: the Issued Item must be a Base Item"))
        XCTAssertTrue(problems(ExampleItem(itemID: "fire_pill", origin: Cell(1, 2))).contains("sword: the Issued Item must be a weapon"))
        XCTAssertTrue(problems(ExampleItem(itemID: "jade_pendant", origin: Cell(1, 2))).contains("sword: the Issued Item must be a weapon"))
        XCTAssertTrue(problems(ExampleItem(itemID: "iron_skin_pill", origin: Cell(1, 2)), sect: "alchemy")
            .contains("alchemy: the Issued Item must deal damage"))
        // Rusty Jian upright from row 4 reaches row 5, outside the starting cells.
        XCTAssertTrue(problems(ExampleItem(itemID: "rusty_jian", origin: Cell(1, 4)))
            .contains("sword: the Issued Item must sit on starting cells"))
        XCTAssertEqual(problems(ExampleItem(itemID: "rusty_jian", origin: Cell(1, 4), rotation: 1)), [])
    }
}
