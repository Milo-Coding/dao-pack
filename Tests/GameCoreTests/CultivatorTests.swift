import XCTest
@testable import GameCore

/// Cultivators (GDD 14y): named heroes, 4 per Sect, each with their own starting numbers.
/// Disciples are owned from the start; the others are bought with Insight on Cultivator Select.
final class CultivatorTests: XCTestCase {
    let content = TestContent.library

    /// The library with `id`'s stats replaced, for testing stat differences.
    func library(_ id: String, stats: CultivatorStats) -> ContentLibrary {
        let cultivators = content.cultivators.map { c -> CultivatorDefinition in
            var c = c
            if c.id == id { c.stats = stats }
            return c
        }
        return ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions,
                              boons: content.boons, paths: content.paths, cosmetics: content.cosmetics,
                              recipes: content.recipes, patterns: content.patterns, encounters: content.encounters,
                              cultivators: cultivators, balance: content.balance)
    }

    // MARK: Content

    /// Four Cultivators a Sect, and a fifth for Mage, the Satchel Scholar (GDD 14y).
    func testEveryPathHasItsCultivatorsLedByItsDisciple() {
        for path in content.paths {
            let cultivators = content.cultivators(path: path.id)
            XCTAssertEqual(cultivators.count, path.id == "mage" ? 5 : 4, path.id)
            XCTAssertEqual(cultivators.first?.id, CultivatorDefinition.discipleID(path: path.id))
            XCTAssertEqual(cultivators.first?.sprite, SpriteSheet.cultivatorID(path: path.id))
            XCTAssertEqual(cultivators.filter(\.isDisciple).count, 1, path.id)
        }
    }

    func testCultivatorContentIsValidated() {
        var cultivators = content.cultivators
        cultivators.append(CultivatorDefinition(id: "sword_extra", path: "sword", name: "X", flavor: "", sprite: "cultivator_sword",
                                                stats: CultivatorStats(qi: 1)))
        cultivators.append(CultivatorDefinition(id: "ghost", path: "nowhere", name: "X", flavor: "", sprite: "x", unlockCost: 0))
        cultivators.append(CultivatorDefinition(id: "frail", path: "sword", name: "X", flavor: "", sprite: "x", unlockCost: 5,
                                                stats: CultivatorStats(maxHealth: -100)))
        let bad = ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions,
                                 boons: content.boons, paths: content.paths, cosmetics: content.cosmetics,
                                 recipes: content.recipes, patterns: content.patterns, encounters: content.encounters,
                                 cultivators: cultivators, balance: content.balance)
        let problems = bad.validate()
        XCTAssertTrue(problems.contains("sword: needs exactly one Disciple"), "\(problems)")
        XCTAssertTrue(problems.contains("ghost: unknown Sect nowhere"))
        XCTAssertTrue(problems.contains("ghost: unlockCost must be positive"))
        XCTAssertTrue(problems.contains("frail: stats leave a starting number at or below zero"))
        XCTAssertTrue(problems.contains("sword_extra: a Disciple has no stat differences"))
        XCTAssertTrue(problems.contains("ghost: needs an Innate"))
        XCTAssertFalse(problems.contains { $0.hasPrefix("sword_disciple") }, "the real content is valid")
    }

    // MARK: Buying and choosing

    func testANewPlayerOwnsOnlyTheDisciples() {
        let meta = MetaProgress()
        XCTAssertEqual(meta.lastCultivator(path: "sword", content: content)?.id, "sword_disciple")
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "cultivator_sword")
        XCTAssertTrue(meta.owns(content.cultivator("sword_disciple")!))
        XCTAssertFalse(meta.owns(content.cultivator("sword_wanderer")!))
        XCTAssertEqual(meta.ownedCultivators(path: "sword", content: content).map(\.id), ["sword_disciple"])
    }

    func testBuyingCostsInsightAndOwnsTheCultivator() throws {
        var meta = MetaProgress()
        meta.insight = 100
        try meta.buy(cultivator: "sword_wanderer", content: content)
        XCTAssertEqual(meta.insight, 20)
        XCTAssertTrue(meta.owns(content.cultivator("sword_wanderer")!))
        XCTAssertThrowsError(try meta.buy(cultivator: "sword_wanderer", content: content)) {
            XCTAssertEqual($0 as? MetaError, .alreadyUnlocked)
        }
    }

    func testBuyingNeedsEnoughInsight() {
        var meta = MetaProgress()
        meta.insight = 79
        XCTAssertThrowsError(try meta.buy(cultivator: "sword_wanderer", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notEnoughInsight)
        }
        XCTAssertEqual(meta.insight, 79)
    }

    func testADiscipleCannotBeBought() {
        var meta = MetaProgress()
        meta.insight = 100
        XCTAssertThrowsError(try meta.buy(cultivator: "sword_disciple", content: content))
        XCTAssertThrowsError(try meta.buy(cultivator: "no_such_cultivator", content: content)) {
            XCTAssertEqual($0 as? MetaError, .unknownCultivator)
        }
    }

    func testALockedPathsCultivatorsAreNotForSale() throws {
        var meta = MetaProgress()
        meta.insight = 80
        XCTAssertThrowsError(try meta.buy(cultivator: "formation_array_master", content: content)) {
            XCTAssertEqual($0 as? MetaError, .pathLocked)
        }
        XCTAssertEqual(meta.insight, 80)
        meta.bossesDefeated = content.path("formation")!.unlockAfterBosses
        try meta.buy(cultivator: "formation_array_master", content: content)
    }

    func testEachPathRemembersItsLastCultivator() throws {
        var meta = MetaProgress()
        meta.insight = 80
        try meta.buy(cultivator: "sword_wanderer", content: content)
        try meta.choose(cultivator: "sword_wanderer", content: content)
        XCTAssertEqual(meta.lastCultivator(path: "sword", content: content)?.id, "sword_wanderer")
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "skin_sword_wanderer")
        // Other Sects keep their own.
        XCTAssertEqual(meta.cultivatorSprite(path: "alchemy", content: content), "cultivator_alchemy")
        try meta.choose(cultivator: "sword_disciple", content: content)
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "cultivator_sword")
        XCTAssertNil(meta.lastCultivators)
    }

    func testAnUnownedCultivatorCannotBeChosen() {
        var meta = MetaProgress()
        XCTAssertThrowsError(try meta.choose(cultivator: "sword_wanderer", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notOwned)
        }
    }

    func testALastCultivatorThatIsNoLongerValidFallsBackToTheDisciple() {
        var meta = MetaProgress()
        meta.lastCultivators = ["sword": "sword_wanderer", "mage": "alchemy_refiner"]
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "cultivator_sword", "not owned")
        meta.ownedCultivators = ["alchemy_refiner"]
        XCTAssertEqual(meta.cultivatorSprite(path: "mage", content: content), "cultivator_mage", "another Sect's")
    }

    func testRandomCultivatorIsOwnedAndSeeded() {
        var meta = MetaProgress()
        meta.ownedCultivators = ["sword_wanderer", "sword_blind_elder"]
        var seen = Set<String>()
        for seed in UInt64(1)...40 {
            let pick = meta.randomCultivator(path: "sword", seed: seed, content: content)!
            XCTAssertTrue(meta.owns(pick))
            XCTAssertEqual(pick.path, "sword")
            XCTAssertEqual(pick, meta.randomCultivator(path: "sword", seed: seed, content: content))
            seen.insert(pick.id)
        }
        XCTAssertEqual(seen, ["sword_disciple", "sword_wanderer", "sword_blind_elder"])
    }

    // MARK: Saves

    func testCultivatorsSurviveASave() throws {
        var meta = MetaProgress()
        meta.insight = 80
        try meta.buy(cultivator: "sword_wanderer", content: content)
        try meta.choose(cultivator: "sword_wanderer", content: content)
        XCTAssertEqual(try MetaSave.decode(MetaSave.encode(meta)), meta)
    }

    func testSkinsBoughtBeforeM34BecomeCultivators() throws {
        var json = try JSONSerialization.jsonObject(with: MetaSave.encode(MetaProgress())) as! [String: Any]
        var inner = json["meta"] as! [String: Any]
        inner["ownedSkins"] = ["sword_wanderer", "mage_scholar"]
        inner["equippedSkins"] = ["sword": "sword_wanderer"]
        json["meta"] = inner
        let old = try MetaSave.decode(JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.ownedCultivators, ["sword_wanderer", "mage_scholar"])
        XCTAssertEqual(old.lastCultivator(path: "sword", content: content)?.id, "sword_wanderer")
        // Saved again, the old fields are gone.
        let again = try JSONSerialization.jsonObject(with: MetaSave.encode(old)) as! [String: Any]
        XCTAssertNil((again["meta"] as! [String: Any])["ownedSkins"])
    }

    // MARK: In a Run

    func testARunPlaysTheDiscipleUnlessToldOtherwise() {
        let run = Run(content: content, seed: 1, pathID: "mage")
        XCTAssertEqual(run.state.cultivatorID, "mage_disciple")
        XCTAssertEqual(run.cultivator?.name, "Mage Disciple")
        XCTAssertEqual(Run(content: content, seed: 1, pathID: "mage", cultivatorID: "mage_scholar").cultivator?.name,
                       "Young Scholar")
    }

    func testACultivatorsStatsChangeTheRun() {
        let stats = CultivatorStats(qi: 5, defense: -2, maxHealth: -20, spiritStones: 3, income: 2, storageSlots: 1, freeRerolls: 1)
        let lib = library("sword_wanderer", stats: stats)
        let plain = Run(content: lib, seed: 7, pathID: "sword")
        let run = Run(content: lib, seed: 7, pathID: "sword", cultivatorID: "sword_wanderer")
        let b = content.balance
        XCTAssertEqual(run.content.balance.qi, b.qi + 5)
        XCTAssertEqual(run.content.balance.defense, b.defense - 2)
        XCTAssertEqual(run.state.health, b.baseMaxHealth - 20)
        XCTAssertEqual(run.maxHealth, plain.maxHealth - 20)
        XCTAssertEqual(run.state.spiritStones, b.startingSpiritStones + 3)
        XCTAssertEqual(run.income, plain.income + 2)
        XCTAssertEqual(run.storageSlots, plain.storageSlots + 1)
        XCTAssertEqual(run.freeRerollsPerRound, plain.freeRerollsPerRound + 1)
        // A resumed Run keeps them.
        let resumed = Run(content: lib, state: try! RunSave.decode(RunSave.encode(run.state)))
        XCTAssertEqual(resumed.content.balance.qi, b.qi + 5)
        XCTAssertEqual(resumed.state.cultivatorID, "sword_wanderer")
    }

    func testQiScalesItemDamage() throws {
        let lib = library("sword_wanderer", stats: CultivatorStats(qi: lib0Qi))
        let jian = content.item("rusty_jian")!
        var pack = Backpack(columns: 6, rows: 7, unlocked: Set(content.balance.startingCells))
        try pack.place(PlacedItem(id: 1, itemID: jian.id, footprint: jian.footprint, origin: Cell(1, 2)))
        func damage(_ cultivatorID: String?) -> Int {
            let run = Run(content: lib, seed: 3, pathID: "sword", cultivatorID: cultivatorID)
            let analysis = BuildAnalysis(backpack: pack, content: run.content, pathID: "sword", modifiers: RunModifiers())
            return analysis.items[0].effects.first { $0.kind == .damage }!.amount
        }
        XCTAssertEqual(damage("sword_wanderer"), damage(nil) * 2)
    }

    /// Doubles the starting Qi.
    var lib0Qi: Double { content.balance.qi }

    func testARunSavedBeforeM34PlaysTheDisciple() throws {
        let run = Run(content: content, seed: 5, pathID: "alchemy")
        var json = try JSONSerialization.jsonObject(with: RunSave.encode(run.state)) as! [String: Any]
        var state = json["state"] as! [String: Any]
        state.removeValue(forKey: "cultivatorID")
        json["state"] = state
        let old = try RunSave.decode(JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.cultivatorID, "alchemy_disciple")
    }

    func testTheDisciplesRunIsTheSameAsBefore() {
        // A Disciple differs in no stat, so their content is untouched.
        let run = Run(content: content, seed: 11, pathID: "sword", cultivatorID: "sword_disciple")
        XCTAssertEqual(run.content.balance, content.balance)
        XCTAssertEqual(run.state.shop, Run(content: content, seed: 11, pathID: "sword").state.shop)
    }
}

/// The stat line on each Cultivator card.
final class CultivatorTextTests: XCTestCase {
    func testOnlyDifferencesAreDescribed() {
        let balance = TestContent.library.balance
        var c = CultivatorDefinition(id: "x", path: "sword", name: "X", flavor: "", sprite: "x")
        XCTAssertEqual(Describe.cultivatorStats(c, balance: balance), [])
        c.stats = CultivatorStats(qi: 2, maxHealth: -15, freeRerolls: 0)
        XCTAssertEqual(Describe.cultivatorStats(c, balance: balance),
                       ["Qi \(Int(balance.qi) + 2) (+2)", "Health \(balance.baseMaxHealth - 15) (\u{2212}15)"])
    }
}
