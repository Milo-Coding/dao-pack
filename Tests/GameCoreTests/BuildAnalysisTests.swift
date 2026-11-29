import XCTest
@testable import GameCore

final class BuildAnalysisTests: XCTestCase {
    func analyze(_ items: [ItemDefinition], _ placements: [PlacedItem], path: String = "none",
                 tweak: (inout BalanceConfig) -> Void = { _ in }) -> (BuildAnalysis, ContentLibrary) {
        let content = TestContent.custom(items: items, tweak: tweak)
        var pack = open()
        for p in placements { try! pack.place(p) }
        return (BuildAnalysis(backpack: pack, content: content, pathID: path, modifiers: RunModifiers()), content)
    }

    func testTierDoesNotMultiplyEffects() {
        // Every Item's numbers are written by hand (GDD 14k).
        var sword = item("sword", effects: [.init(kind: .damage, amount: 1)])
        sword.tier = 4
        let (a, _) = analyze([sword], [placed(1, sword, at: Cell(0, 0))])
        XCTAssertEqual(a.item(1)?.effects.first?.amount, 10)
    }

    func testPerMatchSynergyCountsEachMatch() {
        let jian = item("jian", synergies: [Synergy(relation: .sameRow, tag: .type(.weapon), bonus: Bonus(stat: .damage, amount: 0.2), perMatch: true)])
        let other = item("other")
        let (a, _) = analyze([jian, other], [placed(1, jian, at: Cell(0, 0)), placed(2, other, at: Cell(2, 0)),
                                             placed(3, other, at: Cell(4, 0)), placed(4, other, at: Cell(0, 3))])
        XCTAssertEqual(a.item(1)?.effects.first?.amount, 14, "10 + 2 per Weapon in the row (2 of them)")
    }

    func testAnyMatchSynergyAppliesOnce() {
        let dagger = item("dagger", synergies: [Synergy(relation: .adjacent, tag: .element(.metal), bonus: Bonus(stat: .speed, amount: 20), perMatch: nil)])
        let metal = item("metal")
        let (a, _) = analyze([dagger, metal], [placed(1, dagger, at: Cell(1, 1)), placed(2, metal, at: Cell(0, 1)),
                                               placed(3, metal, at: Cell(2, 1))])
        XCTAssertEqual(a.item(1)?.speedPercent, 20)
    }

    func testAuraBuffsMatchingNeighborsOnly() {
        let whetstone = item("whetstone", element: .earth, type: .charm, trigger: .passive,
                             auras: [Aura(relation: .adjacent, tag: .type(.weapon), bonus: Bonus(stat: .damage, amount: 0.2))])
        let sword = item("sword", element: .lightning)
        let charm = item("charm", element: .lightning, type: .charm)
        let (a, _) = analyze([whetstone, sword, charm], [placed(1, whetstone, at: Cell(1, 1)), placed(2, sword, at: Cell(2, 1)),
                                                         placed(3, charm, at: Cell(0, 1)), placed(4, sword, at: Cell(4, 4))])
        XCTAssertEqual(a.item(2)?.effects.first?.amount, 12)
        XCTAssertEqual(a.item(3)?.effects.first?.amount, 10)
        XCTAssertEqual(a.item(4)?.effects.first?.amount, 10)
    }

    func testSwordLinesChainItemsSharingATag() {
        let metalWeapon = item("mw")
        let fireCharm = item("fc", element: .fire, type: .charm)
        // Row 0: mw mw fc -> the two mw form a Line of 2; fc shares no tag with mw.
        let (a, _) = analyze([metalWeapon, fireCharm], [placed(1, metalWeapon, at: Cell(0, 0)), placed(2, metalWeapon, at: Cell(1, 0)),
                                                         placed(3, fireCharm, at: Cell(2, 0))], path: "sword")
        XCTAssertEqual(a.item(1)?.lineLength, 1)
        XCTAssertEqual(a.item(3)?.lineLength, 0)
        let expected = Int((10 * (1 + TestContent.library.balance.linePercent / 100)).rounded())
        XCTAssertEqual(a.item(1)?.effects.first?.amount, expected)
    }

    func testLinesNeedTheSwordPath() {
        let mw = item("mw")
        let (a, _) = analyze([mw], [placed(1, mw, at: Cell(0, 0)), placed(2, mw, at: Cell(1, 0))])
        XCTAssertEqual(a.item(1)?.lineLength, 0)
    }

    func testCounteredItemHasBonusesReduced() {
        // Water counters Fire. A Fire Item next to a Water Item gets half its synergy bonus.
        let fire = item("fire", element: .fire, synergies: [Synergy(relation: .adjacent, tag: .type(.charm), bonus: Bonus(stat: .damage, amount: 0.4), perMatch: true)])
        let water = item("water", element: .water, type: .charm, trigger: .passive)
        let (a, _) = analyze([fire, water], [placed(1, fire, at: Cell(0, 0)), placed(2, water, at: Cell(1, 0))])
        XCTAssertTrue(a.item(1)!.countered)
        XCTAssertEqual(a.item(1)?.effects.first?.amount, 12, "10 + 4 halved")
    }

    func testCounterWheel() {
        XCTAssertTrue(Element.wood.counters(.earth))
        XCTAssertTrue(Element.metal.counters(.wood))
        XCTAssertFalse(Element.earth.counters(.wood))
        XCTAssertFalse(Element.lightning.counters(.fire))
        XCTAssertFalse(Element.fire.counters(.lightning))
    }

    func testPassiveMaxHealthAndCornerBonus() {
        let pendant = item("pendant", element: .earth, type: .charm, trigger: .passive, bonuses: [Bonus(stat: .maxHealth, amount: 10)],
                           synergies: [Synergy(relation: .corner, tag: nil, bonus: Bonus(stat: .maxHealth, amount: 5), perMatch: nil)])
        let (corner, content) = analyze([pendant], [placed(1, pendant, at: Cell(0, 0))])
        XCTAssertEqual(corner.maxHealth, content.balance.baseMaxHealth + 15)
        let (middle, _) = analyze([pendant], [placed(1, pendant, at: Cell(2, 2))])
        XCTAssertEqual(middle.maxHealth, content.balance.baseMaxHealth + 10)
    }

    func testPathBoostsItsType() {
        let sword = item("sword", effects: [.init(kind: .damage, amount: 1)])
        let content = TestContent.custom(items: [sword])
        var pack = open()
        try! pack.place(placed(1, sword, at: Cell(0, 0)))
        let mods = RunModifiers(path: content.path("sword"), boons: [], balance: content.balance)
        let a = BuildAnalysis(backpack: pack, content: content, pathID: "sword", modifiers: mods)
        let power = content.typePowerPercent(content.path("sword")!)
        XCTAssertEqual(a.item(1)?.effects.first?.amount, Int((10 * (1 + power / 100)).rounded()))
    }

    func testAPathCanSetItsOwnTypePower() {
        let content = TestContent.library
        let mage = RunModifiers(path: content.path("mage"), boons: [], balance: content.balance)
        XCTAssertEqual(mage.typePower[.scroll], content.path("mage")?.typePowerPercent)
        var shared = content.path("sword")!
        shared.typePowerPercent = nil
        let sword = RunModifiers(path: shared, boons: [], balance: content.balance)
        XCTAssertEqual(sword.typePower[.weapon], content.balance.pathTypePowerPercent, "missing means the shared value")
        XCTAssertEqual(content.typePowerPercent(shared), content.balance.pathTypePowerPercent)
    }
}
