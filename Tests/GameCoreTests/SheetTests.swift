import XCTest
@testable import GameCore

/// The higher resolution sheets (GDD 14p, M24, ADR 0007).
final class SheetTests: XCTestCase {
    func testEveryItemEffectAndCharacterHasASheetOfTheRightSize() throws {
        let dir = TestContent.directory
        let sheets = try SheetIndex.load(from: dir)
        let sprites = try SpriteSheet.load(from: dir)
        XCTAssertEqual(sheets.validate(against: TestContent.library, sprites: sprites, directory: dir), [])
        XCTAssertEqual(sheets.itemCell, 64, "M38a: 64 pixels to a cell (ADR 0011)")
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
        XCTAssertEqual(size.width, 64)
        XCTAssertEqual(size.height, 128, "a 1x2 Item is two cells tall")
    }

    /// M38a to M38j: every Lantern pixel subject (and every Skin) has every Pose on the bigger frame, and no character is left on the old one.
    func testLanternSubjectsAreOnTheBiggerFrame() throws {
        let sheets = try SheetIndex.load(from: TestContent.directory)
        for id in ["cultivator_sword", "cultivator_alchemy", "cultivator_mage", "cultivator_formation", "fang_wolf",
                   "skin_sword_wanderer", "skin_sword_blind_elder", "skin_sword_flying_prodigy",
                   "skin_alchemy_refiner", "skin_alchemy_herb_gatherer", "skin_alchemy_furnace_apprentice",
                   "skin_mage_scholar", "skin_mage_thunder_sage", "skin_mage_moon_priestess", "skin_mage_satchel_scholar",
                   "skin_formation_array_master", "skin_formation_talisman_monk", "skin_formation_jade_disc_girl",
                   "wild_boar", "kui", "iron_back_ape", "outer_disciple", "nian",
                   "spirit_wisp", "hungry_ghost", "lesser_imp", "fox_spirit", "weeping_ghost", "yaksha", "shui_gui",
                   "terracotta_soldier", "blood_demon", "jiangshi", "inner_disciple", "bronze_sentinel", "core_disciple",
                   "stone_golem", "rakshasa", "demonic_cultivator", "taotie", "qing_she", "bi_fang", "xue_seng"] {
            let sheet = try XCTUnwrap(sheets.characters[id], id)
            XCTAssertEqual(sheet.frameSize, 160, id)
            XCTAssertEqual(sheet.artSize, 128, id)
        }
        for skin in TestContent.library.skins {
            let sheet = try XCTUnwrap(sheets.characters[skin.sprite], skin.id)
            XCTAssertEqual(sheet.frameSize, 160, skin.id)
            XCTAssertEqual(Set(sheet.poses), Set(Pose.required(cultivator: true).map(\.rawValue)), skin.id)
        }
        for id in ["boss_jade_serpent", "boss_tribulation", "boss_endless_tribulation", "boss_endless_serpent",
                   "boss_mirror_sovereign", "boss_endless_mirror",
                   "boss_bamboo_elder", "boss_molten_tortoise", "boss_bronze_colossus"] {
            let boss = try XCTUnwrap(sheets.characters[id], id)
            XCTAssertEqual(boss.frameSize, 240, id)
            XCTAssertEqual(boss.artSize, 192, id)
        }
        for (id, sheet) in sheets.characters {
            XCTAssertTrue([160, 240].contains(sheet.frameSize), "\(id) is still on the old frame")
        }
    }

    func testArtMustBeFourFifthsOfItsFrame() {
        XCTAssertEqual(SheetIndex.artSizes(boss: false), [64, 128])
        XCTAssertEqual(SheetIndex.artSizes(boss: true), [96, 192])
    }
}
