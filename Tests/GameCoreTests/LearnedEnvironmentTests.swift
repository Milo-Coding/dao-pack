import XCTest
@testable import GameCore

/// The Learned Play Style's step mode (GDD 14aa, M46 step 1): recorded actions replay to the
/// same Run, every action the masks allow is accepted, and the shop's action cap always leaves
/// a way to Fight.
final class LearnedEnvironmentTests: XCTestCase {
    let content = TestContent.library

    /// Plays from `seed` by picking uniformly among what the masks allow, with the Run's own
    /// kind of seeded generator (never the system one).
    func randomRollout(seed: UInt64, pathID: String, maxSteps: Int = 20_000,
                       visit: (LearnedEnvironment) -> Void = { _ in }) throws -> LearnedEnvironment {
        var env = LearnedEnvironment(content: content, seed: seed, pathID: pathID)
        var rng = SeededGenerator(seed: seed ^ 0xABCD)
        var steps = 0
        while !env.isDone {
            visit(env)
            let picks = env.pickMask().enumerated().filter(\.element).map(\.offset)
            XCTAssertFalse(picks.isEmpty, "no pick open at Round \(env.run.state.round), phase \(env.run.state.phase)")
            guard !picks.isEmpty else { break }
            let pick = picks[Int.random(in: 0..<picks.count, using: &rng)]
            var target: Int?
            if env.space.pick(pick)!.needsTarget {
                let targets = env.targetMask(pick: pick).enumerated().filter(\.element).map(\.offset)
                XCTAssertFalse(targets.isEmpty, "pick \(pick) has no target")
                guard !targets.isEmpty else { break }
                target = targets[Int.random(in: 0..<targets.count, using: &rng)]
            }
            try env.step(pick: pick, target: target)
            steps += 1
            XCTAssertLessThan(steps, maxSteps, "the Run does not end")
            if steps >= maxSteps { break }
        }
        return env
    }

    // MARK: Replay

    /// The AutoPlayer's recorded actions, applied to a new Run from the same seed, give the
    /// same Run.
    func testRecordedAutoPlayerRunReplays() throws {
        for (path, style, through) in [("sword", PlayStyle.expert, nil), ("mage", PlayStyle.novice, 6)] as [(String, PlayStyle, Int?)] {
            var observer = NoObserver()
            let played = AutoPlayer.play(content: content, seed: 7, pathID: path, throughRound: through, style: style,
                                         recordActions: true, observer: &observer)
            let log = try XCTUnwrap(played.actionLog)
            XCTAssertFalse(log.isEmpty)
            var replay = Run(content: content, seed: 7, pathID: path)
            for action in log { try replay.apply(action) }
            XCTAssertEqual(replay.state, played.state, path)
        }
    }

    /// The same actions taken through the environment's picks and targets: each one is open in
    /// the masks, and the Run comes out the same as the play loop's.
    func testEnvironmentReplaysTheAutoPlayer() throws {
        for (seed, path) in [(UInt64(3), "sword"), (11, "alchemy")] {
            var observer = NoObserver()
            let played = AutoPlayer.play(content: content, seed: seed, pathID: path, recordActions: true, observer: &observer)
            let log = try XCTUnwrap(played.actionLog)
            var env = LearnedEnvironment(content: content, seed: seed, pathID: path, shopActionCap: nil)
            var reference = Run(content: content, seed: seed, pathID: path)
            var total = 0.0
            for action in log {
                guard !env.isDone else { break }
                let encoded = try XCTUnwrap(env.encode(action), "\(action) has no pick")
                XCTAssertTrue(env.pickMask()[encoded.pick], "\(action) is masked")
                if let target = encoded.target {
                    XCTAssertTrue(env.targetMask(pick: encoded.pick)[target], "\(action)'s target is masked")
                }
                total += try env.step(pick: encoded.pick, target: encoded.target).reward
                try reference.apply(action)
                XCTAssertEqual(env.run.state, reference.state, "\(action)")
            }
            let expected = Double(env.run.roundsCleared) * LearnedEnvironment.defaultRoundReward + (env.run.hasWon ? 1 : 0)
            XCTAssertEqual(total, expected, accuracy: 1e-9)
            XCTAssertTrue(env.isDone)
            XCTAssertEqual(env.run.hasWon, played.hasWon)
        }
    }

