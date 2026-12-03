import XCTest
@testable import GameCore

/// Skins (GDD 14y): a new outfit for one Cultivator, bought with Insight in the Wardrobe and
/// equipped one per Cultivator. Cosmetic only.
final class SkinTests: XCTestCase {
    let content = TestContent.library

    func rich(_ insight: Int = 500) -> MetaProgress {
        var meta = MetaProgress()
        meta.insight = insight
        return meta
    }

    func library(skins: [SkinDefinition]) -> ContentLibrary {
        ContentLibrary(items: content.items, enemies: content.enemies, regions: content.regions,
                       boons: content.boons, paths: content.paths, cosmetics: content.cosmetics,
                       recipes: content.recipes, patterns: content.patterns, encounters: content.encounters,
                       cultivators: content.cultivators, skins: skins, balance: content.balance)
    }

    // MARK: Content

    /// Every Skin belongs to a real Cultivator. A Cultivator may have any number of Skins (GDD 14z, M39).
    func testEverySkinBelongsToARealCultivator() {
        XCTAssertFalse(content.skins.isEmpty)
        for s in content.skins {
            XCTAssertGreaterThan(s.price, 0, s.id)
            XCTAssertNotNil(content.cultivator(s.cultivator), s.id)
        }
    }

    /// No Skin count is required: a Cultivator with none, or with two, is valid content (GDD 14z, M39).
    func testACultivatorMayHaveZeroOrManySkins() {
        let disciple = content.skins(cultivator: "sword_disciple")
        let second = SkinDefinition(id: "sword_disciple_second", cultivator: "sword_disciple", name: "X",
                                    flavor: "", sprite: content.skins.first { $0.cultivator != "sword_disciple" }!.sprite,
                                    price: 60)
        let others = content.skins.filter { $0.cultivator != "sword_disciple" && $0.sprite != second.sprite }
        let withTwo = library(skins: others + disciple + [second])
        XCTAssertEqual(withTwo.skins(cultivator: "sword_disciple").count, 2)
        XCTAssertFalse(withTwo.validate().contains { $0.contains("Skin") }, "\(withTwo.validate())")

        let withNone = library(skins: content.skins.filter { $0.cultivator != "sword_disciple" })
        XCTAssertTrue(withNone.skins(cultivator: "sword_disciple").isEmpty)
        XCTAssertFalse(withNone.validate().contains { $0.contains("Skin") }, "\(withNone.validate())")
    }

    func testSkinContentIsValidated() {
        let skins = content.skins + [
            SkinDefinition(id: "nobody_skin", cultivator: "nobody", name: "X", flavor: "", sprite: "x1", price: 60),
            SkinDefinition(id: "free_skin", cultivator: "sword_disciple", name: "X", flavor: "", sprite: "x2", price: 0),
            SkinDefinition(id: "same_sheet", cultivator: "sword_disciple", name: "X", flavor: "", sprite: "cultivator_sword", price: 60),
            SkinDefinition(id: "sword_disciple_maple", cultivator: "sword_disciple", name: "X", flavor: "", sprite: "x3", price: 60),
        ]
        let problems = library(skins: skins).validate()
        XCTAssertTrue(problems.contains("nobody_skin: unknown Cultivator nobody"), "\(problems)")
        XCTAssertTrue(problems.contains("free_skin: price must be positive"), "\(problems)")
        XCTAssertTrue(problems.contains { $0.hasPrefix("same_sheet: a Skin needs its own sheet") }, "\(problems)")
        XCTAssertTrue(problems.contains("Duplicate Skin ids"), "\(problems)")
    }

    // MARK: Buying and equipping

    func testANewPlayerWearsEveryCultivatorsOwnLook() {
        let meta = MetaProgress()
        for c in content.cultivators {
            XCTAssertNil(meta.activeSkin(cultivator: c, content: content), c.id)
            XCTAssertEqual(meta.sprite(c, content: content), c.sprite)
        }
    }

