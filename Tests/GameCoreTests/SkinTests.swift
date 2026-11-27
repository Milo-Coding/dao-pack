import XCTest
@testable import GameCore

/// Skins (GDD 14s): bought with Insight in the Wardrobe, equipped per Path, cosmetic only.
final class SkinTests: XCTestCase {
    let content = TestContent.library

    func testEveryPathHasADefaultSkinDrawnWithItsCultivator() {
        for path in content.paths {
            let skins = content.skins(path: path.id)
            XCTAssertEqual(skins.first?.isDefault, true, path.id)
            XCTAssertEqual(skins.first?.sprite, SpriteSheet.cultivatorID(path: path.id))
            XCTAssertEqual(skins.filter(\.isDefault).count, 1, path.id)
        }
    }

    func testEveryPathHasABuyableSkin() {
        for path in content.paths {
            XCTAssertTrue(content.skins(path: path.id).contains { !$0.isDefault }, path.id)
        }
    }

    func testANewPlayerWearsTheDefault() {
        let meta = MetaProgress()
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "cultivator_sword")
        XCTAssertTrue(meta.owns(content.skin("sword_default")!))
        XCTAssertFalse(meta.owns(content.skin("sword_wanderer")!))
    }

    func testBuyingCostsInsightAndOwnsTheSkin() throws {
        var meta = MetaProgress()
        meta.insight = 100
        try meta.buy(skin: "sword_wanderer", content: content)
        XCTAssertEqual(meta.insight, 20)
        XCTAssertTrue(meta.owns(content.skin("sword_wanderer")!))
        XCTAssertThrowsError(try meta.buy(skin: "sword_wanderer", content: content)) {
            XCTAssertEqual($0 as? MetaError, .alreadyUnlocked)
        }
    }

    func testBuyingNeedsEnoughInsight() {
        var meta = MetaProgress()
        meta.insight = 79
        XCTAssertThrowsError(try meta.buy(skin: "sword_wanderer", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notEnoughInsight)
        }
        XCTAssertEqual(meta.insight, 79)
    }

    func testADefaultSkinCannotBeBought() {
        var meta = MetaProgress()
        meta.insight = 100
        XCTAssertThrowsError(try meta.buy(skin: "sword_default", content: content))
        XCTAssertThrowsError(try meta.buy(skin: "no_such_skin", content: content)) {
            XCTAssertEqual($0 as? MetaError, .unknownSkin)
        }
    }

    func testEquippingChangesTheCultivatorSprite() throws {
        var meta = MetaProgress()
        meta.insight = 80
        try meta.buy(skin: "sword_wanderer", content: content)
        try meta.equip(skin: "sword_wanderer", content: content)
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "skin_sword_wanderer")
        // Other Paths keep their own look.
        XCTAssertEqual(meta.cultivatorSprite(path: "alchemy", content: content), "cultivator_alchemy")
        try meta.equip(skin: "sword_default", content: content)
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "cultivator_sword")
        XCTAssertNil(meta.equippedSkins)
    }

    func testAnUnownedSkinCannotBeEquipped() {
        var meta = MetaProgress()
        XCTAssertThrowsError(try meta.equip(skin: "sword_wanderer", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notOwned)
        }
    }

    func testALockedPathsSkinCanBeBoughtButEquipsOnlyOnceThePathUnlocks() throws {
        var meta = MetaProgress()
        meta.insight = 80
        try meta.buy(skin: "formation_array_master", content: content)
        XCTAssertThrowsError(try meta.equip(skin: "formation_array_master", content: content)) {
            XCTAssertEqual($0 as? MetaError, .pathLocked)
        }
        meta.bossesDefeated = content.path("formation")!.unlockAfterBosses
        try meta.equip(skin: "formation_array_master", content: content)
        XCTAssertEqual(meta.cultivatorSprite(path: "formation", content: content), "skin_formation_array_master")
    }

    func testAnEquippedSkinThatIsNoLongerValidFallsBackToTheDefault() {
        var meta = MetaProgress()
        meta.equippedSkins = ["sword": "sword_wanderer", "mage": "alchemy_refiner"]
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "cultivator_sword", "not owned")
        meta.ownedSkins = ["alchemy_refiner"]
        XCTAssertEqual(meta.cultivatorSprite(path: "mage", content: content), "cultivator_mage", "another Path's Skin")
    }

    func testSkinsSurviveASaveAndOldSavesLoadWithout() throws {
        var meta = MetaProgress()
        meta.insight = 80
        try meta.buy(skin: "sword_wanderer", content: content)
        try meta.equip(skin: "sword_wanderer", content: content)
        let loaded = try MetaSave.decode(MetaSave.encode(meta))
        XCTAssertEqual(loaded, meta)

        var json = try JSONSerialization.jsonObject(with: MetaSave.encode(MetaProgress())) as! [String: Any]
        var inner = json["meta"] as! [String: Any]
        inner.removeValue(forKey: "ownedSkins")
        inner.removeValue(forKey: "equippedSkins")
        json["meta"] = inner
        let old = try MetaSave.decode(JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.cultivatorSprite(path: "sword", content: content), "cultivator_sword")
    }

    func testSkinContentIsValidated() {
        let library = TestContent.library
        var skins = library.skins
        skins.append(SkinDefinition(id: "sword_extra", path: "sword", name: "X", flavor: "", sprite: "cultivator_sword"))
        skins.append(SkinDefinition(id: "ghost", path: "nowhere", name: "X", flavor: "", sprite: "x", unlockCost: 0))
        let bad = ContentLibrary(items: library.items, enemies: library.enemies, regions: library.regions,
                                 boons: library.boons, paths: library.paths, cosmetics: library.cosmetics,
                                 recipes: library.recipes, patterns: library.patterns, encounters: library.encounters,
                                 skins: skins, balance: library.balance)
        let problems = bad.validate()
        XCTAssertTrue(problems.contains("sword: needs exactly one default Skin"), "\(problems)")
        XCTAssertTrue(problems.contains("ghost: unknown Path nowhere"))
        XCTAssertTrue(problems.contains("ghost: unlockCost must be positive"))
    }
}