    /// The heuristic Expert's demonstration fits the learner's cap, each step's pick and target
    /// are open in the state before it, and it ends where the Expert's own Run ends.
    func testExpertDemonstrationMatchesTheExpertsRun() throws {
        for (seed, path) in [(UInt64(4), "mage"), (9, "formation")] {
            let demo = LearnedDemonstration(content: content, seed: seed, pathID: path)
            var observer = NoObserver()
            let played = AutoPlayer.play(content: content, seed: seed, pathID: path, observer: &observer)
            XCTAssertTrue(demo.complete, path)
            XCTAssertEqual(demo.won, played.hasWon, path)
            var env = try XCTUnwrap(demo.steps.first?.before)
            var total = 0.0
            for step in demo.steps {
                XCTAssertTrue(step.before.pickMask()[step.pick])
                if let target = step.target { XCTAssertTrue(step.before.targetMask(pick: step.pick)[target]) }
                XCTAssertEqual(step.before.run.state, env.run.state)
                total += try env.step(pick: step.pick, target: step.target).reward
            }
            XCTAssertEqual(total, demo.steps.map(\.reward).reduce(0, +), accuracy: 1e-12)
            XCTAssertEqual(env.run.state.round, played.state.round, path)
        }
    }

    // MARK: Masks

    /// A player who takes any open action never has it refused, always has one open, and
    /// reaches the end of the Run.
    func testEveryMaskedActionIsAccepted() throws {
        for (seed, path) in [(UInt64(1), "sword"), (2, "alchemy"), (3, "mage"), (4, "formation"), (5, "sword"), (6, "mage")] {
            let env = try randomRollout(seed: seed, pathID: path)
            XCTAssertTrue(env.isDone, "\(path) seed \(seed)")
        }
    }

    /// A random player dies early, so this walks the Expert's whole Run (shops, Encounters,
    /// Breakthroughs, the Treasure Pavilion) and at every step tries other open actions on a
    /// copy: each must be accepted.
    func testOpenActionsAreAcceptedThroughAWholeRun() throws {
        var observer = NoObserver()
        let played = AutoPlayer.play(content: content, seed: 5, pathID: "mage", recordActions: true, observer: &observer)
        var env = LearnedEnvironment(content: content, seed: 5, pathID: "mage", shopActionCap: nil)
        var rng = SeededGenerator(seed: 77)
        var phases: Set<String> = []
        var tried = 0
        for action in try XCTUnwrap(played.actionLog) {
            guard !env.isDone else { break }
            phases.insert("\(env.run.state.phase)".components(separatedBy: "(").first!)
            let picks = env.pickMask().enumerated().filter(\.element).map(\.offset)
            for pick in picks.shuffled(using: &rng).prefix(4) {
                let targets: [Int?] = env.space.pick(pick)!.needsTarget
                    ? env.targetMask(pick: pick).enumerated().filter(\.element).map(\.offset).shuffled(using: &rng).prefix(3).map { $0 }
                    : [nil]
                for target in targets {
                    var copy = env
                    XCTAssertNoThrow(try copy.step(pick: pick, target: target), "pick \(pick) target \(String(describing: target))")
                    tried += 1
                }
            }
            let encoded = try XCTUnwrap(env.encode(action))
            try env.step(pick: encoded.pick, target: encoded.target)
        }
        XCTAssertTrue(phases.isSuperset(of: ["shop", "encounter", "breakthrough"]), "\(phases)")
        XCTAssertGreaterThan(tried, 500)
    }

