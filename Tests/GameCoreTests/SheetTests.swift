import XCTest
@testable import GameCore

/// The higher resolution sheets (GDD 14p, M24, ADR 0007).
final class SheetTests: XCTestCase {
    func testEveryItemEffectAndCharacterHasASheetOfTheRightSize() throws {
        let dir = TestContent.directory
        let sheets = try SheetIndex.load(from: dir)
        let sprites = try SpriteSheet.load(from: dir)
        XCTAssertEqual(sheets.validate(against: TestContent.library, sprites: sprites, directory: dir), [])
        XCTAssertEqual(sheets.itemCell, 32)
    }

    func testAPoseFallsBackToARowItHas() {
        let sheet = SheetIndex.Character(file: "x.png", frameSize: 80, artSize: 64, frames: 4, poses: ["attack", "idle"])
        XCTAssertEqual(sheet.row(for: .attack), 0)
        XCTAssertEqual(sheet.row(for: .cast), 0, "cast falls back to attack")
        XCTAssertEqual(sheet.row(for: .hit), 1, "hit falls back to idle")
    }

    func testPNGSizeIsReadFromTheHeader() throws {
        let file = TestContent.directory.appendingPathComponent("sheets/items/rusty_jian.png")
        let size = try XCTUnwrap(SheetIndex.pngSize(file))
        XCTAssertEqual(size.width, 32)
        XCTAssertEqual(size.height, 64, "a 1x2 Item is two cells tall")
    }
}
