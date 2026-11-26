import Foundation
import GameCore

// Headless balance tool (GDD section 13). Plays many Runs with AutoPlayer and reports
// win rate, the Round where Runs end, and per-Item contribution.
//
//   swift run -c release Simulator [--runs N] [--seed S] [--path ID] [--content PATH] [--starting-items] [--endless]
//                                  [--freeze-after R] [--ablate] [--jobs N]
//
// --starting-items limits the shop to Items available before any unlocks (a new player).
// --endless carries winning Runs on into Endless until they fall, instead of Cashing Out.
// --freeze-after R stops changing the Backpack after Round R: no shopping, arranging, Pavilion
//   buys or Encounter options, only fights and Boons (GDD 14n's frozen-build target).
// --ablate fights each battle again without each Item, and reports what every Item adds
//   per cell, passive and Status Items included (GDD 14q).
// --jobs N plays N Runs at once (default: one per performance core). The report is the same for any N.

var runs = 200
var firstSeed: UInt64 = 1
var contentPath = "Content"
var startingItemsOnly = false
var pathID = "sword"
var endless = false
var freezeAfter: Int?
var ablate = false
/// One worker per performance core by default. On Apple silicon the efficiency cores are
/// slow enough that adding them makes a sweep take longer (measured on an M2, GDD 14r).
var jobs: Int = {
    var cores: Int32 = 0
    var size = MemoryLayout<Int32>.size
    let found = sysctlbyname("hw.perflevel0.logicalcpu", &cores, &size, nil, 0) == 0 && cores > 0
    return found ? Int(cores) : ProcessInfo.processInfo.activeProcessorCount
}()
var args = CommandLine.arguments.dropFirst().makeIterator()
while let arg = args.next() {
    switch arg {
    case "--runs": runs = Int(args.next() ?? "") ?? runs
    case "--seed": firstSeed = UInt64(args.next() ?? "") ?? firstSeed
    case "--path": pathID = args.next() ?? pathID
    case "--content": contentPath = args.next() ?? contentPath
    case "--starting-items": startingItemsOnly = true
    case "--endless": endless = true
    case "--freeze-after": freezeAfter = Int(args.next() ?? "")
    case "--ablate": ablate = true
    case "--jobs": jobs = Int(args.next() ?? "") ?? jobs
    default: print("Unknown argument \(arg)"); exit(2)
    }
}

let content: ContentLibrary
do {
    content = try ContentLibrary.load(from: URL(fileURLWithPath: contentPath))
} catch {
    print("Could not load content from \(contentPath): \(error)")
    exit(1)
}

guard let path = content.path(pathID) else { print("Unknown Path \(pathID)"); exit(2) }
print("\(GameCore.title) Simulator: \(runs) \(path.name) Path Runs from seed \(firstSeed)"
      + (startingItemsOnly ? ", starting Items only" : ", all Items") + (endless ? ", into Endless" : "")
      + (freezeAfter.map { ", Backpack frozen after Round \($0)" } ?? ""))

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
        join(&healthAfterRound, o.healthAfterRound)
        join(&enemyLeftOnLoss, o.enemyLeftOnLoss)
        lossNotes += o.lossNotes
        cellsBought += o.cellsBought
        sum(&encounterChoices, o.encounterChoices)
        sum(&pavilionBuys, o.pavilionBuys)
        pavilionVisits += o.pavilionVisits
        sum(&lossesByEnemy, o.lossesByEnemy)
    }
}

/// How well a battle went: enemy health taken off plus the Cultivator's health left, so an
/// Item that kills faster or keeps the Cultivator alive both count.
@Sendable func battleValue(_ report: BattleReport) -> Double {
    let left = report.events.last?.enemyHealth ?? report.enemies.map(\.maxHealth)
    let removed = zip(report.enemies, left).reduce(0) { $0 + $1.0.maxHealth - max(0, $1.1) }
    return Double(removed + report.endHealth)
}

