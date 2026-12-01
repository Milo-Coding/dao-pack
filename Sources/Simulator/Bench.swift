import Foundation
import GameCore

/// Backpacks saved from real Runs, each with the battle it met next (GDD 14r, M26e).
struct SnapshotFile: Codable {
    var schemaVersion = 1
    /// The save schema the Run states were written with.
    var stateSchemaVersion = GameCore.saveSchemaVersion
    var snapshots: [RunState]

    init(snapshots: [RunState]) { self.snapshots = snapshots }

    static func load(_ path: String) -> SnapshotFile {
        guard let data = FileManager.default.contents(atPath: path),
              let file = try? JSONDecoder().decode(SnapshotFile.self, from: data) else {
            print("Could not read the snapshots in \(path)")
            exit(1)
        }
        guard file.schemaVersion == 1, file.stateSchemaVersion == GameCore.saveSchemaVersion else {
            print("\(path) was written by another version: take new snapshots")
            exit(1)
        }
        return file
    }

    func save(_ path: String) {
        try! JSONEncoder().encode(self).write(to: URL(fileURLWithPath: path))
    }
}

/// --bench: fights only the saved battles, with the current content and the compared one, and
/// reports by Sect and Round. Seconds instead of minutes, for checking an Item change.
func runBench(_ path: String, content: ContentLibrary, other: ContentLibrary?, jobs: Int) {
    let states = SnapshotFile.load(path).snapshots
    func fight(_ state: RunState, _ c: ContentLibrary) -> (win: Int, value: Double) {
        let run = Run(content: c, state: state)
        let report = run.trialFight(run.state.backpack)
        return (report.outcome == .victory ? 1 : 0, AutoPlayer.battleValue(report))
    }
    let results = parallelMap(states.count, jobs: jobs) { i in (fight(states[i], content), other.map { fight(states[i], $0) }) }
    print("\(GameCore.title) Simulator bench: \(states.count) saved battles from \(path)"
          + (other == nil ? "" : ", here and with the compared content"))
    let groups = Dictionary(grouping: states.indices) { states[$0].pathID + String(format: " Round %2d", states[$0].round) }
    for key in groups.keys.sorted() {
        let idx = groups[key]!
        let here = idx.map { results[$0].0 }
        var line = key.padding(toLength: 22, withPad: " ", startingAt: 0)
            + String(format: "n %4d  won %5.1f%%  value %7.1f", idx.count,
                     100 * Double(here.map(\.win).reduce(0, +)) / Double(idx.count),
                     here.map(\.value).reduce(0, +) / Double(idx.count))
        if other != nil {
            let there = idx.compactMap { results[$0].1 }
            let paired = PairedStats(here: here.map(\.win), there: there.map(\.win))
            let d = zip(here, there).map { $0.value - $1.value }
            let mean = d.reduce(0, +) / Double(d.count)
            let sd = (d.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(1, d.count - 1))).squareRoot()
            line += String(format: "  won %+5.1f points (%+.1f to %+.1f)  value %+6.1f (%+.1f to %+.1f)",
                           paired.change.points, paired.change.low, paired.change.high,
                           mean, mean - 1.96 * sd / Double(d.count).squareRoot(), mean + 1.96 * sd / Double(d.count).squareRoot())
        }
        print("  " + line)
    }
}
