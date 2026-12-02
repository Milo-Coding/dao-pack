import Foundation
import GameCore

/// Each Sect's Favorites list (GDD 14r): the Items the Favorites Play Style chases, measured
/// from Expert Runs. It describes play, not the game, so it lives next to the Simulator and
/// not in `Content/`.
struct FavoritesFile: Codable {
    var schemaVersion = 1
    /// The Expert Runs per Sect each list was measured from.
    var runs: Int
    /// Favorite Item ids by Sect id.
    var paths: [String: [String]]
    /// The combos found, "a + b" with the extra Worth per battle, by Sect id. For reading only.
    var combos: [String: [String]]

    static func load(_ path: String) -> FavoritesFile? {
        guard let data = FileManager.default.contents(atPath: path) else { return nil }
        guard let file = try? JSONDecoder().decode(FavoritesFile.self, from: data), file.schemaVersion == 1 else {
            print("Ignoring \(path): not a version 1 Favorites file")
            return nil
        }
        return file
    }

    func save(_ path: String) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try! encoder.encode(self).write(to: URL(fileURLWithPath: path))
    }
}

/// --favorites: for each Sect, the 8 (tune) Items with the highest Worth per cell in Expert
/// Runs, then the extra Worth each pair of them has together. The 4 (tune) with the most
/// Worth, counting half of each combo they are in, are the favorites.
func measureFavorites(pathIDs: [String], content: ContentLibrary, runs: Int, firstSeed: UInt64, jobs: Int) -> FavoritesFile {
    var file = FavoritesFile(runs: runs, paths: [:], combos: [:])
    for pathID in pathIDs {
        var o = PlayOptions()
        o.pathID = pathID
        o.ablate = true
        let first = Tally.merged(parallelMap(runs, jobs: jobs) { play(seed: firstSeed + UInt64($0), content: content, o) })
        let rows = worthRows(first, content: content, pathID: pathID).filter { !$0.unjudged && $0.worth > 0 }
        let top = Array(rows.sorted { ($0.perCell, $1.item.id) > ($1.perCell, $0.item.id) }.prefix(8))
        o.ablate = false
        o.pairIDs = Set(top.map(\.item.id))
        let second = Tally.merged(parallelMap(runs, jobs: jobs) { play(seed: firstSeed + UInt64($0), content: content, o) })
        var value = Dictionary(uniqueKeysWithValues: top.map { ($0.item.id, $0.worth) })
        var combos: [(String, Double)] = []
        for (key, extras) in second.combos where extras.count >= 10 {
            let extra = extras.reduce(0, +) / Double(extras.count)
            guard extra > 0 else { continue }
            let ids = key.split(separator: "|").map(String.init)
            for id in ids { value[id, default: 0] += extra / 2 }
            combos.append((ids.map { content.item($0)?.name ?? $0 }.joined(separator: " + "), extra))
        }
        let chosen = value.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.prefix(4).map(\.key)
        file.paths[pathID] = chosen
        file.combos[pathID] = combos.sorted { $0.1 > $1.1 }.map { String(format: "%@ %+.1f", $0.0, $0.1) }

        print("\n\(content.path(pathID)?.name ?? pathID) Sect: the 8 Items with the highest Worth per cell")
        for row in top {
            print("  " + row.item.name.padding(toLength: 24, withPad: " ", startingAt: 0)
                  + String(format: "worth %6.1f  per cell %6.1f  with combos %6.1f", row.worth, row.perCell, value[row.item.id] ?? 0))
        }
        print("  Combos (extra Worth per battle when both are taken out):")
        for line in file.combos[pathID]!.prefix(8) { print("    " + line) }
        print("  Favorites: " + chosen.map { content.item($0)?.name ?? $0 }.joined(separator: ", "))
    }
    return file
}
