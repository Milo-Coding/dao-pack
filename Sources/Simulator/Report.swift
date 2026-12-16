import Foundation
import GameCore

/// The full report for one Sect and Play Style: the M16 to M25 Simulator output.
func printReport(_ total: Tally, content: ContentLibrary, pathID: String, runs: Int, endless: Bool) {
    let wins = total.wins, endRound = total.endRound, battleSeconds = total.battleSeconds
    let itemDamage = total.itemDamage, itemTotal = total.itemTotal, itemBattles = total.itemBattles
    let finalOwned = total.finalOwned, healthAfterRound = total.healthAfterRound
    let enemyLeftOnLoss = total.enemyLeftOnLoss, lossNotes = total.lossNotes, cellsBought = total.cellsBought
    let encounterChoices = total.encounterChoices, pavilionBuys = total.pavilionBuys
    let pavilionVisits = total.pavilionVisits, lossesByEnemy = total.lossesByEnemy
    print(String(format: "Win rate: %.1f%% (%d of %d)  [target 40-60%%]", 100 * Double(wins) / Double(runs), wins, runs))
    print(String(format: "Average battle time per Run: %.0fs at 1x", battleSeconds / Double(runs)))
    print(String(format: "Backpack cells bought per Run: %.1f", Double(cellsBought) / Double(runs)))
    print(String(format: "Sealed offers held at each fight: %.2f", Double(total.sealedAtFights) / Double(max(1, total.fights))))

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
    /// Items this Sect can get: from its shop, or crafted from Items its shop offers.
    func offered(_ item: ItemDefinition) -> Bool { isOffered(item, content: content, pathID: pathID) }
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


    let rows = worthRows(total, content: content, pathID: pathID)
    if let reference = rows.first?.reference {
        print("\nWorth without each Item (enemy health taken plus health kept, lost when it is taken out).")
        print(String(format: "Tier 1 reference: %.1f per cell per battle. Band: 0.6x to 1.6x of the Tier's budget.", reference))
        print("P passive, C consumable (one battle), $ Income: C and $ are not flagged.")
        for row in rows { print("  " + row.line) }
    }
}

/// --picks (GDD 14aa): per Item, the share of Runs that fielded it in a battle after shopping, the
/// win rate of those Runs, and of the Runs without it. Confounded, so never a flag on its own.
func printPicks(_ total: Tally, content: ContentLibrary, pathID: String, runs: Int) {
    print("\nPicks (Runs that fielded each Item; win rate with it and without it).")
    let rows = content.items.filter { isOffered($0, content: content, pathID: pathID) }
        .map { item -> (String, Int, Int) in (item.name, total.runsFielded[item.id] ?? 0, total.winsFielded[item.id] ?? 0) }
        .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 < $1.0 }
    func rate(_ wins: Int, _ n: Int) -> String { n == 0 ? "    -" : String(format: "%5.1f%%", 100 * Double(wins) / Double(n)) }
    for (name, n, w) in rows {
        print("  " + name.padding(toLength: 26, withPad: " ", startingAt: 0)
              + String(format: "fielded %5.1f%%  ", 100 * Double(n) / Double(max(1, runs)))
              + "won with \(rate(w, n))  without \(rate(total.wins - w, runs - n))")
    }
}

/// Items this Sect can get: from its shop, or crafted from Items its shop offers.
func isOffered(_ item: ItemDefinition, content: ContentLibrary, pathID: String) -> Bool {
    guard item.isEvolved else { return item.paths?.contains(pathID) ?? true }
    return content.recipe(making: item.id)?.ingredients.allSatisfy { id in
        content.item(id).map { isOffered($0, content: content, pathID: pathID) } ?? false
    } ?? false
}

/// One Item's measured Worth (GDD 14q).
struct WorthRow {
    var item: ItemDefinition
    var worth: Double
    var perCell: Double
    var ratio: Double
    /// "LOW", "HIGH" or "".
    var flag: String
    /// C consumable or $ Income: listed, never flagged.
    var unjudged: Bool
    var reference: Double
    var line: String
}

/// --ablate: each Item's measured worth, the battle value lost without it, per cell, against
/// its Tier's power budget. The reference is the median per cell of Tier 1 Items. Covers
/// every Item, passive and Status Items included (GDD 14q). Flagged, not failed. Sorted by ratio.
func worthRows(_ total: Tally, content: ContentLibrary, pathID: String) -> [WorthRow] {
    let marginal = total.marginal
    let budget = content.balance.tierPowerBudget ?? [1, 2, 3, 4, 5, 6]
    func mean(_ xs: [Double]) -> Double { xs.reduce(0, +) / Double(max(1, xs.count)) }
    let sampled = content.items.filter { isOffered($0, content: content, pathID: pathID) }.filter { (marginal[$0.id]?.count ?? 0) >= 20 }
    // Consumables are used up in one battle and Income Items pay in Spirit Stones, so neither
    // is judged against the band: they are marked C and $ and never flagged.
    func unjudged(_ item: ItemDefinition) -> String? {
        if item.consumable == true { return "C" }
        let income = (item.bonuses ?? []).contains { $0.stat == .income }
        return income ? "$" : nil
    }
    let tierOneCells = sampled.filter { $0.tier == 1 && unjudged($0) == nil }.map { mean(marginal[$0.id]!) / Double($0.footprint.count) }.sorted()
    guard let reference = tierOneCells.isEmpty ? nil : tierOneCells[tierOneCells.count / 2] else { return [] }
    var rows: [WorthRow] = []
    for item in sampled {
        let worth = mean(marginal[item.id]!)
        let perCell = worth / Double(item.footprint.count)
        let ratio = perCell / (reference * budget[max(0, min(item.tier, budget.count) - 1)])
        let mark = unjudged(item) ?? (item.trigger == .passive ? "P" : " ")
        let flag = unjudged(item) != nil ? "" : ratio < 0.6 ? "LOW" : ratio > 1.6 ? "HIGH" : ""
        let line = item.name.padding(toLength: 22, withPad: " ", startingAt: 0)
            + String(format: " T%d %@ %2d cells  worth %6.1f  per cell %6.1f  per Stone %5.1f  budget x%.2f  n %d",
                     item.tier, mark, item.footprint.count, worth, perCell,
                     worth / Double(content.price(of: item.id)), ratio, marginal[item.id]!.count) + (flag.isEmpty ? "" : "  " + flag)
        rows.append(WorthRow(item: item, worth: worth, perCell: perCell, ratio: ratio, flag: flag,
                             unjudged: unjudged(item) != nil, reference: reference, line: line))
    }
    return rows.sorted { $0.ratio > $1.ratio }
}
