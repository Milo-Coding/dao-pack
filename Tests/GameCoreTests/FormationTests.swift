import XCTest
@testable import GameCore

/// The Formation Sect's grid rule: Flag patterns (GDD sections 6 and 14f).
final class FormationTests: XCTestCase {
    let library = TestContent.library
    let flag = item("flag", element: .earth, type: .flag, trigger: .passive)
    let core = item("core", element: .earth, type: .charm, cooldown: 10)

    func amount(_ kind: PatternKind) -> Double { library.pattern(kind)!.amount }

    func analysis(_ placements: [PlacedItem], path: String = "formation", backpack: Backpack = open(),
                  modifiers: RunModifiers = RunModifiers()) -> BuildAnalysis {
        let content = TestContent.custom(items: [flag, core])
        var pack = backpack
        for p in placements { try! pack.place(p) }
        return BuildAnalysis(backpack: pack, content: content, pathID: path, modifiers: modifiers)
    }

    func flags(_ cells: [Cell], firstID: Int = 10) -> [PlacedItem] {
        cells.enumerated().map { placed(firstID + $0.offset, flag, at: $0.element) }
    }

    // MARK: Diagonal

    func testThreeFlagsCornerToCornerMakeADiagonal() {
        let a = analysis([placed(1, core, at: Cell(4, 5))] + flags([Cell(0, 0), Cell(1, 1), Cell(2, 2)]))
        XCTAssertTrue(a.patterns.diagonal)
        XCTAssertEqual(a.item(1)!.speedPercent, amount(.diagonal), "every Item fires faster")
        let anti = analysis(flags([Cell(3, 0), Cell(2, 1), Cell(1, 2)]))
        XCTAssertTrue(anti.patterns.diagonal, "either direction")
    }

    func testTwoFlagsOrABrokenLineAreNotADiagonal() {
        XCTAssertFalse(analysis(flags([Cell(0, 0), Cell(1, 1)])).patterns.diagonal)
        XCTAssertFalse(analysis(flags([Cell(0, 0), Cell(1, 1), Cell(3, 3)])).patterns.diagonal)
        XCTAssertFalse(analysis(flags([Cell(0, 0), Cell(1, 0), Cell(2, 0)])).patterns.diagonal, "a row is not a diagonal")
    }

    func testAPatternCountsOnce() {
        let a = analysis([placed(1, core, at: Cell(4, 5))]
                         + flags([Cell(0, 0), Cell(1, 1), Cell(2, 2), Cell(0, 3), Cell(1, 4), Cell(2, 5)]))
        XCTAssertEqual(a.item(1)!.speedPercent, amount(.diagonal), "two Diagonals still give one bonus")
    }

    // MARK: Ring

    func testFlagsOnEverySideMakeARing() {
        let a = analysis([placed(1, core, at: Cell(2, 2))] + flags([Cell(2, 1), Cell(1, 2), Cell(3, 2), Cell(2, 3)]))
        XCTAssertEqual(a.patterns.ringItem, 1)
        XCTAssertEqual(a.item(1)!.powerPercent, amount(.ring))
    }

    func testBackpackEdgesDoNotCloseARing() {
        let a = analysis([placed(1, core, at: Cell(0, 2))] + flags([Cell(0, 1), Cell(1, 2), Cell(0, 3)]))
        XCTAssertNil(a.patterns.ringItem)
    }

    func testLargerItemsNeedFlagsOnEveryCellSide() {
        let tall = item("tall", type: .charm, footprint: [Cell(0, 0), Cell(0, 1)], cooldown: 10)
        let content = TestContent.custom(items: [flag, tall])
        var pack = open()
        try! pack.place(placed(1, tall, at: Cell(2, 2)))
        for (i, c) in [Cell(2, 1), Cell(1, 2), Cell(3, 2), Cell(1, 3), Cell(3, 3)].enumerated() { try! pack.place(placed(10 + i, flag, at: c)) }
        let open5 = BuildAnalysis(backpack: pack, content: content, pathID: "formation", modifiers: RunModifiers())
        XCTAssertNil(open5.patterns.ringItem, "the bottom side is open")
        try! pack.place(placed(20, flag, at: Cell(2, 4)))
        let closed = BuildAnalysis(backpack: pack, content: content, pathID: "formation", modifiers: RunModifiers())
        XCTAssertEqual(closed.patterns.ringItem, 1)
    }

    // MARK: Mirror

    func testSymmetricFlagsMakeAMirrorAndStartWithShield() {
        // Open 5 by 6 Backpack: the center column is 2.
        let a = analysis(flags([Cell(0, 0), Cell(4, 0), Cell(1, 3), Cell(3, 3), Cell(2, 5)]))
        XCTAssertTrue(a.patterns.mirror)
        XCTAssertEqual(a.startShield, Int(amount(.mirror)))
        XCTAssertEqual(a.startShields, [.init(name: "Mirror", amount: Int(amount(.mirror)))], "the debrief credits the Pattern")
        let broken = analysis(flags([Cell(0, 0), Cell(4, 0), Cell(1, 3)]))
        XCTAssertFalse(broken.patterns.mirror, "every Flag needs its mirror image")
        XCTAssertFalse(analysis(flags([Cell(2, 0)])).patterns.mirror, "one Flag is not enough")
    }

