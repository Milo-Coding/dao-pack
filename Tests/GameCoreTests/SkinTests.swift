import XCTest
@testable import GameCore

/// Skins (GDD 14y): a new outfit for one Cultivator, bought with Immortal Jade (GDD 14ad) in the Wardrobe and
/// equipped one per Cultivator. Cosmetic only.
final class SkinTests: XCTestCase {
    let content = TestContent.library

    /// Holds `amount` of both Insight (for Cultivators) and Immortal Jade (for Skins).
    func rich(_ amount: Int = 500) -> MetaProgress {
        var meta = MetaProgress()
        meta.insight = amount
        meta.jade = amount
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

    func testBuyingCostsJadeAndEquipsAnOwnedCultivatorsSkinAtOnce() throws {
        var meta = rich(100)
        try meta.buy(skin: "sword_disciple_maple", content: content)
        XCTAssertEqual(meta.jade, 40)
        XCTAssertEqual(meta.insight, 100, "Skins no longer cost Insight")
        let disciple = content.cultivator("sword_disciple")!
        XCTAssertEqual(meta.activeSkin(cultivator: disciple, content: content)?.id, "sword_disciple_maple")
        XCTAssertEqual(meta.sprite(disciple, content: content), "skin_sword_disciple_maple")
        XCTAssertEqual(meta.cultivatorSprite(path: "sword", content: content), "skin_sword_disciple_maple")
    }

    func testBuyingNeedsEnoughJadeAndOnlyOnce() throws {
        var meta = rich(59)
        meta.insight = 1000
        XCTAssertThrowsError(try meta.buy(skin: "sword_disciple_maple", content: content)) {
            XCTAssertEqual($0 as? MetaError, .notEnoughJade)
        }
        meta.jade = 200
        try meta.buy(skin: "sword_disciple_maple", content: content)
        XCTAssertThrowsError(try meta.buy(skin: "sword_disciple_maple", content: content)) {
            XCTAssertEqual($0 as? MetaError, .alreadyUnlocked)
        }
        XCTAssertThrowsError(try meta.buy(skin: "no_such_skin", content: content)) {
            XCTAssertEqual($0 as? MetaError, .unknownSkin)
        }
        XCTAssertEqual(meta.jade, 140)
    }

    /// GDD 14af: no buying a Skin for a Cultivator the player does not own.
    func testAnUnownedCultivatorsSkinCannotBeBought() throws {
        var meta = rich(200)
        let skin = content.skin("sword_wanderer_night_rain")!
        XCTAssertTrue(meta.isLocked(skin, content: content))
        XCTAssertFalse(meta.isLocked(content.skin("sword_disciple_maple")!, content: content))
        XCTAssertThrowsError(try meta.buy(skin: skin.id, content: content)) {
            XCTAssertEqual($0 as? MetaError, .notOwned)
        }
        XCTAssertEqual(meta.jade, 200)
        XCTAssertFalse(meta.owns(skin))

        try meta.buy(cultivator: "sword_wanderer", content: content)
        XCTAssertFalse(meta.isLocked(skin, content: content))
        try meta.buy(skin: skin.id, content: content)
        XCTAssertEqual(meta.jade, 200 - skin.price)
        XCTAssertEqual(meta.sprite(content.cultivator("sword_wanderer")!, content: content), skin.sprite)
    }

    /// A Fate Lot can still give a Skin before its Cultivator; it stays owned and waits for them.
    func testASkinWonBeforeItsCultivatorIsWornOnceTheyAreBought() throws {
        var meta = rich(200)
        meta.skinsOwned = ["sword_wanderer_night_rain"]
        XCTAssertFalse(meta.isLocked(content.skin("sword_wanderer_night_rain")!, content: content))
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

    // MARK: Backpack themes (GDD 14ad, M49b)

    func testAThemeIsBoughtWithJadeOnce() throws {
        let theme = content.cosmetics.first { !$0.starting }!
        var meta = MetaProgress()
        meta.jade = 29
        XCTAssertThrowsError(try meta.buy(cosmetic: theme.id, content: content)) {
            XCTAssertEqual($0 as? MetaError, .notEnoughJade)
        }
        meta.jade = 40
        try meta.buy(cosmetic: theme.id, content: content)
        XCTAssertEqual(meta.jade, 10)
        XCTAssertTrue(meta.owns(theme))
        try meta.select(cosmetic: theme.id, content: content)
        XCTAssertThrowsError(try meta.buy(cosmetic: theme.id, content: content)) {
            XCTAssertEqual($0 as? MetaError, .alreadyUnlocked)
        }
        let starting = content.cosmetics.first(where: \.starting)!
        XCTAssertThrowsError(try meta.buy(cosmetic: starting.id, content: content)) {
            XCTAssertEqual($0 as? MetaError, .alreadyUnlocked)
        }
        XCTAssertThrowsError(try meta.buy(cosmetic: "no_such_theme", content: content)) {
            XCTAssertEqual($0 as? MetaError, .unknownCosmetic)
        }
    }

    func testJadeSurvivesASaveAndAnOldSaveHasNone() throws {
        XCTAssertEqual(MetaProgress().jade, 0)
        var meta = MetaProgress()
        meta.earnJade(25)
        XCTAssertEqual(try MetaSave.decode(MetaSave.encode(meta)).jade, 25)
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
