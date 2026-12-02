import Foundation
import GameCore

/// Paired results on the same seeds (GDD 14r, M26b). Each seed is played with this content
/// and with the compared content, so seed luck cancels: only Runs whose result changed move
/// the difference.
struct PairedStats {
    /// Wins per seed, 0 or 1, with this content and with the compared content.
    var here: [Int]
    var there: [Int]

    var n: Int { here.count }
    var winHere: Double { 100 * Double(here.reduce(0, +)) / Double(max(1, n)) }
    var winThere: Double { 100 * Double(there.reduce(0, +)) / Double(max(1, n)) }
    var gained: Int { zip(here, there).filter { $0 == 1 && $1 == 0 }.count }
    var lost: Int { zip(here, there).filter { $0 == 0 && $1 == 1 }.count }

    /// The change in win rate, here minus there, in points, with its 95% interval.
    var change: (points: Double, low: Double, high: Double) {
        let d = zip(here, there).map { Double($0 - $1) }
        let mean = d.reduce(0, +) / Double(max(1, n))
        let variance = d.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(1, n - 1))
        let half = 1.96 * (variance / Double(max(1, n))).squareRoot()
        return (100 * mean, 100 * (mean - half), 100 * (mean + half))
    }

    /// The interval no longer crosses zero, or sits wholly inside 2 points of it (tune).
    var isSure: Bool {
        guard n >= 50 else { return false }
        let c = change
        return c.low > 0 || c.high < 0 || (c.low > -2 && c.high < 2)
    }

    var isClear: Bool { let c = change; return c.low > 0 || c.high < 0 }

    var summary: String {
        let c = change
        return String(format: "win rate %.1f%% here, %.1f%% there: %+.1f points (95%% interval %+.1f to %+.1f), "
                      + "%d of %d Runs changed (%d won here only, %d there only)",
                      winHere, winThere, c.points, c.low, c.high, gained + lost, n, gained, lost)
    }
}

struct PairedResult {
    var n: Int
    var total: Tally
    var otherTotal: Tally?
    var paired: PairedStats?
}

/// Plays `runs` seeds, and the same seeds with `other` when given. With `untilSure` it plays
/// batches of 25 seeds and stops once the paired change is sure, so the result depends only on
/// the seeds, never on the number of workers.
func playPaired(content: ContentLibrary, other: ContentLibrary?, options: PlayOptions, runs: Int,
                firstSeed: UInt64, untilSure: Bool, jobs: Int) -> PairedResult {
    var here: [Tally] = []
    var there: [Tally] = []
    let batch = untilSure ? 25 : runs
    while here.count < runs {
        let offset = here.count
        let count = min(batch, runs - offset)
        let results = parallelMap(count, jobs: jobs) { i -> (Tally, Tally?) in
            let seed = firstSeed + UInt64(offset + i)
            return (play(seed: seed, content: content, options), other.map { play(seed: seed, content: $0, options) })
        }
        here += results.map(\.0)
        there += results.compactMap(\.1)
        if untilSure, other != nil, PairedStats(here: here.map(\.wins), there: there.map(\.wins)).isSure { break }
    }
    return PairedResult(n: here.count, total: .merged(here), otherTotal: other == nil ? nil : .merged(there),
                        paired: other == nil ? nil : PairedStats(here: here.map(\.wins), there: there.map(\.wins)))
}

/// With --ablate and --compare: the Items flagged here or there, and how their Worth moved.
func printWorthChanges(_ a: Tally, _ b: Tally, content: ContentLibrary, other: ContentLibrary, pathID: String) {
    let here = Dictionary(worthRows(a, content: content, pathID: pathID).map { ($0.item.id, $0) }, uniquingKeysWith: { x, _ in x })
    let there = Dictionary(worthRows(b, content: other, pathID: pathID).map { ($0.item.id, $0) }, uniquingKeysWith: { x, _ in x })
    let flagged = Set(here.values.filter { !$0.flag.isEmpty }.map(\.item.id))
        .union(there.values.filter { !$0.flag.isEmpty }.map(\.item.id))
    guard !flagged.isEmpty else { return }
    print("  Items flagged in either (budget ratio here, there):")
    for id in flagged.sorted(by: { (here[$0]?.ratio ?? 0) > (here[$1]?.ratio ?? 0) }) {
        let name = (here[id]?.item.name ?? there[id]?.item.name ?? id).padding(toLength: 24, withPad: " ", startingAt: 0)
        let h = here[id].map { String(format: "x%.2f %-4@", $0.ratio, $0.flag) } ?? "  -       "
        let t = there[id].map { String(format: "x%.2f %-4@", $0.ratio, $0.flag) } ?? "  -       "
        print("    " + name + h + "  " + t)
    }
}

/// One row of the win-rate table: a Sect played by its Disciple, or one Cultivator (GDD 14y).
struct TableRow {
    var label: String
    var pathID: String
    var cultivatorID: String?
}