    func testMirrorUsesTheCenterOfTheUnlockedRegion() {
        // Columns 0 to 3 unlocked (after Breakthrough 1): the mirror line sits between 1 and 2.
        let region = Backpack(columns: 5, rows: 6, unlocked: Set((0...3).flatMap { c in (1...4).map { Cell(c, $0) } }))
        XCTAssertTrue(analysis(flags([Cell(0, 1), Cell(3, 1)]), backpack: region).patterns.mirror)
        XCTAssertFalse(analysis(flags([Cell(0, 1), Cell(3, 1)]), backpack: open()).patterns.mirror,
                       "in the full 5-column Backpack the line is column 2")
    }

    // MARK: Multi-cell Flags (M32, GDD 14w)

    /// Analysis with bigger Flags: a 1 by 2 pole and a corner L.
    let pole = item("pole", element: .earth, type: .flag, footprint: [Cell(0, 0), Cell(0, 1)], trigger: .passive)
    let corner = item("corner", element: .earth, type: .flag, footprint: [Cell(0, 0), Cell(1, 0), Cell(0, 1)], trigger: .passive)

    func bigFlags(_ placements: [PlacedItem], backpack: Backpack = open()) -> BuildAnalysis {
        let content = TestContent.custom(items: [flag, core, pole, corner])
        var pack = backpack
        for p in placements { try! pack.place(p) }
        return BuildAnalysis(backpack: pack, content: content, pathID: "formation", modifiers: RunModifiers())
    }

    func testABigFlagCountsOnceInADiagonal() {
        // A pole's lower cell starts a Diagonal of three different Flags.
        XCTAssertTrue(bigFlags([placed(1, pole, at: Cell(0, 0))] + flags([Cell(1, 2), Cell(2, 3)])).patterns.diagonal)
        // The L at (1,1) covers (2,1) and (1,2), which with a Flag at (0,3) make three Flag
        // cells corner to corner, but only two different Flags.
        let lShape = bigFlags([placed(1, corner, at: Cell(1, 1))] + flags([Cell(0, 3)]))
        XCTAssertFalse(lShape.patterns.diagonal, "two different Flags are not enough")
    }

    func testOneBigFlagCanWallTwoSidesOfARing() {
        // The L covers the top (2,1) and the left (1,2) of the core at (2,2).
        let a = bigFlags([placed(1, core, at: Cell(2, 2)), placed(2, corner, at: Cell(1, 1))] + flags([Cell(3, 2), Cell(2, 3)]))
        XCTAssertEqual(a.patterns.ringItem, 1)
    }

    func testBigFlagsMirrorCellByCell() {
        // Open 5 by 6 Backpack: the center column is 2.
        XCTAssertTrue(bigFlags([placed(1, pole, at: Cell(1, 1)), placed(2, pole, at: Cell(3, 1))]).patterns.mirror)
        let half = bigFlags([placed(1, pole, at: Cell(1, 1))] + flags([Cell(3, 1)]))
        XCTAssertFalse(half.patterns.mirror, "the pole's lower cell has no mirror image")
    }

    // MARK: Boons and other Sects

    func testPatternBoonDoublesOneBonus() {
        var mods = RunModifiers()
        mods.patternBonus[.ring] = 100
        let a = analysis([placed(1, core, at: Cell(2, 2))] + flags([Cell(2, 1), Cell(1, 2), Cell(3, 2), Cell(2, 3)]), modifiers: mods)
        XCTAssertEqual(a.item(1)!.powerPercent, 2 * amount(.ring))
    }

    func testNoPatternsOnOtherPaths() {
        let a = analysis([placed(1, core, at: Cell(2, 2))] + flags([Cell(2, 1), Cell(1, 2), Cell(3, 2), Cell(2, 3)]), path: "none")
        XCTAssertEqual(a.patterns, PatternMatch())
        XCTAssertEqual(a.item(1)!.powerPercent, 0)
    }

    // MARK: Runs

    func testFormationShopOffersFormationAndNeutralItemsOnly() throws {
        var r = Run(content: library, seed: 9, pathID: "formation")
        var s = r.state
        s.spiritStones = 10_000
        r = Run(content: library, state: s)
        for _ in 0..<40 {
            for offer in r.state.shop.compactMap({ $0 }) {
                let paths = library.item(offer.itemID)!.paths
                XCTAssertTrue(paths == nil || paths!.contains("formation"), offer.itemID)
            }
            try r.reroll()
        }
    }

    /// The first Region only: the full-Run determinism test is in ContentTests.
    func testFormationRunIsDeterministic() {
        let a = AutoPlayer.play(content: library, seed: 17, pathID: "formation", throughRound: 6)
        let b = AutoPlayer.play(content: library, seed: 17, pathID: "formation", throughRound: 6)
        XCTAssertTrue(a.state.round > 6 || a.isOver, "the first Region is played")
        XCTAssertEqual(a.state, b.state)
    }
}
