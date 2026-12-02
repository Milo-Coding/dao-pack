import Foundation
import GameCore

/// --calibrate (GDD 14r, M26f): fits the AutoPlayer's weight for each effect kind to the Worth
/// measured in Expert Runs. Each sample is one Item taken out of one battle: what `score()` lost
/// by kind, before weights, and the Worth the battle lost. Weights are non-negative and scaled
/// so damage stays 1, which keeps the score in the units the AutoPlayer's thresholds expect.
func calibrate(pathIDs: [String], content: ContentLibrary, runs: Int, firstSeed: UInt64, jobs: Int) {
    var samples: [[Double]] = []
    for pathID in pathIDs {
        var o = PlayOptions()
        o.pathID = pathID
        o.calibrate = true
        samples += Tally.merged(parallelMap(runs, jobs: jobs) { play(seed: firstSeed + UInt64($0), content: content, o) }).samples
    }
    let kinds = AutoPlayer.weightedKinds
    let k = kinds.count
    /// Non-negative least squares by coordinate descent on the normal equations, and the
    /// samples each kind had.
    func fit(_ rows: [[Double]]) -> (w: [Double], used: [Int]) {
        var a = Array(repeating: Array(repeating: 0.0, count: k), count: k)
        var b = Array(repeating: 0.0, count: k)
        var used = Array(repeating: 0, count: k)
        for row in rows {
            let x = row.prefix(k), y = row[k]
            for i in 0..<k where x[i] != 0 {
                used[i] += 1
                b[i] += x[i] * y
                for j in 0..<k { a[i][j] += x[i] * x[j] }
            }
        }
        var w = Array(repeating: 0.0, count: k)
        for _ in 0..<2_000 {
            for i in 0..<k where a[i][i] > 0 {
                let rest = (0..<k).filter { $0 != i }.reduce(0.0) { $0 + a[i][$1] * w[$1] }
                w[i] = max(0, (b[i] - rest) / a[i][i])
            }
        }
        return (w, used)
    }
    // Items that add nothing `score()` weighs (passive bonuses, Income) say nothing about the weights.
    let rows = samples.filter { $0.prefix(k).contains { $0 != 0 } }
    let hardRows = rows.filter { $0[k + 1] == 1 }
    let all = fit(rows)
    let hard = fit(hardRows)
    let defaults = AutoPlayer.defaultWeights
    let current = content.balance.autoPlayerWeights ?? [:]
    print("Fitted from \(rows.count) samples, \(hardRows.count) of them in hard battles (lost, or won below half health),")
    print("from \(runs) Expert Runs per Sect: \(pathIDs.joined(separator: ", ")). Kinds with fewer than 100 samples keep their weight.")
    func scaled(_ f: (w: [Double], used: [Int])) -> [String: Double] {
        let damage = f.w[kinds.firstIndex(of: .damage)!]
        var out: [String: Double] = [:]
        for (i, kind) in kinds.enumerated() {
            let now = current[kind.rawValue] ?? defaults[kind] ?? 0
            let value = damage > 0 && f.used[i] >= 100 ? f.w[i] / damage : now
            out[kind.rawValue] = (value * 100).rounded() / 100
        }
        return out
    }
    let fittedAll = scaled(all), fittedHard = scaled(hard)
    for (i, kind) in kinds.enumerated() {
        let now = current[kind.rawValue] ?? defaults[kind] ?? 0
        print("  " + kind.rawValue.padding(toLength: 10, withPad: " ", startingAt: 0)
              + String(format: "now %5.2f   all battles %5.2f (%6d)   hard battles %5.2f (%6d)",
                       now, fittedAll[kind.rawValue]!, all.used[i], fittedHard[kind.rawValue]!, hard.used[i]))
    }
    for (name, fitted) in [("all battles", fittedAll), ("hard battles", fittedHard)] {
        let json = kinds.map { String(format: "\"%@\": %g", $0.rawValue, fitted[$0.rawValue]!) }.joined(separator: ", ")
        print("\nFor balance.json, from \(name):\n  \"autoPlayerWeights\": { \(json) }")
    }
}