    func testSameSeedSameRollout() throws {
        var first: [LearnedObservation] = []
        var second: [LearnedObservation] = []
        _ = try randomRollout(seed: 9, pathID: "formation") { first.append($0.observation()) }
        _ = try randomRollout(seed: 9, pathID: "formation") { second.append($0.observation()) }
        XCTAssertEqual(first, second)
    }

    /// After the cap, only Fight stays open from a Legal Arrangement.
    func testCapLeavesOnlyFight() throws {
        var env = LearnedEnvironment(content: content, seed: 1)
        XCTAssertTrue(env.run.state.backpack.isLegal)
        for _ in 0..<LearnedEnvironment.defaultShopActionCap {
            try env.step(pick: env.space.index(of: .seal(0)))
        }
        XCTAssertTrue(env.capReached)
        let open = env.pickMask().enumerated().filter(\.element).map(\.offset)
        XCTAssertEqual(open, [env.space.fightPick])
    }

    /// After the cap with an illegal arrangement, the illegal Item can still be sold or
    /// stored, so a Fight is always reachable.
    func testCapWithIllegalArrangementAllowsClearing() throws {
        var env = LearnedEnvironment(content: content, seed: 1)
        let slot = try XCTUnwrap(env.run.offers.indices.first { env.run.canAfford(slot: $0) })
        // (0, 0) is a locked corner, so this buy leaves the arrangement illegal.
        let target = env.space.index(of: .place(Cell(0, 0), rotation: 0))
        XCTAssertTrue(env.targetMask(pick: env.space.index(of: .offer(slot)))[target])
        try env.step(pick: env.space.index(of: .offer(slot)), target: target)
        XCTAssertFalse(env.run.state.backpack.isLegal)
        while !env.capReached { try env.step(pick: env.space.index(of: .seal(slot == 0 ? 1 : 0))) }
        let mask = env.pickMask()
        XCTAssertFalse(mask[env.space.fightPick])
        let illegal = try XCTUnwrap(env.run.state.backpack.illegalItemIDs.first)
        let k = try XCTUnwrap(env.owned.firstIndex { $0.id == illegal })
        let pick = env.space.index(of: .owned(k))
        XCTAssertTrue(mask[pick])
        let targets = env.targetMask(pick: pick).enumerated().filter(\.element).map(\.offset)
        XCTAssertEqual(Set(targets), [env.space.storageTarget, env.space.sellTarget])
        try env.step(pick: pick, target: env.space.sellTarget)
        XCTAssertTrue(env.pickMask()[env.space.fightPick])
    }

    func testMaskedActionIsRefusedAndChangesNothing() throws {
        var env = LearnedEnvironment(content: content, seed: 1)
        let before = env.run.state
        XCTAssertThrowsError(try env.step(pick: env.space.boonBase)) { XCTAssertEqual($0 as? LearnedError, .masked) }
        XCTAssertThrowsError(try env.step(pick: env.space.index(of: .offer(0)))) { XCTAssertEqual($0 as? LearnedError, .targetMissing) }
        XCTAssertEqual(env.run.state, before)
    }

    // MARK: Observation

    /// Every observation has the sizes the field lists give, whatever the phase.
    func testObservationShape() throws {
        let space = LearnedSpace(content: content)
        let global = LearnedObservation.globalFields(space).count
        var phases: Set<String> = []
        _ = try randomRollout(seed: 4, pathID: "alchemy") { env in
            let o = env.observation()
            XCTAssertEqual(o.global.count, global)
            XCTAssertEqual(o.tokens.count, env.tokenCount)
            XCTAssertTrue(o.tokens.allSatisfy { $0.count == LearnedObservation.tokenFields.count })
            XCTAssertEqual(o.enemies.count, LearnedObservation.enemySlots)
            XCTAssertTrue(o.enemies.allSatisfy { $0.count == LearnedObservation.enemyFields.count })
            XCTAssertEqual(o.grid.count, space.cells * LearnedObservation.gridFields.count)
            XCTAssertTrue((o.global + o.tokens.flatMap { $0 } + o.grid).allSatisfy(\.isFinite))
            phases.insert("\(env.run.state.phase)".components(separatedBy: "(").first!)
        }
        XCTAssertTrue(phases.contains("shop"))
    }

