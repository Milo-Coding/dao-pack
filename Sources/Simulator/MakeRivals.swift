import Foundation
import GameCore

/// `--make-rivals` (GDD 14z, M43): writes `rivals.json`. Each Cultivator plays up to each
/// Rival Round with a fixed seed, and the Backpack they would fight with becomes their Rival
/// Backpack for that Round, so each is a build a player could have made.
///
/// Every Backpack is measured against the Novice and Expert Disciples of its Sect at the same
/// Round (`runs` seeds each). The goal is met within 5 points for the Novice and from 5
/// below for Expert. One that misses is made again at a higher strength setting: each buy is
/// picked among the top few by gain instead of always the best (`PlayStyle.topBuys`), and at
/// each setting its weakest Items are taken out one at a time, down to a floor per Round. The
/// strongest Backpack that meets the goal is kept (lowest setting, then most Items), or else
/// the nearest miss, Novice first. Rounds are made in order, so the players measured at
/// Round 9 have already fought the new Round 2 Rivals.
///
/// The goal was 60% and 85% in M43. A lost battle ends the Run, so three Rivals at 60% held
/// the Novice under 22% however easy the rest was; M44 raised it (GDD 14z).
func makeRivals(content: ContentLibrary, runs: Int, firstSeed: UInt64, jobs: Int, to file: String) {
    let noviceGoal = 0.90, expertGoal = 0.97, slack = 0.05, maxStrength = 7
    /// The most Items a Rival Backpack keeps by Round (GDD 14z: the first Rival shows only a
    /// few), and the fewest it may be cut down to.
    let itemCaps = [2: 4]
    let itemFloors = [2: 2, 9: 6, 15: 9]
    let generationSeed: UInt64 = 9_001
    var rivals: [RivalDefinition] = []
    print("\(GameCore.title) Simulator: Rival Backpacks, measured on \(runs) Runs per Disciple and Play Style from seed \(firstSeed)")
    print(String(format: "Goal: the Novice Disciple beats a Rival %.0f%%, Expert %.0f%% (%.0f points of slack)\n",
                 noviceGoal * 100, expertGoal * 100, slack * 100))

    struct Watch: AutoPlayObserver {
        let round: Int
        var run: Run?
        mutating func willFight(_ run: Run) { if run.state.round == round { self.run = run } }
    }
    func reach(_ library: ContentLibrary, round: Int, seed: UInt64, pathID: String, cultivatorID: String?,
               style: PlayStyle) -> Run? {
        var watch = Watch(round: round)
        _ = AutoPlayer.play(content: library, seed: seed, pathID: pathID, cultivatorID: cultivatorID,
                            throughRound: round, style: style, observer: &watch)
        return watch.run
    }

    for round in content.rivalRounds {
        let library = content.withRivals(rivals)
        // The Disciples of each Sect as they stand before the Rival Round's battle.
        struct Key: Hashable { var pathID: String; var novice: Bool }
        var players: [Key: [Run]] = [:]
        for path in content.paths {
            for novice in [true, false] {
                let style: PlayStyle = novice ? .novice : .expert
                players[Key(pathID: path.id, novice: novice)] = parallelMap(runs, jobs: jobs) { i in
                    reach(library, round: round, seed: firstSeed + UInt64(i), pathID: path.id, cultivatorID: nil, style: style)
                }.compactMap { $0 }
            }
        }
        func beatRate(_ loadout: RivalLoadout, pathID: String, novice: Bool) -> Double {
            let list = players[Key(pathID: pathID, novice: novice)] ?? []
            let wins = list.filter { $0.trialFight($0.state.backpack, rival: loadout).outcome == .victory }.count
            return Double(wins) / Double(max(1, list.count))
        }

        struct Made { var definition: RivalDefinition; var strength: Int; var novice: Double; var expert: Double; var met: Bool }
        let cultivators = content.cultivators
        let made = parallelMap(cultivators.count, jobs: jobs) { i -> Made? in
            let c = cultivators[i]
            var tried: [Made] = []
            for strength in 0...maxStrength {
                var style = PlayStyle.expert
                style.topBuys = 1 + strength
                style.buySeed = generationSeed &* 31 &+ UInt64(round)
                // A seed whose Run falls before the Round gives way to the next.
                var reached: Run?
                for attempt in 0..<20 where reached == nil {
                    reached = reach(library, round: round, seed: generationSeed + UInt64(attempt), pathID: c.path,
                                    cultivatorID: c.id, style: style)
                }
                guard var run = reached else { continue }
                let floor = itemFloors[round] ?? 1
                while true {
                    if run.state.backpack.items.count <= (itemCaps[round] ?? Int.max) {
                        let items = run.state.backpack.items.enumerated().map { n, p in
                            PlacedItem(id: n + 1, itemID: p.itemID, footprint: p.footprint, origin: p.origin, rotation: p.rotation)
                        }
                        let pack = Backpack(columns: run.state.backpack.columns, rows: run.state.backpack.rows,
                                            unlocked: run.state.backpack.unlocked, items: items)
                        let loadout = RivalLoadout(cultivatorID: c.id, backpack: pack)
                        let novice = beatRate(loadout, pathID: c.path, novice: true)
                        let expert = beatRate(loadout, pathID: c.path, novice: false)
                        let met = abs(novice - noviceGoal) <= slack && expert >= expertGoal - slack
                        tried.append(Made(definition: RivalDefinition(cultivator: c.id, round: round, backpack: pack),
                                          strength: strength, novice: novice, expert: expert, met: met))
                        // Fewer Items only make it weaker: stop once the Novice is past the goal.
                        if met || novice > noviceGoal + slack { break }
                    }
                    guard run.state.backpack.items.count > floor else { break }
                    // The weakest Item by the AutoPlayer's score goes first.
                    run = run.state.backpack.items.map { placed -> Run in
                        var copy = run
                        try? copy.sell(placed.id)
                        return copy
                    }.max { AutoPlayer.score($0) < AutoPlayer.score($1) }!
                }
                if tried.contains(where: \.met) { break }
            }
            // The strongest that meets the goal (tried in that order), else the nearest miss, Novice first.
            return tried.first(where: \.met) ?? tried.min {
                2 * abs($0.novice - noviceGoal) + abs($0.expert - expertGoal) < 2 * abs($1.novice - noviceGoal) + abs($1.expert - expertGoal)
            }
        }
        print("Round \(round)")
        print("  Rival                        strength  items  Novice  Expert")
        for m in made.compactMap({ $0 }) {
            rivals.append(m.definition)
            let name = m.definition.cultivator.padding(toLength: 28, withPad: " ", startingAt: 0)
            print(String(format: "  %@  %8d  %5d  %5.0f%%  %5.0f%%%@", name, m.strength, m.definition.backpack.items.count,
                         m.novice * 100, m.expert * 100, m.met ? "" : "  (misses the goal at every setting)"))
        }
        for c in content.cultivators where !made.contains(where: { $0?.definition.cultivator == c.id }) {
            print("  \(c.id): no seed reached Round \(round)")
        }
        print("")
    }
    saveRivals(rivals, to: file)
    print("Wrote \(rivals.count) Rival Backpacks to \(file)")
}

/// Writes the Rivals one per line, with every key and unlocked cell in a fixed order, so the
/// file only changes where a Backpack does.
func saveRivals(_ rivals: [RivalDefinition], to file: String) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let lines = rivals.sorted { ($0.cultivator, $0.round) < ($1.cultivator, $1.round) }.compactMap { rival -> String? in
        guard let data = try? encoder.encode(rival),
              var object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              var pack = object["backpack"] as? [String: Any], let cells = pack["unlocked"] as? [[Int]] else { return nil }
        pack["unlocked"] = cells.sorted { ($0[1], $0[0]) < ($1[1], $1[0]) }
        object["backpack"] = pack
        guard let line = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else { return nil }
        return "  " + String(decoding: line, as: UTF8.self)
    }
    try? ("[\n" + lines.joined(separator: ",\n") + "\n]\n").write(toFile: file, atomically: true, encoding: .utf8)
}
