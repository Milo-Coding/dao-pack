import Foundation
import GameCore

/// What the Simulator does with each Run besides playing it.
struct PlayOptions: Sendable {
    var pathID = "sword"
    var style = PlayStyle.expert
    var startingItemsOnly = false
    var endless = false
    var freezeAfter: Int?
    /// Fight each battle again without each Item (GDD 14q).
    var ablate = false
    /// Also fight without each pair of these Items, for the Favorites list (GDD 14r).
    var pairIDs: Set<String> = []
    /// Keep the Run as it stands before the battle of these Rounds, for the bench (M26e).
    var snapshotRounds: Set<Int> = []
    /// Record what `score()` sees in each Item next to its Worth, to fit its weights (M26f).
    var calibrate = false
}

/// What one Run adds to the report. Runs are played in parallel, each filling its own
/// tally, and the tallies are merged in seed order so the report is the same however many
/// cores play it.
struct Tally {
    var wins = 0
    var endRound: [Int: Int] = [:]
    var battleSeconds = 0.0
    var itemDamage: [String: Int] = [:]
    var itemTotal: [String: Int] = [:]
    var itemBattles: [String: Int] = [:]
    var finalOwned: [String: Int] = [:]
    /// For --ablate: what each battle lost when one Item was taken out, by Item id.
    var marginal: [String: [Double]] = [:]
    /// What taking out two Items together lost beyond taking each out alone, by "a|b".
    var combos: [String: [Double]] = [:]
    var snapshots: [RunState] = []
    /// For --calibrate: what `score()` lost by effect kind, then the Worth lost and 1 for a hard
    /// battle (lost, or won below half health), per Item taken out.
    var samples: [[Double]] = []
    var healthAfterRound: [Int: [Int]] = [:]
    var enemyLeftOnLoss: [Int: [Double]] = [:]
    var lossNotes: [String] = []
    var cellsBought = 0
    var encounterChoices: [String: Int] = [:]
    var pavilionBuys: [String: Int] = [:]
    var pavilionVisits = 0
    var lossesByEnemy: [String: Int] = [:]

    mutating func add(_ o: Tally) {
        func sum<K>(_ a: inout [K: Int], _ b: [K: Int]) { for (k, v) in b { a[k, default: 0] += v } }
        func join<K, V>(_ a: inout [K: [V]], _ b: [K: [V]]) { for (k, v) in b { a[k, default: []] += v } }
        wins += o.wins
        sum(&endRound, o.endRound)
        battleSeconds += o.battleSeconds
        sum(&itemDamage, o.itemDamage)
        sum(&itemTotal, o.itemTotal)
        sum(&itemBattles, o.itemBattles)
        sum(&finalOwned, o.finalOwned)
        join(&marginal, o.marginal)
        join(&combos, o.combos)
        snapshots += o.snapshots
        samples += o.samples
        join(&healthAfterRound, o.healthAfterRound)
        join(&enemyLeftOnLoss, o.enemyLeftOnLoss)
        lossNotes += o.lossNotes
        cellsBought += o.cellsBought
        sum(&encounterChoices, o.encounterChoices)
        sum(&pavilionBuys, o.pavilionBuys)
        pavilionVisits += o.pavilionVisits
        sum(&lossesByEnemy, o.lossesByEnemy)
    }

    static func merged(_ tallies: [Tally]) -> Tally {
        var total = Tally()
        for t in tallies { total.add(t) }
        return total
    }
}

/// Before a battle: the ablation, pair and calibration measurements and the snapshot.
func measure(_ run: Run, _ o: PlayOptions, into t: inout Tally) {
    if o.snapshotRounds.contains(run.state.round) { t.snapshots.append(run.state) }
    guard o.ablate || o.calibrate || !o.pairIDs.isEmpty else { return }
    let fullReport = run.trialFight(run.state.backpack)
    let full = AutoPlayer.battleValue(fullReport)
    // A hard battle: lost, or won below half health. Extra damage is not wasted there.
    let hard = fullReport.outcome == .defeat || fullReport.endHealth * 2 < run.state.health
    func loss(without ids: [Int]) -> Double {
        var without = run.state.backpack
        for id in ids { _ = try? without.remove(id) }
        return full - AutoPlayer.battleValue(run.trialFight(without))
    }
    if o.ablate || o.calibrate {
        let fullParts = o.calibrate ? AutoPlayer.scoreParts(run) : []
        for placed in run.state.backpack.items {
            let lost = loss(without: [placed.id])
            if o.ablate { t.marginal[placed.itemID, default: []].append(lost) }
            if o.calibrate {
                var without = run.state.backpack
                _ = try? without.remove(placed.id)
                let parts = AutoPlayer.scoreParts(run.trying(without))
                t.samples.append(zip(fullParts, parts).map { $0 - $1 } + [lost, hard ? 1 : 0])
            }
        }
    }
    guard !o.pairIDs.isEmpty else { return }
    // One copy of each listed Item, in reading order.
    var firsts: [String: PlacedItem] = [:]
    for placed in run.state.backpack.readingOrder where o.pairIDs.contains(placed.itemID) && firsts[placed.itemID] == nil {
        firsts[placed.itemID] = placed
    }
    let ids = firsts.keys.sorted()
    let single = Dictionary(uniqueKeysWithValues: ids.map { ($0, loss(without: [firsts[$0]!.id])) })
    for (i, a) in ids.enumerated() {
        for b in ids[(i + 1)...] {
            let both = loss(without: [firsts[a]!.id, firsts[b]!.id])
            t.combos["\(a)|\(b)", default: []].append(both - single[a]! - single[b]!)
        }
    }
}

