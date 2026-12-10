import XCTest
@testable import GameCore

final class ArtTests: XCTestCase {
    /// GDD 14ab: slain plays once and holds its last frame; every other Pose loops.
    func testSlainPlaysOnceAndOtherPosesLoop() {
        XCTAssertFalse(Pose.slain.loops)
        XCTAssertEqual(Pose.allCases.filter { !$0.loops }, [.slain])
        XCTAssertEqual((0..<8).map { Pose.slain.frameIndex(elapsed: Double($0) / 6, fps: 6, count: 4) },
                       [0, 1, 2, 3, 3, 3, 3, 3])
        XCTAssertEqual((0..<8).map { Pose.idle.frameIndex(elapsed: Double($0) / 6, fps: 6, count: 4) },
                       [0, 1, 2, 3, 0, 1, 2, 3])
        XCTAssertEqual(Pose.slain.frameIndex(elapsed: 100, fps: 6, count: 1), 0)
        XCTAssertEqual(Pose.slain.frameIndex(elapsed: -1, fps: 6, count: 4), 0)
    }

    func testShippedSpritesCoverEveryItemEnemyAndPath() throws {
        let sheet = try SpriteSheet.load(from: TestContent.directory)
        XCTAssertEqual(sheet.validate(against: TestContent.library), [])
    }

