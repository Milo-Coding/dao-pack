import XCTest
@testable import GameCore

final class BackpackTests: XCTestCase {
    let bar = [Cell(0, 0), Cell(0, 1)]           // 1x2 vertical
    let ell = [Cell(0, 0), Cell(0, 1), Cell(1, 1)] // L-shape

    func testRotationTurnsVerticalBarHorizontal() {
        XCTAssertEqual(Footprint.rotate(bar, quarterTurns: 1), [Cell(0, 0), Cell(1, 0)])
        XCTAssertEqual(Footprint.rotate(bar, quarterTurns: 2), bar)
    }

    func testFourRotationsReturnToStart() {
        XCTAssertEqual(Footprint.rotate(ell, quarterTurns: 4), Footprint.normalize(ell))
        XCTAssertEqual(Set((0..<4).map { Footprint.rotate(ell, quarterTurns: $0) }).count, 4)
    }

    func testFootprintValidation() {
        XCTAssertTrue(Footprint.isValid(ell))
        XCTAssertFalse(Footprint.isValid([]))
        XCTAssertFalse(Footprint.isValid([Cell(0, 0), Cell(1, 1)]), "diagonal cells are not connected")
        XCTAssertFalse(Footprint.isValid((0..<5).map { Cell($0, 0) }), "max 4 cells")
    }

    func testPlacementRejectsOverlapAndLockedCells() throws {
        var pack = Backpack(columns: 3, rows: 3, unlocked: [Cell(0, 0), Cell(0, 1), Cell(1, 0)])
        try pack.place(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: bar, origin: Cell(0, 0)))
        XCTAssertThrowsError(try pack.place(PlacedItem(id: 2, itemID: "b", tier: 1, footprint: [Cell(0, 0)], origin: Cell(0, 1))))
        XCTAssertThrowsError(try pack.place(PlacedItem(id: 3, itemID: "b", tier: 1, footprint: bar, origin: Cell(1, 0))),
                             "cell (1,1) is locked")
    }

    func testAdjacencyIsOrthogonalOnly() throws {
        var pack = open()
        let a = PlacedItem(id: 1, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(1, 1))
        let right = PlacedItem(id: 2, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(2, 1))
        let diagonal = PlacedItem(id: 3, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(2, 2))
        for p in [a, right, diagonal] { try pack.place(p) }
        XCTAssertTrue(pack.areAdjacent(a, right))
        XCTAssertFalse(pack.areAdjacent(a, diagonal))
        XCTAssertTrue(pack.areAdjacent(right, diagonal))
    }

    func testRowsColumnsAndCorners() throws {
        var pack = open(3, 3)
        let tall = PlacedItem(id: 1, itemID: "a", tier: 1, footprint: bar, origin: Cell(0, 0))
        let other = PlacedItem(id: 2, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(2, 1))
        try pack.place(tall); try pack.place(other)
        XCTAssertTrue(pack.shareRow(tall, other), "tall covers row 1")
        XCTAssertFalse(pack.shareColumn(tall, other))
        XCTAssertTrue(pack.isInCorner(tall))
        XCTAssertFalse(pack.isInCorner(other), "middle of the right edge is not a corner")
    }

    func testMoveIntoEmptySpace() throws {
        var pack = open()
        try pack.place(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: bar, origin: Cell(0, 0)))
        try pack.move(1, to: Cell(3, 3))
        XCTAssertEqual(pack.item(1)?.cells, [Cell(3, 3), Cell(3, 4)])
    }

    func testMoveOntoAnotherItemOverlapsAndIsIllegal() throws {
        var pack = open()
        try pack.place(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(0, 0)))
        try pack.place(PlacedItem(id: 2, itemID: "b", tier: 1, footprint: [Cell(0, 0)], origin: Cell(4, 5)))
        XCTAssertTrue(pack.isLegal)
        try pack.move(1, to: Cell(4, 5))
        XCTAssertEqual(pack.item(1)?.origin, Cell(4, 5), "free arrangement: no swap, no rejection")
        XCTAssertEqual(pack.item(2)?.origin, Cell(4, 5))
        XCTAssertFalse(pack.isLegal)
        XCTAssertEqual(Set(pack.illegalItemIDs), [1, 2])
        try pack.move(1, to: Cell(0, 0))
        XCTAssertTrue(pack.isLegal)
    }

    func testItemOnLockedCellIsIllegal() throws {
        var pack = Backpack(columns: 3, rows: 3, unlocked: [Cell(0, 0), Cell(1, 0)])
        try pack.placeFreely(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: bar, origin: Cell(0, 0)))
        XCTAssertEqual(pack.illegalItemIDs, [1], "cell (0,1) is locked")
        try pack.rotate(1)
        XCTAssertTrue(pack.isLegal, "rotated flat it sits on the two unlocked cells")
    }

    func testMovesOffTheGridAreRefused() throws {
        var pack = open(2, 2)
        try pack.place(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: bar, origin: Cell(0, 0)))
        XCTAssertThrowsError(try pack.move(1, to: Cell(0, 1))) { XCTAssertEqual($0 as? BackpackError, .offGrid) }
        XCTAssertThrowsError(try pack.move(1, to: Cell(-1, 0)))
        XCTAssertEqual(pack.item(1)?.origin, Cell(0, 0))
    }

    func testRotateShiftsBackOntoTheGrid() throws {
        var pack = open(2, 2)
        try pack.place(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: bar, origin: Cell(1, 0)))
        try pack.rotate(1)
        XCTAssertEqual(pack.item(1)?.cells, [Cell(0, 0), Cell(1, 0)], "shifted left to stay on the grid")
        try pack.place(PlacedItem(id: 2, itemID: "b", tier: 1, footprint: [Cell(0, 0)], origin: Cell(0, 1)))
        try pack.rotate(1)
        XCTAssertFalse(pack.isLegal, "rotating onto another Item is allowed but illegal")
    }

    func testReadingOrderIsTopToBottomThenLeftToRight() throws {
        var pack = open()
        try pack.place(PlacedItem(id: 1, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(0, 2)))
        try pack.place(PlacedItem(id: 2, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(3, 0)))
        try pack.place(PlacedItem(id: 3, itemID: "a", tier: 1, footprint: [Cell(0, 0)], origin: Cell(1, 0)))
        XCTAssertEqual(pack.readingOrder.map(\.id), [3, 2, 1])
    }
}
