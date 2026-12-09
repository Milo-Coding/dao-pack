import Foundation
import GameCore

/// What the Simulator does with each Run besides playing it.
struct PlayOptions: Sendable {
    var pathID = "sword"
    /// Who plays; nil plays the Sect's Disciple (GDD 14y).
    var cultivatorID: String?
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
    /// The network Learned Expert plays, when `style` is `LearnedPlayer.style` (M46).
    var learned: LearnedNetwork?
    /// Print how often each Item is fielded and the win rate with and without it (GDD 14aa).
    var picks = false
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
    /// For --picks: Runs that fielded each Item in a battle after shopping, and how many of them won.
    var runsFielded: [String: Int] = [:]
    var winsFielded: [String: Int] = [:]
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
    /// Sealed offers in the shop at each fight, summed, and the fights counted (GDD 14z, M41).
    var sealedAtFights = 0
    var fights = 0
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
        sum(&runsFielded, o.runsFielded)
        sum(&winsFielded, o.winsFielded)
        join(&marginal, o.marginal)
        join(&combos, o.combos)
        snapshots += o.snapshots
        samples += o.samples
        join(&healthAfterRound, o.healthAfterRound)
        join(&enemyLeftOnLoss, o.enemyLeftOnLoss)
        lossNotes += o.lossNotes
        cellsBought += o.cellsBought
        sealedAtFights += o.sealedAtFights
        fights += o.fights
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
    func loss(without ids: [Int]) -> Double { AutoPlayer.worthLost(run, full: full, without: ids) }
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

/// Plays the Run for one seed and tallies it. The AutoPlayer plays; this only counts.
func play(seed: UInt64, content: ContentLibrary, _ o: PlayOptions) -> Tally {
    var counter = Counter(options: o, content: content)
    let run: Run
    if o.style.id == LearnedPlayer.style.id, let network = o.learned {
        do {
            run = try LearnedPlayer.play(network: network, content: content, seed: seed, pathID: o.pathID,
                                         cultivatorID: o.cultivatorID, observer: &counter)
        } catch {
            print("Learned Expert could not play seed \(seed): \(error)")
            exit(1)
        }
    } else {
        run = AutoPlayer.play(content: content, seed: seed, pathID: o.pathID, cultivatorID: o.cultivatorID,
                              endless: o.endless, style: o.style,
                              unlockedItemIDs: o.startingItemsOnly ? content.startingItemIDs : nil,
                              freezeAfter: o.freezeAfter, observer: &counter)
    }
    var t = counter.tally
    if run.hasWon { t.wins += 1 }
    t.endRound[run.state.round, default: 0] += 1
    t.battleSeconds += run.state.battleSeconds
    t.cellsBought += run.state.cellsBought
    for item in run.state.backpack.items { t.finalOwned[item.itemID, default: 0] += 1 }
    for id in counter.fielded {
        t.runsFielded[id, default: 0] += 1
        if run.hasWon { t.winsFielded[id, default: 0] += 1 }
    }
    return t
}

/// Counts what happens in one Run as the AutoPlayer plays it.
struct Counter: AutoPlayObserver {
    let options: PlayOptions
    let content: ContentLibrary
    var tally = Tally()
    /// Items fielded in this Run's battles after shopping.
    var fielded: Set<String> = []

    mutating func willFight(_ run: Run) {
        tally.fights += 1
        tally.sealedAtFights += run.state.shop.compactMap { $0 }.filter(\.isSealed).count
        measure(run, options, into: &tally)
    }

    mutating func didFight(_ report: BattleReport, round: Int, shopped: Bool) {
        if shopped {
            for (instance, c) in report.contributions {
                guard let id = report.itemIDs[instance] else { continue }
                tally.itemDamage[id, default: 0] += c.damage
                tally.itemTotal[id, default: 0] += c.total
            }
            for id in Set(report.itemIDs.values) { tally.itemBattles[id, default: 0] += 1 }
            fielded.formUnion(report.itemIDs.values)
        }
        tally.healthAfterRound[round, default: []].append(report.endHealth)
        guard report.outcome == .defeat else { return }
        if shopped, let last = report.events.last {
            let left = zip(last.enemyHealth, report.enemies).map { Double($0) / Double($1.maxHealth) }
            tally.enemyLeftOnLoss[round, default: []].append(left.reduce(0, +) / Double(max(1, left.count)))
            tally.lossNotes.append("R\(round): \(report.endNote)")
        }
        for id in Set(report.enemies.map(\.enemyID)) { tally.lossesByEnemy[id, default: 0] += 1 }
    }

    mutating func didChoose(_ choice: EncounterChoice, before: Run) {
        let name = before.activeEncounter?.name ?? "?"
        let title = before.encounterOptions().first { $0.choice == choice }
            .map { Describe.encounterOption($0, in: before).title } ?? "?"
        tally.encounterChoices["\(name): \(title)", default: 0] += 1
    }

    mutating func didVisitPavilion(before: Run, after: Run) {
        tally.pavilionVisits += 1
        let had = Set(before.state.backpack.items.map(\.id) + before.storage.map(\.id))
        for item in after.state.backpack.items + after.storage where !had.contains(item.id) {
            tally.pavilionBuys[content.item(item.itemID)?.name ?? item.itemID, default: 0] += 1
        }
    }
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