/// --path all, --style all or --cultivator all: win rate by row (Sect or Cultivator) and Play
/// Style, each row's average over the Play Styles, and the flags of GDD 14r.
func runTable(rows: [TableRow], styles: (String) -> [PlayStyle], content: ContentLibrary, other: ContentLibrary?,
              options: PlayOptions, runs: Int, firstSeed: UInt64, untilSure: Bool, jobs: Int) {
    var o = options
    let pathIDs = rows.map(\.label)
    let noun = rows.contains { $0.cultivatorID != nil } ? "Cultivator" : "Sect"
    let labelWidth = max(11, (rows.map(\.label.count).max() ?? 0) + 2)
    let header = styles(rows[0].pathID).map(\.id)
    print("\(GameCore.title) Simulator: up to \(runs) Runs per \(noun) and Play Style from seed \(firstSeed)"
          + (other == nil ? "" : ", paired with the compared content (here, change)"))
    var rate: [String: [String: Double]] = [:]
    var change: [String: [String: PairedStats]] = [:]
    var lines: [String] = []
    for row in rows {
        let pathID = row.label
        o.pathID = row.pathID
        o.cultivatorID = row.cultivatorID
        var cells: [String] = []
        for style in styles(row.pathID) {
            o.style = style
            let r = playPaired(content: content, other: other, options: o, runs: runs, firstSeed: firstSeed,
                               untilSure: untilSure && other != nil, jobs: jobs)
            let win = 100 * Double(r.total.wins) / Double(r.n)
            rate[pathID, default: [:]][style.id] = win
            if let p = r.paired {
                change[pathID, default: [:]][style.id] = p
                cells.append(String(format: "%5.1f %+5.1f%@", win, p.change.points, p.isClear ? "*" : " "))
            } else {
                cells.append(String(format: "%5.1f", win))
            }
        }
        let rates = rate[pathID]!.values
        let average = rates.reduce(0, +) / Double(rates.count)
        rate[pathID]!["average"] = average
        let line = pathID.padding(toLength: labelWidth, withPad: " ", startingAt: 0)
            + cells.map { $0.padding(toLength: other == nil ? 10 : 15, withPad: " ", startingAt: 0) }.joined()
            + String(format: "%5.1f", average)
        lines.append(line)
        print(line) // as each Sect finishes, since a full table takes a while
    }
    let width = other == nil ? 10 : 15
    print("\n" + noun.padding(toLength: labelWidth, withPad: " ", startingAt: 0)
          + header.map { $0.padding(toLength: width, withPad: " ", startingAt: 0) }.joined() + "average")
    for line in lines { print(line) }
    if other != nil { print("* the change is clear: its 95% interval does not cross zero") }

    print("\nFlags:")
    var flags: [String] = []
    // Cultivators (GDD 14y): each Disciple inside 40 to 60% and the Disciples, like the Sects,
    // within 10 points; every other Cultivator 0 to 20 points above their Sect's Disciple.
    let disciples = Dictionary(uniqueKeysWithValues: rows.filter { $0.cultivatorID == CultivatorDefinition.discipleID(path: $0.pathID) }
        .map { ($0.pathID, $0.label) })
    for row in rows where noun == "Cultivator" {
        let average = rate[row.label]!["average"]!
        if disciples[row.pathID] == row.label {
            if average < 40 || average > 60 { flags.append(String(format: "%@ averages %.1f%%, outside 40 to 60%%  OUT", row.label, average)) }
        } else if let d = disciples[row.pathID], let base = rate[d]?["average"] {
            let lead = average - base
            if lead < 0 || lead > 20 {
                flags.append(String(format: "%@ is %+.1f points from %@ (0 to +20 wanted)  OUT", row.label, lead, d))
            }
        }
    }
    let averaged = noun == "Cultivator" && disciples.count > 1 ? Array(disciples.values).sorted() : pathIDs
    let averages = averaged.map { ($0, rate[$0]!["average"]!) }
    if averaged.count > 1, let hi = averages.max(by: { $0.1 < $1.1 }), let lo = averages.min(by: { $0.1 < $1.1 }) {
        let gap = hi.1 - lo.1
        flags.append(String(format: "%@ averages are %.1f points apart, %@ to %@ (section 15 asks for 10 or fewer)%@",
                            averaged == pathIDs ? noun : "Disciple", gap, lo.0, hi.0, gap > 10 ? "  OVER" : ""))
        let experts = averaged.compactMap { id in rate[id]!["expert"].map { (id, $0) } }
        if let eh = experts.max(by: { $0.1 < $1.1 }), let el = experts.min(by: { $0.1 < $1.1 }) {
            flags.append(String(format: "Expert's widest gap: %.1f points, %@ to %@ (kept as small as possible)", eh.1 - el.1, el.0, eh.0))
        }
    }
    for pathID in pathIDs {
        let byStyle = rate[pathID]!.filter { $0.key != "average" }
        if let best = byStyle.values.max(), best < 40 { flags.append(String(format: "%@: its best Play Style wins only %.1f%%", pathID, best)) }
        for id in ["expert", "favorites"] {
            if let r = byStyle[id], r < 40 { flags.append(String(format: "%@: %@ wins only %.1f%%", pathID, id, r)) }
        }
        if let changes = change[pathID] {
            let up = changes.filter { $0.value.isClear && $0.value.change.points > 0 }
            if up.count == 1, changes.filter({ $0.value.change.points < 0 }).count == changes.count - 1, changes.count > 1 {
                flags.append("\(pathID): the change helps only \(up.first!.key) and lowers every other Play Style")
            }
        }
    }
    if header.count > 1 && pathIDs.count > 1 {
        for id in header {
            let dominates = pathIDs.allSatisfy { p in
                let mine = rate[p]![id] ?? 0
                return header.filter { $0 != id }.allSatisfy { mine >= (rate[p]![$0] ?? 0) + 10 }
            }
            if dominates { flags.append("\(id) beats every other Play Style by 10 points or more on every \(noun)") }
        }
    }
    for flag in flags { print("  " + flag) }
}
