import XCTest
@testable import GameCore

/// The Refinement module on its own, with a bare Backpack and no Run (GDD 14x). Run-level
/// Recipe behaviour (buying, moving, selling to make room) is in RecipeTests.
final class RefinementTests: XCTestCase {
    let a = item("a", element: .fire)
    let b = item("b", element: .water, type: .charm)
    let c = item("c", element: .earth, type: .charm)
    let evo: ItemDefinition = { var d = item("evo"); d.evolved = true; d.tier = 2; return d }()
    let top: ItemDefinition = { var d = item("top"); d.evolved = true; d.tier = 3; return d }()

    var content: ContentLibrary {
        TestContent.custom(items: [a, b, c, evo, top], recipes: [
            RecipeDefinition(id: "r", vessel: "a", reagent: "b", result: "evo"),
            RecipeDefinition(id: "chain", vessel: "evo", reagent: "c", result: "top"),
        ])
    }

    func testAChainSettlesInOneCall() {
        var pack = open()
        try! pack.place(placed(1, a, at: Cell(1, 1)))
        try! pack.place(placed(2, b, at: Cell(2, 1)))
        try! pack.place(placed(3, c, at: Cell(1, 2)))
        var storage: [PlacedItem] = []
        let events = Refinement.settle(&pack, storage: &storage, storageSlots: 3, content: content)
        XCTAssertEqual(events.map(\.recipeID), ["r", "chain"])
        XCTAssertEqual(pack.items.map(\.itemID), ["top"])
        XCTAssertEqual(pack.items.first?.id, 1, "the result keeps the first Vessel's instance")
        XCTAssertTrue(Refinement.hints(in: pack, content: content).isEmpty)
    }

    func testAnOverlappingPairDoesNotRefineButShowsAHint() {
        var pack = open()
        try! pack.place(placed(1, a, at: Cell(1, 1)))
        try! pack.place(placed(2, b, at: Cell(2, 1)))
        try! pack.placeFreely(placed(3, c, at: Cell(2, 1))) // over b: an illegal arrangement (ADR 0005)
        var storage: [PlacedItem] = []
        XCTAssertEqual(Refinement.settle(&pack, storage: &storage, storageSlots: 3, content: content), [])
        XCTAssertEqual(Refinement.hints(in: pack, content: content), [RecipeHint(recipeID: "r", instanceIDs: [1, 2])])
    }

    func testNoRoomAndAFullRingWaits() {
        var pack = Backpack(columns: 5, rows: 6, unlocked: [Cell(0, 0), Cell(1, 0)])
        try! pack.place(placed(1, a, at: Cell(0, 0)))
        try! pack.place(placed(2, b, at: Cell(1, 0)))
        let big: ItemDefinition = { var d = item("evo", footprint: [Cell(0, 0), Cell(1, 0), Cell(2, 0)]); d.evolved = true; d.tier = 2; return d }()
        let library = TestContent.custom(items: [a, b, big], recipes: [RecipeDefinition(id: "r", vessel: "a", reagent: "b", result: "evo")])
        var storage = [placed(9, a, at: Cell(0, 0))]
        XCTAssertEqual(Refinement.settle(&pack, storage: &storage, storageSlots: 1, content: library), [])
        XCTAssertEqual(Refinement.hints(in: pack, content: library), [RecipeHint(recipeID: "r", instanceIDs: [1, 2], noRoom: true)])
        XCTAssertEqual(Refinement.settle(&pack, storage: &storage, storageSlots: 2, content: library).map(\.stored), [true])
    }

    func testBuyingTheOtherIngredientCompletesARecipe() {
        XCTAssertEqual(Refinement.recipesCompleted(byBuying: "b", owned: [placed(1, a, at: Cell(0, 0))], content: content), ["r"])
        XCTAssertEqual(Refinement.recipesCompleted(byBuying: "b", owned: [], content: content), [])
    }
}