/// Plays the Run for one seed and tallies it.
func play(seed: UInt64, content: ContentLibrary, _ o: PlayOptions) -> Tally {
    var t = Tally()
    var run = Run(content: content, seed: seed, pathID: o.pathID, unlockedItemIDs: o.startingItemsOnly ? content.startingItemIDs : nil)
    var style = o.style
    while !run.isOver {
        switch run.state.phase {
        case .encounter where o.freezeAfter.map { run.state.round > $0 } ?? false:
            _ = try? run.chooseEncounterOption(.walkOn)
        case .encounter:
            let before = run
            AutoPlayer.resolveEncounter(&run)
            let name = before.activeEncounter?.name ?? "?"
            // Which option was taken: the one whose result matches.
            let taken = before.encounterOptions().first { option in
                var copy = before
                return (try? copy.chooseEncounterOption(option.choice)) != nil && copy.state == run.state
            }
            let title = taken.map { Describe.encounterOption($0, in: before).title } ?? "?"
            t.encounterChoices["\(name): \(title)", default: 0] += 1
        case .pavilion:
            break // only old saves
        case .shop where o.freezeAfter.map { run.state.round > $0 } ?? false:
            if run.isPavilionOpen { try? run.passPavilion() }
            if run.isEncounterRound { try? run.enterEncounter(); continue }
            let round = run.state.round
            measure(run, o, into: &t)
            guard let report = try? run.fight() else { break }
            t.healthAfterRound[round, default: []].append(report.endHealth)
            if report.outcome == .defeat { for id in Set(report.enemies.map(\.enemyID)) { t.lossesByEnemy[id, default: 0] += 1 } }
        case .shop:
            AutoPlayer.updateFavorites(run, &style)
            if run.isPavilionOpen {
                t.pavilionVisits += 1
                let before = Set(run.state.backpack.items.map(\.id) + run.storage.map(\.id))
                AutoPlayer.shopPavilion(&run)
                for item in run.state.backpack.items + run.storage where !before.contains(item.id) {
                    t.pavilionBuys[content.item(item.itemID)?.name ?? item.itemID, default: 0] += 1
                }
            }
            AutoPlayer.shopAndArrange(&run, style: style)
            if run.isEncounterRound { try? run.enterEncounter(); continue }
            let round = run.state.round
            measure(run, o, into: &t)
            guard let report = try? run.fight() else { break }
            for (instance, c) in report.contributions {
                guard let id = report.itemIDs[instance] else { continue }
                t.itemDamage[id, default: 0] += c.damage
                t.itemTotal[id, default: 0] += c.total
            }
            for id in Set(report.itemIDs.values) { t.itemBattles[id, default: 0] += 1 }
            t.healthAfterRound[round, default: []].append(report.endHealth)
            if report.outcome == .defeat, let last = report.events.last {
                let left = zip(last.enemyHealth, report.enemies).map { Double($0) / Double($1.maxHealth) }
                t.enemyLeftOnLoss[round, default: []].append(left.reduce(0, +) / Double(max(1, left.count)))
                t.lossNotes.append("R\(round): \(report.endNote)")
                for id in Set(report.enemies.map(\.enemyID)) { t.lossesByEnemy[id, default: 0] += 1 }
            }
        case .breakthrough(let offers):
            try? run.chooseBoon(offers.max { AutoPlayer.boonValue(run, $0) < AutoPlayer.boonValue(run, $1) }!)
        case .victory:
            if o.endless { try? run.continueEndless() } else { try? run.cashOut() }
        case .defeat, .cashedOut: break
        }
    }
    if run.hasWon { t.wins += 1 }
    t.endRound[run.state.round, default: 0] += 1
    t.battleSeconds += run.state.battleSeconds
    t.cellsBought += run.state.cellsBought
    for item in run.state.backpack.items { t.finalOwned[item.itemID, default: 0] += 1 }
    return t
}

/// Runs `body` for 0..<count on `jobs` worker threads and returns the results in order, so
/// the output is the same for any number of workers.
func parallelMap<T>(_ count: Int, jobs: Int, _ body: @escaping (Int) -> T) -> [T] {
    let box = ResultBox<T>(count)
    let group = DispatchGroup()
    for _ in 0..<max(1, min(jobs, count)) {
        group.enter()
        let worker = Thread {
            while true {
                box.lock.lock()
                let i = box.next
                box.next += 1
                box.lock.unlock()
                guard i < count else { break }
                let result = body(i)
                box.lock.lock(); box.results[i] = result; box.lock.unlock()
            }
            group.leave()
        }
        worker.stackSize = 16 << 20
        worker.start()
    }
    group.wait()
    return box.results.map { $0! }
}

/// The results of `parallelMap` and the next index to play, shared by its workers under `lock`.
final class ResultBox<T>: @unchecked Sendable {
    var results: [T?]
    var next = 0
    let lock = NSLock()
    init(_ n: Int) { results = Array(repeating: nil, count: n) }
}
