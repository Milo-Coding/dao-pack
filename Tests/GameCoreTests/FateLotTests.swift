import XCTest
@testable import GameCore

/// Fate Lots (GDD 14ad, M49c): a Sect's own draw of Cultivators, Skins and Immortal Jade, paid with
/// Insight, with a pity rule and duplicates turned into Jade.
final class FateLotTests: XCTestCase {
    let content = TestContent.library
    var config: FateLotConfig { content.balance.fateLot! }

    /// Every Sect unlocked, with plenty of Insight.
    func player(insight: Int = 10_000, state: UInt64 = 7) -> MetaProgress {
        var meta = MetaProgress()
        meta.insight = insight
        meta.bossesDefeated = 1_000
        meta.fateLotState = state
        return meta
    }

    func testTheContentHasTheDecidedNumbers() {
        XCTAssertEqual(config.price, 10)
        XCTAssertEqual(config.cultivatorPercent, 10)
        XCTAssertEqual(config.skinPercent, 30)
        XCTAssertEqual(config.pity, 10)
        XCTAssertEqual(config.duplicateSkinJade, 20)
        XCTAssertEqual(config.duplicateCultivatorJade, 40)
    }

    func testThePoolIsTheSectsOwnCultivatorsAndSkins() {
        let meta = MetaProgress()
        for path in content.paths where !content.cultivators(path: path.id).isEmpty {
            let cultivators = meta.fateLotCultivators(path: path.id, content: content)
            XCTAssertFalse(cultivators.isEmpty, path.id)
            XCTAssertTrue(cultivators.allSatisfy { $0.path == path.id && !$0.isDisciple }, path.id)
            let skins = meta.fateLotSkins(path: path.id, content: content)
            XCTAssertTrue(skins.allSatisfy { content.cultivator($0.cultivator)?.path == path.id }, path.id)
        }
    }

    func testADrawCostsInsightUnlessFree() throws {
        var meta = player(insight: 15)
        try meta.drawFateLot(path: "sword", content: content)
        XCTAssertEqual(meta.insight, 5)
        XCTAssertThrowsError(try meta.drawFateLot(path: "sword", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notEnoughInsight)
        }
        meta.freeFateLots = 2
        try meta.drawFateLot(path: "sword", content: content)
        XCTAssertEqual(meta.insight, 5, "a free Fate Lot is used first")
        XCTAssertEqual(meta.freeFateLots, 1)
        try meta.drawFateLot(path: "sword", content: content)
        XCTAssertNil(meta.freeFateLots)
    }

    func testALockedSectCannotBeDrawn() {
        var meta = MetaProgress()
        meta.insight = 100
        let locked = content.paths.first { !meta.isUnlocked($0) }!
        XCTAssertFalse(meta.canDrawFateLot(path: locked.id, content: content))
        XCTAssertThrowsError(try meta.drawFateLot(path: locked.id, content: content)) {
            XCTAssertEqual($0 as? MetaError, .pathLocked)
        }
        XCTAssertEqual(meta.insight, 100, "a refused draw costs nothing")
        XCTAssertTrue(meta.canDrawFateLot(path: "sword", content: content))
    }

    func testTheSameStateGivesTheSameDraws() throws {
        var a = player(state: 42), b = player(state: 42)
        for _ in 0..<30 {
            XCTAssertEqual(try a.drawFateLot(path: "sword", content: content),
                           try b.drawFateLot(path: "sword", content: content))
        }
        XCTAssertEqual(a, b)
    }

    func testTheGeneratorStateSurvivesASave() throws {
        var meta = player(state: 99)
        try meta.drawFateLot(path: "sword", content: content)
        var back = try MetaSave.decode(MetaSave.encode(meta))
        XCTAssertEqual(back.fateLotState, meta.fateLotState)
        XCTAssertEqual(back.fateLotPity, meta.fateLotPity)
        XCTAssertEqual(try back.drawFateLot(path: "sword", content: content),
                       try meta.drawFateLot(path: "sword", content: content))
    }

    func testTheTenthDrawWithoutACultivatorGivesOne() throws {
        for seed in UInt64(0)..<40 {
            var meta = player(state: seed)
            var without = 0
            for _ in 0..<60 {
                let result = try meta.drawFateLot(path: "mage", content: content)
                if case .cultivator = result.prize {
                    without = 0
                } else {
                    without += 1
                    XCTAssertLessThan(without, config.pity, "seed \(seed)")
                }
                XCTAssertEqual(meta.fateLotsWithoutCultivator(path: "mage"), without)
            }
        }
    }

