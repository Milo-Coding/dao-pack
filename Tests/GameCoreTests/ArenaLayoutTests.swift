import XCTest
@testable import GameCore

/// Where everyone stands in the battle arena (GDD 14ag).
final class ArenaLayoutTests: XCTestCase {
    let content = TestContent.shipped
    let sheets = try! SheetIndex.load(from: TestContent.directory)
    /// Arenas on phones, a tablet, a short window and a wide one.
    let sizes: [(Double, Double)] = [(398, 555), (343, 380), (358, 540), (736, 700), (480, 400), (560, 330)]

    func subject(_ id: String) throws -> ArenaLayout.Subject {
        let enemy = try XCTUnwrap(content.enemy(id), id)
        return .init(name: enemy.name, sheet: try XCTUnwrap(sheets.characters[enemy.spriteID ?? id], id), enemy: enemy)
    }

    var hero: ArenaLayout.Subject { .init(name: "Wandering Swordswoman", sheet: sheets.characters["cultivator_sword"]) }

    func layout(_ ids: [String], _ size: (Double, Double) = (398, 555), deaths: [Int?]? = nil) throws -> ArenaLayout {
        ArenaLayout(width: size.0, height: size.1, cultivator: hero, enemies: try ids.map(subject), deaths: deaths ?? ids.map { _ in nil })
    }

    var fights: [[String]] {
        content.regions.flatMap { $0.fights.flatMap { $0 } + $0.endlessGroups + [[$0.boss], [$0.endlessBoss]] }
    }

    func testEveryFightStandsOnTheGroundInsideTheArenaWithNamesClearOfEachOther() throws {
        for size in sizes {
            for ids in fights {
                let falls = ids.indices.map { Optional(100 + 100 * $0) }
                let layout = try layout(ids, size, deaths: falls)
                for tick in [0.0] + falls.dropLast().map({ Double($0! + 50) }) {
                    let now = layout.moment(at: tick)
                    let up = now.enemies.indices.filter { Double(falls[$0]!) > tick }.map { now.enemies[$0] }
                    let all = [now.cultivator] + up
                    for p in all {
                        // Every Scene's ground starts by 214 of its 400 rows.
                        XCTAssertGreaterThan(p.footY, size.1 * 0.6, "\(ids) \(size)")
                        XCTAssertLessThanOrEqual(p.footY, size.1 * 0.851, "\(ids) \(size)")
                        XCTAssertGreaterThanOrEqual(p.bodyLeft, 0, "\(ids) \(size)")
                        XCTAssertLessThanOrEqual(p.bodyRight, size.0, "\(ids) \(size)")
                        XCTAssertGreaterThanOrEqual(p.labelBottom, ArenaLayout.labelHeight, "\(ids) \(size)")
                    }
                    // The fallen lie inside the arena, behind everyone who still stands.
                    for i in ids.indices where Double(falls[i]!) <= tick {
                        let p = now.enemies[i], s = try subject(ids[i]), pixel = p.art / Double(s.artSize), half = Double(s.frameSize) / 2
                        XCTAssertGreaterThanOrEqual(p.x + (half - Double(s.fallen[2])) * pixel, 0, "\(ids) \(size)")
                        XCTAssertLessThanOrEqual(p.x + (half - Double(s.fallen[0])) * pixel, size.0, "\(ids) \(size)")
                        XCTAssertGreaterThan(p.footY, size.1 * 0.6, "\(ids) \(size)")
                        for q in up { XCTAssertLessThan(p.footY, q.footY, "\(ids) \(size)") }
                    }
                    for (i, p) in all.enumerated() {
                        for q in all.dropFirst(i + 1) {
                            let clear = abs(p.labelX - q.labelX) >= (p.labelWidth + q.labelWidth) / 2 || abs(p.labelBottom - q.labelBottom) >= ArenaLayout.labelHeight
                            XCTAssertTrue(clear, "\(ids) \(size) at \(tick)")
                        }
                    }
                }
            }
        }
    }

    func testTheFrontEnemyIsNearestAndThoseBehindAreSmaller() throws {
        let now = try layout(["lesser_imp", "lesser_imp", "lesser_imp"]).moment(at: 0).enemies
        XCTAssertGreaterThan(now[0].footY, now[1].footY)
        XCTAssertGreaterThan(now[1].footY, now[2].footY)
        XCTAssertGreaterThan(now[0].art, now[1].art)
        XCTAssertGreaterThan(now[1].art, now[2].art)
        XCTAssertLessThan(now[0].footX, min(now[1].footX, now[2].footX))
    }