/// Fights the coming battle once without each Item and records what it lost.
@Sendable func measureWorth(_ run: Run, into tally: inout Tally) {
    let full = battleValue(run.trialFight(run.state.backpack))
    for placed in run.state.backpack.items {
        var without = run.state.backpack
        _ = try? without.remove(placed.id)
        tally.marginal[placed.itemID, default: []].append(full - battleValue(run.trialFight(without)))
    }
}
/// Plays the Run for one seed and tallies it.
@Sendable func play(seed: UInt64) -> Tally {
    var t = Tally()
    var run = Run(content: content, seed: seed, pathID: pathID, unlockedItemIDs: startingItemsOnly ? content.startingItemIDs : nil)
    while !run.isOver {
        switch run.state.phase {
        case .encounter where freezeAfter.map { run.state.round > $0 } ?? false:
            _ = try? run.chooseEncounterOption("leave")
        case .encounter:
            let before = run
            AutoPlayer.resolveEncounter(&run)
            let name = before.activeEncounter?.name ?? "?"
            // Which option was taken: the one whose result matches.
            let taken = before.encounterOptions().first { option in
                var copy = before
                return (try? copy.chooseEncounterOption(option.id)) != nil && copy.state == run.state
            }
            t.encounterChoices["\(name): \(taken?.title ?? "?")", default: 0] += 1
        case .pavilion:
            break // only old saves
        case .shop where freezeAfter.map { run.state.round > $0 } ?? false:
            if run.isPavilionOpen { try? run.passPavilion() }
            if run.isEncounterRound { try? run.enterEncounter(); continue }
            let round = run.state.round
            if ablate { measureWorth(run, into: &t) }
            guard let report = try? run.fight() else { break }
            t.healthAfterRound[round, default: []].append(report.endHealth)
            if report.outcome == .defeat { for id in Set(report.enemies.map(\.enemyID)) { t.lossesByEnemy[id, default: 0] += 1 } }
        case .shop:
            if run.isPavilionOpen {
                t.pavilionVisits += 1
                let before = Set(run.state.backpack.items.map(\.id) + run.storage.map(\.id))
                AutoPlayer.shopPavilion(&run)
                for item in run.state.backpack.items + run.storage where !before.contains(item.id) {
                    t.pavilionBuys[content.item(item.itemID)?.name ?? item.itemID, default: 0] += 1
                }
            }
            AutoPlayer.shopAndArrange(&run)
            if run.isEncounterRound { try? run.enterEncounter(); continue }
            let round = run.state.round
            if ablate { measureWorth(run, into: &t) }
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
            if endless { try? run.continueEndless() } else { try? run.cashOut() }
        case .defeat, .cashedOut: break
        }
    }
    if run.hasWon { t.wins += 1 }
    t.endRound[run.state.round, default: 0] += 1
    t.battleSeconds += run.state.battleSeconds
    t.cellsBought += run.state.cellsBought ?? 0
    for item in run.state.backpack.items { t.finalOwned[item.itemID, default: 0] += 1 }
    return t
}

let start = Date()
// Workers take the next seed in turn. Each Run's tally is kept at its seed's place.
var tallies = [Tally?](repeating: nil, count: runs)
var nextRun = 0
let lock = NSLock()
let group = DispatchGroup()
for _ in 0..<max(1, min(jobs, runs)) {
    group.enter()
    let worker = Thread {
        while true {
            lock.lock()
            let i = nextRun
            nextRun += 1
            lock.unlock()
            guard i < runs else { break }
            let tally = play(seed: firstSeed + UInt64(i))
            lock.lock(); tallies[i] = tally; lock.unlock()
        }
        group.leave()
    }
    worker.stackSize = 16 << 20
    worker.start()
}
group.wait()
var total = Tally()
for tally in tallies { total.add(tally!) }
let wins = total.wins, endRound = total.endRound, battleSeconds = total.battleSeconds
let itemDamage = total.itemDamage, itemTotal = total.itemTotal, itemBattles = total.itemBattles
let finalOwned = total.finalOwned, marginal = total.marginal, healthAfterRound = total.healthAfterRound
let enemyLeftOnLoss = total.enemyLeftOnLoss, lossNotes = total.lossNotes, cellsBought = total.cellsBought
let encounterChoices = total.encounterChoices, pavilionBuys = total.pavilionBuys
let pavilionVisits = total.pavilionVisits, lossesByEnemy = total.lossesByEnemy

