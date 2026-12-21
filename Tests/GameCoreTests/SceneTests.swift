import XCTest
@testable import GameCore

/// The Scene behind each screen (GDD 14af).
final class SceneTests: XCTestCase {
    let content = TestContent.shipped

    func region(_ run: Run) throws -> RegionDefinition { try XCTUnwrap(run.region) }

    // MARK: Content

    func testEverySceneIsAnImageOfTheRightSizeAndIsUsed() throws {
        let list = try XCTUnwrap(content.scenes)
        for scene in list.scenes {
            let size = SheetIndex.pngSize(TestContent.directory.appendingPathComponent(scene.file))
            XCTAssertEqual(size?.width, SceneDefinition.width, scene.id)
            XCTAssertEqual(size?.height, SceneDefinition.height, scene.id)
        }
        let used = Set([list.menu, list.pavilion] + content.encounters.compactMap(\.scene) + content.regions.flatMap { [$0.scene, $0.bossScene].compactMap { $0 } })
        XCTAssertEqual(used, Set(list.scenes.map(\.id)))
        XCTAssertEqual(used.count, 2 + content.encounters.count + 2 * content.regions.count, "no two places share a Scene")
    }

    func testValidationCatchesBadScenes() {
        var regions = content.regions
        regions[0].scene = nil
        regions[1].bossScene = "nowhere"
        let scenes = SceneList(menu: "gone", pavilion: "sold", scenes: content.scenes!.scenes + [content.scenes!.scenes[0]])
        let bad = ContentLibrary(items: content.items, enemies: content.enemies, regions: regions, boons: content.boons,
                                 paths: content.paths, encounters: [EncounterDefinition(id: "bare", name: "", flavor: "", kind: .spring)],
                                 scenes: scenes, balance: content.balance)
        let problems = bad.validate()
        XCTAssertTrue(problems.contains("Duplicate Scene ids"))
        XCTAssertTrue(problems.contains("menus: unknown Scene gone"))
        XCTAssertTrue(problems.contains("Treasure Pavilion: unknown Scene sold"))
        XCTAssertTrue(problems.contains("bare: no Scene"))
        XCTAssertTrue(problems.contains("\(regions[0].id): no Scene"))
        XCTAssertTrue(problems.contains("\(regions[1].id) Boss: unknown Scene nowhere"))
    }

    // MARK: Ambience

    func testEverySceneHasAnAmbienceAndEachIsUsed() throws {
        let list = try XCTUnwrap(content.scenes)
        for scene in list.scenes { XCTAssertNotNil(content.ambience(of: scene), scene.id) }
        XCTAssertEqual(Set(list.scenes.compactMap(\.ambience)), Set(list.ambiences.map(\.id)))
    }

    func testAmbiencePiecesDependOnlyOnTimeAndStayInTheScene() throws {
        for ambience in try XCTUnwrap(content.scenes).ambiences {
            for time in [0, 0.5, 61, 800_000_000.25] {
                let pieces = ambience.pieces(at: time)
                XCTAssertEqual(pieces.count, ambience.count)
                XCTAssertEqual(pieces, ambience.pieces(at: time))
                for p in pieces {
                    XCTAssertTrue((-ambience.width...SceneDefinition.width).contains(p.x), ambience.id)
                    XCTAssertTrue((ambience.top - ambience.height...ambience.bottom).contains(p.y), ambience.id)
                    XCTAssertTrue((0...1).contains(p.opacity), ambience.id)
                    XCTAssertTrue(ambience.colors.indices.contains(p.color), ambience.id)
                }
            }
            XCTAssertNotEqual(ambience.pieces(at: 1), ambience.pieces(at: 3), "\(ambience.id) moves")
        }
    }

    func testRainLeansAlongItsPathAndMistNarrowsAtItsEdges() {
        var a = Ambience(id: "a", colors: ["FFFFFF"], count: 1, width: 1, height: 8, fall: 100, drift: -50, sway: 0, twinkle: 0, opacity: 1, top: 0, bottom: 400)
        XCTAssertEqual(a.row(0).shift, 0)
        XCTAssertEqual(a.row(6).shift, -3)
        (a.width, a.height) = (120, 5)
        XCTAssertEqual(a.row(2).inset, 0)
        XCTAssertGreaterThan(a.row(0).inset, a.row(1).inset)
        XCTAssertEqual(a.row(0).inset, a.row(4).inset)
    }