    func testBuyingCostsInsightAndEquipsAnOwnedCultivatorsSkinAtOnce() throws {
        var meta = rich(100)
        try meta.buy(skin: "sword_disciple_maple", content: content)
        XCTAssertEqual(meta.insight, 40)
        let disciple = content.cultivator("sword_disciple")!
        XCTAssertEqual(meta.activeSkin(cultivator: disciple, content: content)?.id, "sword_disciple_maple")
        XCTAssertEqual(meta.sprite(disciple, content: content), "skin_sword_disciple_maple")
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "skin_sword_disciple_maple")
    }

    func testBuyingNeedsEnoughInsightAndOnlyOnce() throws {
        var meta = rich(59)
        XCTAssertThrowsError(try meta.buy(skin: "sword_disciple_maple", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notEnoughInsight)
        }
        meta.insight = 200
        try meta.buy(skin: "sword_disciple_maple", content: content)
        XCTAssertThrowsError(try meta.buy(skin: "sword_disciple_maple", content: content)) {
            XCTAssertEqual($0 as? MetaError, .alreadyUnlocked)
        }
        XCTAssertThrowsError(try meta.buy(skin: "no_such_skin", content: content)) {
            XCTAssertEqual($0 as? MetaError, .unknownSkin)
        }
        XCTAssertEqual(meta.insight, 140)
    }

    func testAnUnownedCultivatorsSkinIsWornOnceTheyAreBought() throws {
        var meta = rich(200)
        try meta.buy(skin: "sword_wanderer_night_rain", content: content)
        let wanderer = content.cultivator("sword_wanderer")!
        XCTAssertTrue(meta.owns(content.skin("sword_wanderer_night_rain")!))
        XCTAssertNil(meta.activeSkin(cultivator: wanderer, content: content))
        XCTAssertThrowsError(try meta.equip(skin: "sword_wanderer_night_rain", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notOwned)
        }
        try meta.buy(cultivator: "sword_wanderer", content: content)
        XCTAssertEqual(meta.sprite(wanderer, content: content), "skin_sword_wanderer_night_rain")
    }

    func testAnUnboughtSkinCannotBeEquipped() {
        var meta = rich()
        XCTAssertThrowsError(try meta.equip(skin: "sword_disciple_maple", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notOwned)
        }
    }

    func testUnequippingGoesBackToTheOwnLook() throws {
        var meta = rich()
        try meta.buy(skin: "sword_disciple_maple", content: content)
        meta.unequipSkin(cultivator: "sword_disciple")
        XCTAssertEqual(meta.sprite(content.cultivator("sword_disciple")!, content: content), "cultivator_sword")
        XCTAssertNil(meta.skinsEquipped)
    }

    func testASkinOnTheWrongCultivatorIsIgnored() throws {
        var meta = rich()
        try meta.buy(skin: "sword_disciple_maple", content: content)
        meta.skinsEquipped = ["mage_disciple": "sword_disciple_maple"]
        XCTAssertNil(meta.activeSkin(cultivator: content.cultivator("mage_disciple")!, content: content))
        XCTAssertEqual(meta.cultivatorSprite(path: "mage", content: content), "cultivator_mage")
    }

    // MARK: Saves

    func testSkinsSurviveASave() throws {
        var meta = rich()
        try meta.buy(skin: "sword_disciple_maple", content: content)
        let back = try MetaSave.decode(MetaSave.encode(meta))
        XCTAssertEqual(back.skinsOwned, ["sword_disciple_maple"])
        XCTAssertEqual(back.skinsEquipped, ["sword_disciple": "sword_disciple_maple"])
        XCTAssertNil(back.ownedCultivators)
    }

    func testASaveWithoutSkinsLoads() throws {
        var json = try JSONSerialization.jsonObject(with: MetaSave.encode(MetaProgress())) as! [String: Any]
        var inner = json["meta"] as! [String: Any]
        inner["skinsOwned"] = nil
        inner["skinsEquipped"] = nil
        json["meta"] = inner
        let meta = try MetaSave.decode(JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(meta.skinsOwned)
    }
}