    func testPityIsCountedPerSect() throws {
        var meta = player()
        meta.fateLotPity = ["sword": config.pity - 1]
        XCTAssertEqual(meta.fateLotsUntilPity(path: "sword", content: content), 1)
        XCTAssertEqual(meta.fateLotsUntilPity(path: "mage", content: content), config.pity)
        let result = try meta.drawFateLot(path: "sword", content: content)
        guard case .cultivator = result.prize else { return XCTFail("pity gives a Cultivator") }
        XCTAssertEqual(meta.fateLotsWithoutCultivator(path: "sword"), 0)
    }

    func testANewCultivatorOrSkinIsOwnedAndADuplicateBecomesJade() throws {
        var meta = player()
        var seenCultivator = false, seenSkin = false, seenDuplicate = false
        for _ in 0..<400 {
            let jadeBefore = meta.jade
            let ownedBefore = meta
            let result = try meta.drawFateLot(path: "alchemy", content: content)
            switch result.prize {
            case .cultivator(let id, let duplicate):
                seenCultivator = true
                let cultivator = content.cultivator(id)!
                XCTAssertEqual(cultivator.path, "alchemy")
                XCTAssertTrue(meta.owns(cultivator))
                XCTAssertEqual(duplicate, ownedBefore.owns(cultivator) ? config.duplicateCultivatorJade : nil)
                if duplicate != nil { seenDuplicate = true }
            case .skin(let id, let duplicate):
                seenSkin = true
                let skin = content.skin(id)!
                XCTAssertTrue(meta.owns(skin))
                XCTAssertEqual(duplicate, ownedBefore.owns(skin) ? config.duplicateSkinJade : nil)
            case .jade(let amount):
                XCTAssertTrue((config.jadeMin...config.jadeMax).contains(amount))
            }
            XCTAssertEqual(meta.jade - jadeBefore, result.prize.jade)
        }
        XCTAssertTrue(seenCultivator && seenSkin && seenDuplicate)
    }

    func testADrawnSkinIsWornByItsOwnedCultivator() throws {
        var meta = player()
        meta.ownedCultivators = Set(content.cultivators.map(\.id))
        for _ in 0..<200 {
            if case .skin(let id, nil) = try meta.drawFateLot(path: "formation", content: content).prize {
                let skin = content.skin(id)!
                XCTAssertEqual(meta.activeSkin(cultivator: content.cultivator(skin.cultivator)!, content: content)?.id, id)
                return
            }
        }
        XCTFail("no new Skin in 200 draws")
    }

    func testTheOddsAreRoughlyAsSet() throws {
        var meta = player(state: 2026)
        var cultivators = 0, skins = 0, jade = 0
        let draws = 4_000
        meta.freeFateLots = draws
        for _ in 0..<draws {
            switch try meta.drawFateLot(path: "sword", content: content).prize {
            case .cultivator: cultivators += 1
            case .skin: skins += 1
            case .jade: jade += 1
            }
        }
        // Pity lifts Cultivators a little above their 10%.
        XCTAssertTrue((0.10...0.16).contains(Double(cultivators) / Double(draws)), "\(cultivators)")
        XCTAssertTrue((0.25...0.33).contains(Double(skins) / Double(draws)), "\(skins)")
        XCTAssertTrue((0.52...0.62).contains(Double(jade) / Double(draws)), "\(jade)")
    }

    func testBadFateLotNumbersAreCaught() {
        var balance = content.balance
        balance.fateLot?.cultivatorPercent = 80
        balance.fateLot?.jadeMax = 1
        let bad = ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions,
                                 boons: content.boons, paths: content.paths, cosmetics: content.cosmetics,
                                 recipes: content.recipes, patterns: content.patterns, encounters: content.encounters,
                                 cultivators: content.cultivators, skins: content.skins, balance: balance)
        let problems = bad.validate()
        XCTAssertTrue(problems.contains("Fate Lot: Cultivator and Skin percents must be 0 to 100 together"), "\(problems)")
        XCTAssertTrue(problems.contains("Fate Lot: Jade from 1 up, min at most max"), "\(problems)")
    }
}
