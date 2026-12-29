import XCTest
@testable import GameCore

/// Innates (GDD 14y): each Cultivator's one special ability, written as Boon-style modifiers.
final class InnateTests: XCTestCase {
    let fire = item("ember", element: .fire, cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.5)])
    let metal = item("blade", element: .metal, cooldown: 1.0, effects: [.init(kind: .damage, amount: 0.5)])

    func battle(_ items: [ItemDefinition], innate: [BoonModifier], seed: UInt64 = 1,
                enemies: [EnemyDefinition] = [enemy("dummy", health: 400, attack: 0)]) -> BattleReport {
        let content = TestContent.custom(items: items, enemies: enemies)
        var pack = open()
        for (i, def) in items.enumerated() { try! pack.place(placed(i + 1, def, at: Cell(i, 0))) }
        let modifiers = RunModifiers(path: nil, boons: [], innate: InnateDefinition(name: "Test", text: "", modifiers: innate),
                                     balance: content.balance)
        return BattleSimulator.run(backpack: pack, content: content, pathID: "none", modifiers: modifiers,
                                   health: 100, enemyIDs: enemies.map(\.id), round: 1, seed: seed)
    }

    func statusEver(_ r: BattleReport, _ status: StatusKind) -> Bool {
        r.events.contains { $0.enemyStatus(status, 0) > 0 }
    }

    // MARK: Element power

    func testElementPowerBoostsOnlyThatElement() {
        let content = TestContent.custom(items: [fire, metal])
        var pack = open()
        try! pack.place(placed(1, fire, at: Cell(0, 0)))
        try! pack.place(placed(2, metal, at: Cell(2, 0)))
        var m = RunModifiers()
        m.apply(BoonModifier(kind: .elementPower, amount: 50, element: .fire))
        let analysis = BuildAnalysis(backpack: pack, content: content, pathID: "none", modifiers: m)
        let power = Dictionary(uniqueKeysWithValues: analysis.items.map { ($0.definition.id, $0.powerPercent) })
        XCTAssertEqual(power["ember"], 50)
        XCTAssertEqual(power["blade"], 0)
    }

    // MARK: Opening Status

    func testOpeningStatusIsOnTheFrontEnemyFromTheStart() {
        let r = battle([metal], innate: [BoonModifier(kind: .openingStatus, amount: 3, status: .poison)],
                       enemies: [enemy("a", health: 400, attack: 0), enemy("b", health: 400, attack: 0)])
        XCTAssertEqual(r.events.first?.enemyStatus(.poison, 0), 3)
        XCTAssertEqual(r.events.first?.enemyStatus(.poison, 1), 0, "only the front enemy")
    }

    func testOpeningBurnBurns() {
        let short = [enemy("dummy", health: 60, attack: 0)]
        let none = battle([metal], innate: [], enemies: short)
        let burned = battle([metal], innate: [BoonModifier(kind: .openingStatus, amount: 5, status: .burn)], enemies: short)
        XCTAssertGreaterThan(burned.events.first?.enemyBurn?.first ?? 0, 0)
        XCTAssertLessThan(burned.ticks, none.ticks, "the burn ends the fight sooner")
    }

    func testTheDebriefNamesTheInnateForItsOpeningStatus() {
        let content = TestContent.custom(items: [metal])
        let weakened = battle([metal], innate: [BoonModifier(kind: .openingStatus, amount: 4, status: .weaken)],
                              enemies: [enemy("dummy", health: 60, attack: 20)])
        XCTAssertGreaterThan(weakened.contributions[BattleSimulator.innateSource]?.prevented ?? 0, 0)
        XCTAssertEqual(weakened.sourceName(BattleSimulator.innateSource, content: content), "Test")
        XCTAssertEqual(weakened.sourceName(1, content: content), content.item("blade")?.name)

        let burned = battle([metal], innate: [BoonModifier(kind: .openingStatus, amount: 30, status: .burn)],
                            enemies: [enemy("dummy", health: 60, attack: 0)])
        XCTAssertTrue(burned.endNote.contains("Test dealt the most damage"), burned.endNote)
    }

    func testTheDebriefCreditsEachStartingShield() {
        let flag = item("flag", type: .flag, trigger: .passive, effects: [])
        let foe = enemy("dummy", health: 400, attack: 200)
        let content = TestContent.custom(items: [flag], enemies: [foe])
        let bell = BoonDefinition(id: "bell", name: "Bell", text: "", modifiers: [BoonModifier(kind: .startShield, amount: 20)])
        let wall = InnateDefinition(name: "Wall", text: "", modifiers: [BoonModifier(kind: .startShield, amount: 15)])
        var pack = open()
        try! pack.place(placed(1, flag, at: Cell(0, 0)))
        let modifiers = RunModifiers(path: nil, boons: [bell], innate: wall, balance: content.balance)
        let r = BattleSimulator.run(backpack: pack, content: content, pathID: "none", modifiers: modifiers,
                                    health: 100, enemyIDs: ["dummy"], round: 1)
        let prevented = Dictionary(uniqueKeysWithValues: r.contributions.map { (r.sourceName($0.key, content: content), $0.value.prevented) })
        XCTAssertEqual(prevented, ["Wall": 15, "Bell": 20])
        XCTAssertEqual(r.events.first?.cultivatorShield, 35, "the total is unchanged")
    }

    // MARK: Chance on hit

    func testACertainChanceOnHitAlwaysApplies() {
        let r = battle([metal], innate: [BoonModifier(kind: .hitStatus, amount: 100, status: .chill, stacks: 2)])
        let firstHit = r.events.first { if case .itemFired = $0.kind { return true } else { return false } }!
        XCTAssertEqual(firstHit.enemyStatus(.chill, 0), 2)
    }

    func testChanceOnHitHonorsItsElement() {
        let r = battle([metal], innate: [BoonModifier(kind: .hitStatus, amount: 100, element: .fire, status: .chill, stacks: 2)])
        XCTAssertFalse(statusEver(r, .chill), "a Metal Item never chills")
        let f = battle([fire], innate: [BoonModifier(kind: .hitStatus, amount: 100, element: .fire, status: .chill, stacks: 2)])
        XCTAssertTrue(statusEver(f, .chill))
    }

    func testChanceOnHitIsSeeded() {
        let innate = [BoonModifier(kind: .hitStatus, amount: 30, status: .weaken, stacks: 1)]
        XCTAssertEqual(battle([metal], innate: innate, seed: 4), battle([metal], innate: innate, seed: 4))
        /// The firings whose hit put weaken on: the weaken count rose at that event.
        func landed(_ r: BattleReport) -> [Int] {
            var last = 0, ticks: [Int] = []
            for e in r.events {
                let now = e.enemyStatus(.weaken, 0)
                if case .itemFired = e.kind, now > last { ticks.append(e.tick) }
                last = now
            }
            return ticks
        }
        let rolls = (UInt64(1)...8).map { landed(battle([metal], innate: innate, seed: $0)) }
        XCTAssertGreaterThan(Set(rolls).count, 1, "different seeds roll differently")
        let fired = battle([metal], innate: innate, seed: 4).events.filter { if case .itemFired = $0.kind { return true } else { return false } }.count
        XCTAssertTrue(rolls.allSatisfy { !$0.isEmpty && $0.count < fired }, "30% lands sometimes, not every time")
    }

    // MARK: In a Run and in content

    func testARunUsesItsCultivatorsInnate() {
        let base = TestContent.library
        let cultivators = base.cultivators.map { c -> CultivatorDefinition in
            var c = c
            if c.id == "sword_wanderer" {
                c.innate = InnateDefinition(name: "Rain", text: "Water Items gain +20% power.",
                                            modifiers: [BoonModifier(kind: .elementPower, amount: 20, element: .water)])
            }
            return c
        }
        let lib = ContentLibrary(items: base.items, enemies: base.enemies, regions: base.regions, boons: base.boons,
                                 paths: base.paths, cosmetics: base.cosmetics, recipes: base.recipes, patterns: base.patterns,
                                 encounters: base.encounters, cultivators: cultivators, balance: base.balance)
        XCTAssertEqual(Run(content: lib, seed: 1, pathID: "sword", cultivatorID: "sword_wanderer").modifiers.elementPower[.water], 20)
        XCTAssertNil(Run(content: lib, seed: 1, pathID: "sword").modifiers.elementPower[.water])
    }

    func testBadInnatesAreCaught() {
        let bad: [BoonModifier] = [
            BoonModifier(kind: .elementPower, amount: 10),
            BoonModifier(kind: .hitStatus, amount: 150, status: .burn, stacks: 1),
            BoonModifier(kind: .hitStatus, amount: 20, status: .burn),
            BoonModifier(kind: .openingStatus, amount: 0, status: .chill),
        ]
        XCTAssertEqual(bad.flatMap(\.problems), ["elementPower needs an element", "hitStatus needs a chance from 1 to 100",
                                                 "hitStatus needs a status and positive stacks",
                                                 "openingStatus needs a status and positive stacks"])
    }

    // MARK: Start cells

    func testTheSatchelScholarStartsWithTheRowAboveUnlocked() throws {
        let content = TestContent.library
        let row = (1...4).map { Cell($0, 1) }
        let scholar = Run(content: content, seed: 1, pathID: "mage", cultivatorID: "mage_satchel_scholar")
        let disciple = Run(content: content, seed: 1, pathID: "mage")
        XCTAssertTrue(row.allSatisfy(scholar.state.backpack.isUnlocked))
        XCTAssertFalse(row.contains(where: disciple.state.backpack.isUnlocked))
        XCTAssertEqual(scholar.state.backpack.unlocked.count, disciple.state.backpack.unlocked.count + 4)
        XCTAssertTrue(Set(scholar.buyableCells).isDisjoint(with: row), "unlocked cells are not for sale")
        XCTAssertTrue(scholar.buyableCells.contains(Cell(1, 0)), "the row above them goes on sale")
        XCTAssertEqual(scholar.state.cellsBought, 0)
        XCTAssertEqual(scholar.cellPrice, disciple.cellPrice, "free cells do not raise the price")
        let stats = content.forCultivator(content.cultivator("mage_satchel_scholar")).startingStats(pathID: "mage")
        XCTAssertEqual(stats.startingCells.count, 16, "the Stats tab shows them as starting cells")
        XCTAssertEqual(stats.buyableCells.count, 16, "and no longer as cells to buy")
    }

    func testStartCellsMustBeBuyableAndOnlyOnInnates() {
        XCTAssertEqual(BoonModifier(kind: .startCells, amount: 0).problems, ["startCells needs cells"])
        let base = TestContent.library
        let cultivators = base.cultivators.map { c -> CultivatorDefinition in
            var c = c
            if c.id == "mage_satchel_scholar" {
                c.innate?.modifiers = [BoonModifier(kind: .startCells, amount: 1, cells: [Cell(2, 3)])]
            }
            return c
        }
        let boons = base.boons + [BoonDefinition(id: "free_room", name: "X", text: "", path: nil,
                                                 modifiers: [BoonModifier(kind: .startCells, amount: 1, cells: [Cell(1, 1)])])]
        let lib = ContentLibrary(items: base.items, enemies: base.enemies, regions: base.regions, boons: boons,
                                 paths: base.paths, cosmetics: base.cosmetics, recipes: base.recipes, patterns: base.patterns,
                                 encounters: base.encounters, cultivators: cultivators, skins: base.skins, balance: base.balance)
        let problems = lib.validate()
        XCTAssertTrue(problems.contains("mage_satchel_scholar: start cell [2, 3] is not a buyable cell"), "\(problems)")
        XCTAssertTrue(problems.contains("free_room: startCells is for Innates only"), "\(problems)")
    }

    // MARK: The Attuned Play Style

    func run(_ cultivatorID: String) -> Run {
        Run(content: TestContent.library, seed: 1, pathID: "sword", cultivatorID: cultivatorID)
    }

    func testAttunedFavorsWhatTheInnateBoosts() {
        // An Element boost favors that Element.
        XCTAssertTrue(AutoPlayer.innateBoosts("ghost_needle", run: run("sword_wanderer")))
        XCTAssertFalse(AutoPlayer.innateBoosts("rusty_jian", run: run("sword_wanderer")))
        // A Type boost, such as the Sword Disciple's, favors that Type.
        XCTAssertTrue(AutoPlayer.innateBoosts("rusty_jian", run: run("sword_disciple")))
        XCTAssertFalse(AutoPlayer.innateBoosts("sword_scripture", run: run("sword_disciple")))
        // A chance on hit favors the Items that can roll it: hits of the right Type.
        XCTAssertTrue(AutoPlayer.innateBoosts("rusty_jian", run: run("sword_blind_elder")))
        XCTAssertFalse(AutoPlayer.innateBoosts("sword_scripture", run: run("sword_blind_elder")))
        // An opening Status works whatever the Backpack holds, so it favors nothing.
        XCTAssertFalse(AutoPlayer.innateBoosts("rusty_jian", run: run("sword_flying_prodigy")))
    }

    func testAttunedIsExpertPlusTheInnate() {
        var expert = PlayStyle.attuned
        expert.id = "expert"
        expert.name = "Expert"
        expert.innateGainFactor = 1
        XCTAssertEqual(expert, .expert, "Attuned differs from Expert only in leaning toward the Innate")
        XCTAssertGreaterThan(PlayStyle.attuned.innateGainFactor, 1)
    }
}