    /// Observation version 2 shows the rules that work through other Items (M46 step 4): Echo
    /// Scroll fires adjacent scrolls, Arcane Focus boosts adjacent scrolls, and together they
    /// are a Recipe. Version 1 showed Echo Scroll as a scroll with no damage.
    func testObservationShowsRulesThatWorkThroughOtherItems() throws {
        var env = LearnedEnvironment(content: content, seed: 1, pathID: "mage")
        let all = (0..<7).flatMap { row in (0..<6).map { Cell($0, row) } }
        var backpack = Backpack(columns: 6, rows: 7, unlocked: Set(all))
        func put(_ id: Int, _ itemID: String, _ cell: Cell) throws {
            let def = try XCTUnwrap(content.item(itemID))
            try backpack.place(PlacedItem(id: id, itemID: itemID, footprint: def.footprint, origin: cell))
        }
        try put(9001, "echo_scroll", Cell(1, 1))
        try put(9002, "fireball_scroll", Cell(1, 2))  // below Echo Scroll
        try put(9003, "arcane_focus", Cell(4, 5))     // far from both
        env.run.state.backpack = backpack
        let o = env.observation()
        let fields = LearnedObservation.tokenFields
        func token(_ id: Int) throws -> [String: Double] {
            let k = try XCTUnwrap(env.owned.firstIndex { $0.id == id })
            return Dictionary(uniqueKeysWithValues: zip(fields, o.tokens[env.space.offerSlots + k]))
        }
        let echo = try token(9001), fireball = try token(9002), focus = try token(9003)

        XCTAssertEqual(echo["effectTag_scroll"], 1)
        XCTAssertEqual(fireball["effectTag_scroll"], 0)
        XCTAssertEqual(echo["liveReachOut"], 0.2, "Echo Scroll fires the one scroll beside it")
        XCTAssertEqual(fireball["liveReachIn"], 0.2)
        XCTAssertEqual(focus["aura_adjacent"], 1)
        XCTAssertEqual(focus["auraTag_scroll"], 1)
        XCTAssertEqual(try XCTUnwrap(focus["auraStat_power"]), 0.2, accuracy: 1e-9)
        XCTAssertEqual(focus["liveReachOut"], 0, "nothing sits beside Arcane Focus")
        XCTAssertEqual(echo["partnerOwned"], 1, "Arcane Focus is owned")
        XCTAssertEqual(focus["partnerOwned"], 1, "Echo Scroll is owned")
        XCTAssertEqual(fireball["partnerOwned"], 0)
        XCTAssertGreaterThan(try XCTUnwrap(echo["recipeVessel"]), 0)
        XCTAssertGreaterThan(try XCTUnwrap(focus["recipeReagent"]), 0)
        XCTAssertEqual(try XCTUnwrap(echo["recipeResultTier"]), 2.0 / 6, accuracy: 1e-9, "Resonance Focus is Tier 2")
    }

    /// Owned token k is owned pick k, so the network can point at the Item it means.
    func testOwnedTokensFollowPickOrder() throws {
        var env = LearnedEnvironment(content: content, seed: 2)
        let slot = try XCTUnwrap(env.run.offers.indices.first { env.run.canAfford(slot: $0) })
        try env.step(pick: env.space.index(of: .offer(slot)), target: env.space.index(of: .place(Cell(1, 2), rotation: 0)))
        let o = env.observation()
        let itemField = LearnedObservation.tokenFields.firstIndex(of: "item")!
        for (k, item) in env.owned.enumerated() {
            let token = o.tokens[env.space.offerSlots + k]
            XCTAssertEqual(token[itemField], Double(env.space.itemIDs.firstIndex(of: item.itemID)! + 1))
        }
    }
}