let elapsed = Date().timeIntervalSince(start)
print(String(format: "Win rate: %.1f%% (%d of %d)  [target 40-60%%]", 100 * Double(wins) / Double(runs), wins, runs))
print(String(format: "Average battle time per Run: %.0fs at 1x", battleSeconds / Double(runs)))
print(String(format: "Backpack cells bought per Run: %.1f", Double(cellsBought) / Double(runs)))
print(String(format: "Simulated in %.1fs", elapsed))

print(endless ? "\nRuns ending at each Round:" : "\nRuns ending at each Round (\(content.balance.rounds) includes wins):")
for round in 1...max(content.balance.rounds, endRound.keys.max() ?? 0) {
    let n = endRound[round] ?? 0
    let healths = healthAfterRound[round] ?? []
    let avg = healths.isEmpty ? 0 : healths.reduce(0, +) / healths.count
    let left = enemyLeftOnLoss[round] ?? []
    let leftText = left.isEmpty ? "" : String(format: "  enemy health left on loss %.0f%%", 100 * left.reduce(0, +) / Double(left.count))
    print(String(format: "  Round %2d: %4d  avg health after battle %3d", round, n, avg) + leftText + "  "
          + String(repeating: "#", count: n * 40 / max(1, runs)))
}

print("\nDefeats by enemy (each enemy in the losing group):")
for (id, n) in lossesByEnemy.sorted(by: { ($1.value, $0.key) < ($0.value, $1.key) }) {
    print("  " + (content.enemy(id)?.name ?? id).padding(toLength: 30, withPad: " ", startingAt: 0) + "\(n)")
}

print("\nFortuitous Encounter choices:")
for (choice, n) in encounterChoices.sorted(by: { $0.key < $1.key }) { print("  " + choice.padding(toLength: 40, withPad: " ", startingAt: 0) + "\(n)") }
print("Treasure Pavilion visits: \(pavilionVisits), Items bought: " + (pavilionBuys.isEmpty ? "none" : pavilionBuys.map { "\($0.key) \($0.value)" }.sorted().joined(separator: ", ")))

print("\nSample defeat notes:")
for note in lossNotes.prefix(5) { print("  " + note) }

print("\nItems (per battle fielded: damage, all contribution; battles fielded; held at the end).")
print("Passive Items show 0: their value appears in the Items they boost.")
/// Items this Path can get: from its shop, or crafted from Items its shop offers.
func offered(_ item: ItemDefinition) -> Bool {
    guard item.isEvolved else { return item.paths?.contains(pathID) ?? true }
    return content.recipe(making: item.id)?.ingredients.allSatisfy { id in content.item(id).map(offered) ?? false } ?? false
}
for item in content.items.filter(offered).sorted(by: { (itemTotal[$0.id] ?? 0) * 1000 / max(1, itemBattles[$0.id] ?? 0) > (itemTotal[$1.id] ?? 0) * 1000 / max(1, itemBattles[$1.id] ?? 0) }) {
    let battles = itemBattles[item.id] ?? 0
    let perDamage = battles == 0 ? 0 : (itemDamage[item.id] ?? 0) / battles
    let perTotal = battles == 0 ? 0 : (itemTotal[item.id] ?? 0) / battles
    let name = item.name.padding(toLength: 22, withPad: " ", startingAt: 0)
    print(name + String(format: " dmg %5d  total %5d  battles %5d  held %4d", perDamage, perTotal, battles, finalOwned[item.id] ?? 0))
}