    func testThoseBehindStepForwardAndTheFallenMovesBack() throws {
        let layout = try layout(["lesser_imp", "lesser_imp", "lesser_imp"], deaths: [40, nil, nil])
        let before = layout.moment(at: 39.9).enemies, during = layout.moment(at: 43).enemies, after = layout.moment(at: 46).enemies
        XCTAssertEqual(before, layout.moment(at: 0).enemies)
        XCTAssertEqual(after[1].footX, before[0].footX, accuracy: 0.001)
        XCTAssertEqual(after[1].footY, before[0].footY, accuracy: 0.001)
        XCTAssertEqual(after[1].art, before[0].art, accuracy: 0.001)
        XCTAssertEqual(after[2].footY, before[1].footY, accuracy: 0.001)
        XCTAssertTrue(during[1].footY > before[1].footY && during[1].footY < after[1].footY)
        // The one who fell takes the place at the back, and its name goes.
        XCTAssertEqual(after[0].footY, before[2].footY, accuracy: 0.001)
        XCTAssertEqual(after[0].art, before[2].art, accuracy: 0.001)
        XCTAssertTrue(during[0].footY < before[0].footY && during[0].footY > after[0].footY)
        XCTAssertEqual(after[0].labelOpacity, 0)
        XCTAssertEqual(after[1].labelOpacity, 1)
    }

    func testEachOfTheFallenGivesUpItsPlaceInTurn() throws {
        let layout = try layout(["lesser_imp", "lesser_imp", "lesser_imp"], deaths: [40, 80, 120])
        let start = layout.moment(at: 0).enemies.map(\.footY)
        func feet(_ tick: Double) -> [Double] { layout.moment(at: tick).enemies.map(\.footY) }
        for (tick, spots) in [(60.0, [2, 0, 1]), (100, [2, 1, 0]), (140, [2, 1, 0])] {
            for (foot, spot) in zip(feet(tick), spots) { XCTAssertEqual(foot, start[spot], accuracy: 0.001, "at \(tick)") }
        }
    }

    func testAnEnemyBehindThatFallsFirstLeavesTheFrontOneInPlace() throws {
        let layout = try layout(["kui", "fang_wolf"], deaths: [nil, 10])
        XCTAssertEqual(layout.moment(at: 0).enemies[0].footX, layout.moment(at: 30).enemies[0].footX)
    }

    func testNothingJumpsAsTheTicksPass() throws {
        // Two falls so close that the second comes while the others are still stepping up.
        let layout = try layout(["weeping_ghost", "spirit_wisp", "lesser_imp"], deaths: [20, 23, nil])
        var last = layout.moment(at: 0)
        for step in 1...800 {
            let now = layout.moment(at: Double(step) * 0.05)
            for (a, b) in zip([last.cultivator] + last.enemies, [now.cultivator] + now.enemies) {
                XCTAssertLessThan(abs(a.x - b.x) + abs(a.y - b.y) + abs(a.labelBottom - b.labelBottom), 8, "step \(step)")
            }
            last = now
        }
    }

    func testBossesLoomAndSpiritsHover() throws {
        for region in content.regions {
            for id in [region.boss, region.endlessBoss] {
                let now = try layout([id]).moment(at: 0)
                XCTAssertEqual(now.enemies[0].art / now.cultivator.art, 1.5, accuracy: 0.001, id)
            }
        }
        let ghost = try layout(["weeping_ghost"]).moment(at: 0).enemies[0], boar = try layout(["wild_boar"]).moment(at: 0).enemies[0]
        XCTAssertGreaterThan(ghost.bob, 0)
        XCTAssertEqual(boar.bob, 0)
        // The boar's lowest pixel is on the ground.
        let sheet = try XCTUnwrap(sheets.characters["wild_boar"]), pixel = boar.art / Double(sheet.artSize)
        XCTAssertEqual(boar.y + (Double(sheet.body![3]) - Double(sheet.frameSize) / 2) * pixel, boar.footY, accuracy: 0.001)
    }

    func testDeathsComeFromTheReport() throws {
        var run = Run.scenario(content, round: 1)
        let report = try run.fight()
        let deaths = ArenaLayout.deaths(in: report)
        XCTAssertEqual(deaths.count, report.enemies.count)
        for (i, tick) in deaths.enumerated() {
            for event in report.events { if let tick, event.tick < tick { XCTAssertGreaterThan(event.enemyHealth[i], 0) } }
        }
    }
}