    func testValidationCatchesBadAmbiences() {
        let bad = Ambience(id: "bad", colors: ["red"], count: 0, width: 1, height: 1, fall: 0, drift: 0, sway: 0, twinkle: 2, opacity: 1, top: 300, bottom: 500)
        var list = content.scenes!
        list.scenes[0].ambience = "gone"
        list.ambiences += [bad, bad]
        let problems = ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions, boons: content.boons,
                                      paths: content.paths, encounters: content.encounters, scenes: list, balance: content.balance).validate()
        XCTAssertTrue(problems.contains("\(list.scenes[0].id): unknown Ambience gone"))
        XCTAssertTrue(problems.contains("Duplicate Ambience ids"))
        XCTAssertEqual(Set(problems.filter { $0.hasPrefix("bad:") }).count, 4)
    }

    // MARK: Which one shows

    func testMenusShowTheirOwnScene() {
        XCTAssertEqual(content.scene(for: nil)?.id, content.scenes?.menu)
    }

    func testARoundShowsItsRegionAndTheBossRoundItsBossVersion() throws {
        for round in 1...content.balance.rounds {
            let run = Run.scenario(content, round: round)
            let expected = content.isBossRound(round) ? try region(run).bossScene : try region(run).scene
            XCTAssertEqual(run.sceneID(), expected, "Round \(round)")
            XCTAssertEqual(content.scene(for: run)?.id, expected)
        }
    }

    func testARivalRoundShowsTheRegion() throws {
        let round = try XCTUnwrap(content.rivalRounds.first)
        let run = Run.scenario(content, round: round)
        XCTAssertEqual(run.sceneID(), try region(run).scene)
    }

    func testAnEndlessBossRoundShowsTheBossVersion() throws {
        let round = content.balance.rounds + content.roundsPerRegion
        let run = Run.scenario(content, round: round) { $0.endless = true }
        XCTAssertTrue(content.isEndless(round: round))
        XCTAssertEqual(run.sceneID(), try region(run).bossScene)
    }

    func testTheBossVersionEndsWhenTheBossIsBeaten() throws {
        let boss = content.roundsPerRegion
        let beaten = Run.scenario(content, round: boss) { $0.roundsCleared = boss; $0.phase = .breakthrough(offers: []) }
        XCTAssertEqual(beaten.sceneID(), try region(beaten).scene)
        XCTAssertEqual(beaten.sceneID(at: .battle), try region(beaten).bossScene)
        let lost = Run.scenario(content, round: boss) { $0.roundsCleared = boss - 1; $0.phase = .defeat }
        XCTAssertEqual(lost.sceneID(), try region(lost).bossScene)
    }

    /// A win moves the Run on at once, but the battle is still being watched where it was fought.
    func testAWatchedBattleStaysWhereItWasFought() throws {
        let next = content.roundsPerRegion
        let won = Run.scenario(content, round: next) { $0.roundsCleared = next - 1 }
        XCTAssertEqual(won.sceneID(at: .battle), try region(won).scene)
        XCTAssertEqual(won.sceneID(), try region(won).bossScene)
    }

    /// The Encounter's own Scene starts when it is entered, not in the shop before it.
    func testAnEncounterShowsItsSceneOnceEntered() throws {
        for encounter in content.encounters {
            var run = Run.scenario(content, round: 3, encounter: encounter.id)
            XCTAssertEqual(run.sceneID(), try region(run).scene)
            try run.enterEncounter()
            XCTAssertEqual(run.sceneID(), encounter.scene)
            XCTAssertEqual(run.sceneID(at: .regionMap), try region(run).scene)
        }
    }

    /// The Ancient Tomb's guardian is fought in the tomb, won or lost.
    func testTheTombsBattleIsWatchedInTheTomb() throws {
        for phase in [RunPhase.shop, .defeat] {
            let run = Run.scenario(content, round: 3, encounter: "ancient_tomb") {
                if phase == .shop { $0.round = 4; $0.roundsCleared = 3 }
                $0.phase = phase
            }
            XCTAssertEqual(run.sceneID(at: .battle), "ancient_tomb")
            XCTAssertEqual(run.sceneID(), try region(run).scene)
        }
    }

    func testThePavilionShowsItsSceneUntilItCloses() throws {
        var run = Run.scenario(content, round: content.roundsPerRegion + 1) { $0.pavilion = [offer("rusty_jian")] }
        XCTAssertTrue(run.isPavilionOpen)
        XCTAssertEqual(run.sceneID(), content.scenes?.pavilion)
        XCTAssertEqual(run.sceneID(at: .regionMap), try region(run).scene)
        try run.passPavilion()
        XCTAssertEqual(run.sceneID(), try region(run).scene)
    }
}