// Per cell and per Spirit Stone against the Tier's power budget (GDD 14k). The reference is
// the median per-cell contribution of Tier 1 Items that fire; an Item is flagged when its
// per-cell value falls outside 0.6x to 1.6x of its Tier's budget. Flagged, not failed.
let budget = content.balance.tierPowerBudget ?? [1, 2, 3, 4, 5, 6]
func perBattle(_ id: String) -> Double? {
    guard let battles = itemBattles[id], battles >= 20 else { return nil }
    return Double(itemTotal[id] ?? 0) / Double(battles)
}
let firing = content.items.filter(offered).filter { $0.trigger != .passive }
let tierOne = firing.filter { $0.tier == 1 }.compactMap { item in perBattle(item.id).map { $0 / Double(item.footprint.count) } }.sorted()
if let reference = tierOne.isEmpty ? nil : tierOne[tierOne.count / 2] {
    print("\nPer cell and per Spirit Stone (Items fielded in 20+ battles; passive Items are left out).")
    print(String(format: "Tier 1 reference: %.1f per cell per battle. Band: 0.6x to 1.6x of the Tier's budget.", reference))
    var rows: [(String, Double)] = []
    for item in firing {
        guard let value = perBattle(item.id) else { continue }
        let perCell = value / Double(item.footprint.count)
        let target = reference * budget[max(0, min(item.tier, budget.count) - 1)]
        let ratio = perCell / target
        let flag = ratio < 0.6 ? "  LOW" : ratio > 1.6 ? "  HIGH" : ""
        let line = item.name.padding(toLength: 22, withPad: " ", startingAt: 0)
            + String(format: " T%d  %2d cells  per cell %6.1f  per Stone %6.1f  budget x%.2f", item.tier, item.footprint.count,
                     perCell, value / Double(content.price(of: item.id)), ratio) + flag
        rows.append((line, ratio))
    }
    for row in rows.sorted(by: { $0.1 > $1.1 }) { print("  " + row.0) }
}

// --ablate: each Item's measured worth, the battle value lost without it, per cell, against
// its Tier's power budget. The reference is the median per cell of Tier 1 Items. Covers
// every Item, passive and Status Items included (GDD 14q). Flagged, not failed.
if ablate {
    func mean(_ xs: [Double]) -> Double { xs.reduce(0, +) / Double(max(1, xs.count)) }
    let sampled = content.items.filter(offered).filter { (marginal[$0.id]?.count ?? 0) >= 20 }
    // Consumables are used up in one battle and Income Items pay in Spirit Stones, so neither
    // is judged against the band: they are marked C and $ and never flagged.
    func unjudged(_ item: ItemDefinition) -> String? {
        if item.consumable == true { return "C" }
        let income = (item.bonuses ?? []).contains { $0.stat == .income }
        return income ? "$" : nil
    }
    let tierOneCells = sampled.filter { $0.tier == 1 && unjudged($0) == nil }.map { mean(marginal[$0.id]!) / Double($0.footprint.count) }.sorted()
    if let reference = tierOneCells.isEmpty ? nil : tierOneCells[tierOneCells.count / 2] {
        print("\nWorth without each Item (enemy health taken plus health kept, lost when it is taken out).")
        print(String(format: "Tier 1 reference: %.1f per cell per battle. Band: 0.6x to 1.6x of the Tier's budget.", reference))
        print("P passive, C consumable (one battle), $ Income: C and $ are not flagged.")
        var rows: [(String, Double)] = []
        for item in sampled {
            let worth = mean(marginal[item.id]!)
            let perCell = worth / Double(item.footprint.count)
            let ratio = perCell / (reference * budget[max(0, min(item.tier, budget.count) - 1)])
            let mark = unjudged(item) ?? (item.trigger == .passive ? "P" : " ")
            let flag = unjudged(item) != nil ? "" : ratio < 0.6 ? "  LOW" : ratio > 1.6 ? "  HIGH" : ""
            let line = item.name.padding(toLength: 22, withPad: " ", startingAt: 0)
                + String(format: " T%d %@ %2d cells  worth %6.1f  per cell %6.1f  per Stone %5.1f  budget x%.2f  n %d",
                         item.tier, mark, item.footprint.count, worth, perCell,
                         worth / Double(content.price(of: item.id)), ratio, marginal[item.id]!.count) + flag
            rows.append((line, ratio))
        }
        for row in rows.sorted(by: { $0.1 > $1.1 }) { print("  " + row.0) }
    }
}
