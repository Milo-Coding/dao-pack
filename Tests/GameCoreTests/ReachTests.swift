import XCTest
@testable import GameCore

/// The selection highlight: what a selected Item's rules touch (GDD 11 and 14i).
final class ReachTests: XCTestCase {
    func reach(_ id: Int, _ items: [ItemDefinition], _ placements: [PlacedItem], path: String = "none") -> SelectionReach {
        let content = TestContent.custom(items: items)
        var pack = open()
        for p in placements { try! pack.placeFreely(p) }
        let analysis = BuildAnalysis(backpack: pack, content: content, pathID: path, modifiers: RunModifiers())
        return SelectionReach(selected: id, backpack: pack, analysis: analysis, content: content, pathID: path)
    }

    let whetstone = item("whetstone", element: .earth, type: .charm, trigger: .passive,
                         auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .damage, amount: 0.2))])
    let sword = item("sword", element: .lightning)
    let charm = item("charm", element: .lightning, type: .charm)

    func testAuraIsOutgoingForItsSourceAndIncomingForItsTarget() {
        let placements = [placed(1, whetstone, at: Cell(1, 1)), placed(2, sword, at: Cell(2, 1)),
                          placed(3, charm, at: Cell(0, 1)), placed(4, sword, at: Cell(4, 4))]
        let fromStone = reach(1, [whetstone, sword, charm], placements)
        XCTAssertEqual(fromStone.outgoing, [2], "only the adjacent Weapon")
        XCTAssertTrue(fromStone.incoming.isEmpty)
        XCTAssertEqual(fromStone.emptyCells, [Cell(1, 0), Cell(1, 2)], "free neighbors where a Weapon could go")

        let toSword = reach(2, [whetstone, sword, charm], placements)
        XCTAssertEqual(toSword.incoming, [1])
        XCTAssertTrue(toSword.emptyCells.isEmpty, "a plain Item with no rules reaches nothing")
    }

    func testSynergyPartnersAreIncomingAndRowsLightEmptyCells() {
        let jian = item("jian", synergies: [Synergy(relation: .sameRow, tag: .type(.weapon), bonus: Bonus(stat: .damage, amount: 0.2), perMatch: true)])
        let r = reach(1, [jian, sword], [placed(1, jian, at: Cell(0, 0)), placed(2, sword, at: Cell(3, 0)), placed(3, sword, at: Cell(0, 3))])
        XCTAssertEqual(r.incoming, [2])
        XCTAssertEqual(r.emptyCells, [Cell(1, 0), Cell(2, 0), Cell(4, 0)])
    }

    func testCounteringNeighborsAreListed() {
        // Fire counters Metal.
        let fire = item("fire", element: .fire)
        let r = reach(1, [sword, fire, item("metal")], [placed(1, item("metal"), at: Cell(1, 1)), placed(2, fire, at: Cell(2, 1)),
                                                        placed(3, fire, at: Cell(4, 4))])
        XCTAssertEqual(r.countering, [2])
    }

    func testSwordLinePartnersAreBothWays() {
        let a = item("a"), b = item("b", element: .metal, type: .charm), c = item("c", element: .fire, type: .charm)
        // a and b share Metal; b and c share Charm; so a-b-c is one row Line. A lone Item is not in it.
        let r = reach(1, [a, b, c], [placed(1, a, at: Cell(0, 0)), placed(2, b, at: Cell(1, 0)), placed(3, c, at: Cell(2, 0)),
                                     placed(4, a, at: Cell(0, 4))], path: "sword")
        XCTAssertEqual(r.outgoing, [2, 3])
        XCTAssertEqual(r.incoming, [2, 3])
    }

    func testAlchemyClusterPartners() {
        let pill = item("pill", element: .wood, type: .pill)
        let r = reach(1, [pill], [placed(1, pill, at: Cell(0, 0)), placed(2, pill, at: Cell(1, 0)), placed(3, pill, at: Cell(1, 1)),
                                  placed(4, pill, at: Cell(4, 4))], path: "alchemy")
        XCTAssertEqual(Set(r.outgoing), [2, 3])
    }

    func testMageScrollRangeLightsCellsFurtherOut() {
        let scroll = item("scroll", element: .water, type: .scroll, trigger: .passive,
                          auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .damage, amount: 0.2))])
        let r = reach(1, [scroll, sword], [placed(1, scroll, at: Cell(0, 0)), placed(2, sword, at: Cell(3, 0))], path: "mage")
        XCTAssertEqual(r.outgoing, [2], "3 steps away is in a Scroll's Range")
        XCTAssertTrue(r.emptyCells.contains(Cell(0, 3)))
        XCTAssertFalse(r.emptyCells.contains(Cell(0, 4)))
    }
}
