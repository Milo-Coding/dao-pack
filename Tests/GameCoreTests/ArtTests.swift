import XCTest
@testable import GameCore

final class ArtTests: XCTestCase {
    func testShippedSpritesCoverEveryItemEnemyAndPath() throws {
        let sheet = try SpriteSheet.load(from: TestContent.directory)
        XCTAssertEqual(sheet.validate(against: TestContent.library), [])
    }

    func testValidationCatchesBadSprites() {
        let sheet = SpriteSheet(size: 2, palette: ["a": "ff0000", "b": "red"],
                                sprites: ["rusty_jian": ["a.", "aa", "..", ".a"], "wild_boar": ["a", "aa"], "fang_wolf": ["az", ".."]])
        let problems = sheet.validate(against: TestContent.library)
        XCTAssertTrue(problems.contains("Palette b: red is not rrggbb"))
        XCTAssertTrue(problems.contains("wild_boar: must be 2x2"))
        XCTAssertTrue(problems.contains("fang_wolf: unknown colors z"))
        XCTAssertTrue(problems.contains("No sprite for flying_dagger"))
        XCTAssertTrue(problems.contains("No sprite for cultivator_sword"))
        XCTAssertFalse(problems.contains("No sprite for rusty_jian"))
    }

    func testItemSpritesFitTheirFootprint() throws {
        let library = TestContent.library
        let jian = try XCTUnwrap(library.item("rusty_jian"))        // 1x2
        let hooks = try XCTUnwrap(library.item("twin_hooks"))       // L: (0,0), (0,1), (1,1)
        let spear = try XCTUnwrap(library.item("iron_spear"))       // 2x1
        let sheet = SpriteSheet(size: 2, palette: ["a": "ff0000"], sprites: [
            "rusty_jian": ["aa", "aa"],                              // too short
            "twin_hooks": ["a..a", "aa..", "aaaa", "aaaa"],          // paints the missing corner
            "iron_spear": ["aaaa", "a..a"],
        ])
        XCTAssertTrue(sheet.pixelSize(of: jian.footprint) == (2, 4))
        XCTAssertTrue(sheet.pixelSize(of: spear.footprint) == (4, 2))
        XCTAssertTrue(sheet.pixelSize(of: hooks.footprint) == (4, 4))
        let problems = sheet.validate(against: library)
        XCTAssertTrue(problems.contains("rusty_jian: must be 2x4 to fit its footprint"))
        XCTAssertTrue(problems.contains("twin_hooks: pixels outside its footprint must be transparent"))
        XCTAssertFalse(problems.contains { $0.hasPrefix("iron_spear:") })
    }
}

final class AudioTests: XCTestCase {
    func testShippedSoundsCoverEveryEffect() throws {
        let bank = try SoundBank.load(from: TestContent.directory)
        XCTAssertEqual(bank.validate(), [])
    }

    func testNoteFrequencies() throws {
        XCTAssertEqual(try XCTUnwrap(SoundBank.frequency(of: "A4")), 440, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(SoundBank.frequency(of: "A5")), 880, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(SoundBank.frequency(of: "C4")), 261.6256, accuracy: 1e-3)
        XCTAssertEqual(SoundBank.frequency(of: "C#4"), SoundBank.frequency(of: "Db4"))
        XCTAssertNil(SoundBank.frequency(of: "H4"))
        XCTAssertNil(SoundBank.frequency(of: "A"))
        XCTAssertNil(SoundBank.frequency(of: "A9"))
    }

    func testValidationCatchesBadSounds() {
        let bank = SoundBank(effects: ["buy": [.init(wave: .square, from: -1, seconds: 0, volume: 2)]],
                             music: .init(beatsPerMinute: 90, voices: [.init(wave: .sine, volume: 0.1, steps: ["A4", "Z9"]),
                                                                       .init(wave: .sine, volume: 0.1, steps: ["A4"])]))
        let problems = bank.validate()
        XCTAssertTrue(problems.contains("No sound for sell"))
        XCTAssertTrue(problems.contains("buy: tone length must be 0 to 2 seconds"))
        XCTAssertTrue(problems.contains("buy: frequencies must be positive"))
        XCTAssertTrue(problems.contains("buy: volume must be 0 to 1"))
        XCTAssertTrue(problems.contains("Music voice 0: Z9 is not a note"))
        XCTAssertTrue(problems.contains("Music: every voice needs the same number of steps"))
    }
}