    func testValidationCatchesBadSprites() {
        let sheet = SpriteSheet(size: 2, palette: ["a": "ff0000", "b": "red"],
                                sprites: ["rusty_jian": ["a.", "aa", "..", ".a"], "flame_edge": ["az", "..", "..", ".."]],
                                characters: ["wild_boar": ["idle": [["a", "aa"]]], "fang_wolf": ["idle": [["az", ".."]], "dance": [["aa", "aa"]]]])
        let problems = sheet.validate(against: TestContent.library)
        XCTAssertTrue(problems.contains("Palette b: red is not rrggbb"))
        XCTAssertTrue(problems.contains("wild_boar idle: must be 2x2"))
        XCTAssertTrue(problems.contains("fang_wolf idle: unknown colors z"))
        XCTAssertTrue(problems.contains("flame_edge: unknown colors z"))
        XCTAssertTrue(problems.contains("fang_wolf: unknown Pose dance"))
        XCTAssertTrue(problems.contains("No sprite for fx_damage_all"))
        XCTAssertTrue(problems.contains("No sprite for badge_armor"))
        XCTAssertTrue(problems.contains("No sprite for status_burn"))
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

final class PoseTests: XCTestCase {
    private let frame = ["aa", "aa"]

    func testRequiredPosesAreCheckedEvenWithAFallback() {
        let sheet = SpriteSheet(size: 2, palette: ["a": "ff0000"], sprites: [:],
                                characters: ["wild_boar": ["idle": [frame]], "cultivator_sword": ["idle": [frame], "attack": [frame]]])
        let problems = sheet.validate(against: TestContent.library)
        XCTAssertTrue(problems.contains("wild_boar: no attack Pose"))
        XCTAssertTrue(problems.contains("wild_boar: no slain Pose"))
        XCTAssertFalse(problems.contains("wild_boar: no cast Pose"))          // optional
        XCTAssertFalse(problems.contains("wild_boar: no idle_shop Pose"))     // Cultivators only
        XCTAssertTrue(problems.contains("cultivator_sword: no idle_shop Pose"))
        XCTAssertFalse(problems.contains("cultivator_sword: no attack Pose"))
        XCTAssertTrue(problems.contains("No sprite for fang_wolf"))
    }

    func testFallbacks() {
        let idle = ["a.", ".a"], attack = ["aa", ".."]
        let sheet = SpriteSheet(size: 2, palette: ["a": "ff0000"], sprites: [:],
                                characters: ["wild_boar": ["idle": [idle], "attack": [attack]]])
        XCTAssertEqual(sheet.frames(character: "wild_boar", pose: .cast), [attack])
        XCTAssertEqual(sheet.frames(character: "wild_boar", pose: .slain), [idle])
        XCTAssertEqual(sheet.frames(character: "wild_boar", pose: .idleShop), [idle])
        XCTAssertNil(sheet.frames(character: "nobody", pose: .idle))
        XCTAssertNil(Pose.idle.fallback)
    }

    func testPrecedence() {
        XCTAssertEqual(Pose.showing(slain: true, victory: true, hit: true, acting: .attack, afflicted: true), .slain)
        XCTAssertEqual(Pose.showing(slain: false, victory: true, hit: true, acting: .attack, afflicted: true), .victory)
        XCTAssertEqual(Pose.showing(slain: false, victory: false, hit: true, acting: .attack, afflicted: true), .hit)
        XCTAssertEqual(Pose.showing(slain: false, victory: false, hit: false, acting: .cast, afflicted: true), .cast)
        XCTAssertEqual(Pose.showing(slain: false, victory: false, hit: false, acting: nil, afflicted: true), .afflicted)
        XCTAssertEqual(Pose.showing(slain: false, victory: false, hit: false, acting: nil, afflicted: false), .idle)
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
        let bank = SoundBank(version: 1, effects: ["buy": [.init(wave: .square, from: -1, seconds: 0, volume: 2)]],
                             music: ["shop": .init(beatsPerMinute: 90, voices: [.init(wave: .sine, volume: 0.1, steps: ["A4", "Z9"]),
                                                                                 .init(wave: .sine, volume: 0.1, steps: ["A4"])]),
                                     "jingle": .init(beatsPerMinute: 90, voices: [.init(wave: .sine, volume: 0.1, steps: ["A4"])])],
                             crossfadeSeconds: -1)
        let problems = bank.validate()
        XCTAssertTrue(problems.contains("No sound for sell"))
        XCTAssertTrue(problems.contains("buy: tone length must be 0 to 2 seconds"))
        XCTAssertTrue(problems.contains("buy: frequencies must be positive"))
        XCTAssertTrue(problems.contains("buy: volume must be 0 to 1"))
        XCTAssertTrue(problems.contains("Music shop voice 0: Z9 is not a note"))
        XCTAssertTrue(problems.contains("Music shop: every voice needs the same number of steps"))
        XCTAssertTrue(problems.contains("sounds.json version 1 is not 2"))
        XCTAssertTrue(problems.contains("No music for menu"))
        XCTAssertTrue(problems.contains("No music for battle"))
        XCTAssertTrue(problems.contains("No music for boss"))
        XCTAssertTrue(problems.contains("Music: unknown track jingle"))
        XCTAssertTrue(problems.contains("Music: crossfadeSeconds must be 0 to 3"))
    }

    /// GDD 14j: the three tracks share one key so they crossfade cleanly. Melodies (the first
    /// voice) stay in D minor pentatonic; bass lines may use any note of D minor.
    func testEveryTrackIsInDMinor() throws {
        let bank = try SoundBank.load(from: TestContent.directory)
        let minor: Set<String> = ["D", "E", "F", "G", "A", "Bb", "C"]
        let pentatonic: Set<String> = ["D", "F", "G", "A", "C"]
        for track in [SoundBank.Track.menu, .shop, .battle] {
            let loop = try XCTUnwrap(bank.loop(track), track.rawValue)
            for (i, voice) in loop.voices.enumerated() where voice.wave != .noise {
                for step in voice.steps where step != "-" && step != "." {
                    let name = String(step.filter { !$0.isNumber })
                    XCTAssertTrue((i == 0 ? pentatonic : minor).contains(name), "\(track.rawValue) voice \(i): \(step)")
                }
            }
        }
        XCTAssertLessThan(bank.loop(.menu)!.beatsPerMinute, bank.loop(.shop)!.beatsPerMinute)
        XCTAssertLessThan(bank.loop(.shop)!.beatsPerMinute, bank.loop(.battle)!.beatsPerMinute)
    }

    /// GDD 14z (M42): the Boss and Region shop tracks keep the tonic D, so crossfades stay
    /// clean, each in its own mode for its Region's Element.
    func testBossAndRegionTracksAreModesOnD() throws {
        let bank = try SoundBank.load(from: TestContent.directory)
        let minor: Set<String> = ["D", "E", "F", "G", "A", "Bb", "C"]
        let modes: [SoundBank.Track: Set<String>] = [
            .boss: minor,
            .shop(region: "thunder_peak_foothills"): ["D", "E", "F", "G", "A", "B", "C"],  // dorian
            .shop(region: "jade_serpent_marsh"): minor,
            .shop(region: "mirror_palace"): minor,
            .shop(region: "bamboo_sea"): ["D", "E", "F#", "G", "A", "B"],  // major, no seventh
            .shop(region: "ember_wastes"): ["D", "Eb", "F", "G", "A", "Bb", "C"],  // phrygian
            .shop(region: "frost_peak_monastery"): minor,
        ]
        for (track, mode) in modes {
            let loop = try XCTUnwrap(bank.loop(track), track.rawValue)
            for (i, voice) in loop.voices.enumerated() where voice.wave != .noise {
                for step in voice.steps where step != "-" && step != "." {
                    XCTAssertTrue(mode.contains(String(step.filter { !$0.isNumber })), "\(track.rawValue) voice \(i): \(step)")
                }
            }
        }
        XCTAssertLessThan(bank.loop(.battle)!.beatsPerMinute, bank.loop(.boss)!.beatsPerMinute)
    }

    /// GDD 14z (M42): every Region has its own shop track, and a Region without one would fall
    /// back to the shared shop track.
    func testEveryRegionHasAShopTrack() throws {
        let bank = try SoundBank.load(from: TestContent.directory)
        for region in TestContent.library.regions {
            XCTAssertNotNil(bank.loop(.shop(region: region.id)), region.id)
        }
        XCTAssertEqual(bank.playable(.shop(region: "nowhere"))?.track, .shop)
        XCTAssertNil(bank.playable(SoundBank.Track(rawValue: "jingle")))
    }

    /// GDD 14j: which track plays during a Run.
    func testTrackDuringARun() {
        XCTAssertEqual(SoundBank.Track.during(.shop, battle: .none), .shop)
        XCTAssertEqual(SoundBank.Track.during(.breakthrough(offers: []), battle: .none), .shop)
        XCTAssertEqual(SoundBank.Track.during(.shop, battle: .playing), .battle)
        XCTAssertNil(SoundBank.Track.during(.shop, battle: .finished), "the debrief is quiet")
        XCTAssertNil(SoundBank.Track.during(.defeat, battle: .finished))
        XCTAssertNil(SoundBank.Track.during(.defeat, battle: .none), "the Run Summary is quiet")
        XCTAssertNil(SoundBank.Track.during(.victory, battle: .none))
        XCTAssertNil(SoundBank.Track.during(.cashedOut, battle: .none))
        XCTAssertEqual(SoundBank.Track.during(.shop, battle: .none, region: "bamboo_sea"), .shop(region: "bamboo_sea"))
        XCTAssertEqual(SoundBank.Track.during(.shop, battle: .playing, region: "bamboo_sea"), .battle)
        XCTAssertEqual(SoundBank.Track.during(.shop, battle: .playing, bossBattle: true), .boss, "every Boss, Endless too")
        XCTAssertNil(SoundBank.Track.during(.shop, battle: .finished, bossBattle: true))
        XCTAssertTrue(SoundBank.Track.menu.resumes)
        XCTAssertFalse(SoundBank.Track.shop.resumes)
        XCTAssertFalse(SoundBank.Track.battle.resumes)
    }
}
