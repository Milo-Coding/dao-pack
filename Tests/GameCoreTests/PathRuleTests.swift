import XCTest
@testable import GameCore

/// A Path's grid rule acts on its boosted Type, and only BuildAnalysis works it out (GDD 14x,
/// ADR 0010).
final class PathRuleTests: XCTestCase {
    /// The real content with the given Items, and the Path's boosted Type changed.
    func content(_ items: [ItemDefinition], path id: String, boosting type: ItemType) -> ContentLibrary {
        let base = TestContent.custom(items: items)
        let paths = base.paths.map { p -> PathDefinition in
            var p = p
            if p.id == id { p.boostedType = type }
            return p
        }
        return ContentLibrary(items: base.items, enemies: base.enemies, regions: base.regions, boons: base.boons,
                              paths: paths, cosmetics: base.cosmetics, recipes: base.recipes, patterns: base.patterns,
                              encounters: base.encounters, cultivators: base.cultivators, balance: base.balance)
    }

    func analysis(_ content: ContentLibrary, _ placements: [PlacedItem], path: String) -> BuildAnalysis {
        var pack = open()
        for p in placements { try! pack.place(p) }
        return BuildAnalysis(backpack: pack, content: content, pathID: path, modifiers: RunModifiers())
    }

    func testAlchemyChainsWhicheverTypeItBoosts() {
        let pill = item("pill", type: .pill), charm = item("charm", type: .charm)
        let placements = [placed(1, pill, at: Cell(0, 0)), placed(2, pill, at: Cell(1, 0)),
                          placed(3, charm, at: Cell(0, 2)), placed(4, charm, at: Cell(1, 2))]
        let real = analysis(TestContent.custom(items: [pill, charm]), placements, path: "alchemy")
        XCTAssertEqual(real.ruleType, .pill)
        XCTAssertEqual(Set(real.pillChains.keys.map { real.items[$0].placed.id }), [1, 2])

        let charms = analysis(content([pill, charm], path: "alchemy", boosting: .charm), placements, path: "alchemy")
        XCTAssertEqual(Set(charms.pillChains.keys.map { charms.items[$0].placed.id }), [3, 4])
    }

    func testMageRangeGoesToWhicheverTypeItBoosts() {
        let scroll = item("scroll", type: .scroll), charm = item("charm", type: .charm)
        let placements = [placed(1, scroll, at: Cell(0, 0)), placed(2, charm, at: Cell(3, 0))]
        let real = analysis(TestContent.custom(items: [scroll, charm]), placements, path: "mage")
        XCTAssertGreaterThan(real.item(1)!.range, 1)
        XCTAssertEqual(real.item(2)!.range, 1)
        let charms = analysis(content([scroll, charm], path: "mage", boosting: .charm), placements, path: "mage")
        XCTAssertEqual(charms.item(1)!.range, 1)
        XCTAssertGreaterThan(charms.item(2)!.range, 1)
    }

    func testSwordLinesSingleOutNoType() {
        let a = analysis(TestContent.library, [], path: "sword")
        XCTAssertNil(a.ruleType)
        XCTAssertTrue(a.pillChains.isEmpty)
    }

    func testGridPartnersOfALineGoBothWays() {
        let blade = item("blade")
        let a = analysis(TestContent.custom(items: [blade]),
                         [placed(1, blade, at: Cell(0, 0)), placed(2, blade, at: Cell(1, 0)), placed(3, blade, at: Cell(4, 4))],
                         path: "sword")
        let partners = a.gridPartners(of: 1)
        XCTAssertEqual(partners.outgoing, [2])
        XCTAssertEqual(partners.incoming, [2])
        XCTAssertTrue(partners.byAdjacency)
    }
}
