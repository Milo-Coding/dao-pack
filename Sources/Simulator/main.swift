import Foundation
import GameCore

// Headless balance tool (GDD section 13). Plays many Runs with AutoPlayer and reports
// win rate, the Round where Runs end, and per-Item contribution.
//
//   swift run -c release Simulator [--runs N] [--seed S] [--path ID|all] [--style ID|all] [--content PATH]
//                                  [--starting-items] [--endless] [--freeze-after R] [--ablate] [--picks] [--jobs N]
//                                  [--compare PATH] [--until-sure] [--favorites] [--snapshot FILE]
//                                  [--bench FILE] [--calibrate] [--cultivator ID|all] [--weights FILE]
//
// --starting-items limits the shop to Items available before any unlocks (a new player).
// --endless carries winning Runs on into Endless until they fall, instead of Cashing Out.
// --freeze-after R stops changing the Backpack after Round R: no shopping, arranging, Pavilion
//   buys or Encounter options, only fights and Boons (GDD 14n's frozen-build target).
// --ablate fights each battle again without each Item, and reports what every Item adds
//   per cell, passive and Status Items included (GDD 14q).
// --picks reports, per Item, the share of Runs that fielded it and the win rate with and without
//   it. Strong players field strong Items, so it is confounded: never a flag on its own (GDD 14aa).
// --jobs N plays N Runs at once (default: one per performance core). The report is the same for any N.
// --style picks a Play Style (GDD 14r): expert (default), tempo, greedy, committed, novice, attuned,
//   favorites, learned-expert, or all. --path all or --style all prints a table of win rates instead
//   of the report. "all" is the heuristic Play Styles only.
// --style learned-expert plays the Learned Play Style's network (GDD 14aa, M46) from --weights FILE
//   (default Sources/Simulator/learned-expert.json, written by ml/export.py). It never plays Endless.
// --compare PATH plays the same seeds with the content in PATH as well, and reports the change.
// --until-sure (with --compare) stops once the change is clear, after at least 50 Runs and at
//   most --runs (default 400).
// --favorites measures each Sect's Favorites list and writes it to Sources/Simulator/favorites.json.
// --snapshot FILE saves the Backpack before the battles of Rounds 4, 10 and 16 of each Run.
// --bench FILE fights only the battles saved in FILE, with the current content (and --compare's).
// --cultivator ID plays that Cultivator on their Sect (GDD 14y); without it each Sect plays its
//   Disciple. --cultivator all prints a table with a row per Cultivator of the --path Sects.
// --make-rivals plays each Cultivator up to each Rival Round and writes their Backpacks to
//   Content/rivals.json, measured against the Novice and Expert Disciples (GDD 14z, M43).
// --calibrate fits the AutoPlayer's effect weights to measured Worth and prints them for
//   balance.json (M26f).
// --env serves one Run at a time step by step over JSON lines on stdin and stdout, for training
//   the Learned Play Style (GDD 14aa, M46). The commands are described in Env.swift.

// Line by line even into a file, so a long table shows each Sect as it finishes.
// The Windows C runtime has no line buffering and stops the process on a buffer size of 0
// for _IOLBF, so Windows writes unbuffered instead (M45).
#if os(Windows)
setvbuf(stdout, nil, _IONBF, 0)
#else
setvbuf(stdout, nil, _IOLBF, 0)
#endif

var runs: Int?
var firstSeed: UInt64 = 1
var contentPath = "Content"
/// --render-music DIR [tracks]: write the music to .wav files and stop (GDD 14z, M42).
var renderMusicDir: String?
var renderTracks: Set<String>?
var comparePath: String?
var pathArg = "sword"
var cultivatorArg: String?
var styleArg = "expert"
/// --no-seal: every Play Style plays without Sealing, to measure what Sealing changes (GDD 14z, M41).
var noSeal = false
var options = PlayOptions()
var untilSure = false
var favoritesMode = false
var snapshotFile: String?
var benchFile: String?
var calibrateMode = false
var fingerprintMode = false
var makeRivalsMode = false
var envMode = false
var favoritesFile = "Sources/Simulator/favorites.json"
var weightsFile = "Sources/Simulator/learned-expert.json"
/// One worker per performance core by default. On Apple silicon the efficiency cores are
/// slow enough that adding them makes a sweep take longer (measured on an M2, GDD 14r).
/// Other systems, such as Windows (M45), use every core.
var jobs: Int = {
    #if canImport(Darwin)
    var cores: Int32 = 0
    var size = MemoryLayout<Int32>.size
    if sysctlbyname("hw.perflevel0.logicalcpu", &cores, &size, nil, 0) == 0, cores > 0 { return Int(cores) }
    #endif
    return ProcessInfo.processInfo.activeProcessorCount
}()
var args = CommandLine.arguments.dropFirst().makeIterator()
while let arg = args.next() {
    switch arg {
    case "--runs": runs = Int(args.next() ?? "")
    case "--seed": firstSeed = UInt64(args.next() ?? "") ?? firstSeed
    case "--path": pathArg = args.next() ?? pathArg
    case "--cultivator": cultivatorArg = args.next()
    case "--style": styleArg = args.next() ?? styleArg
    case "--content": contentPath = args.next() ?? contentPath
    case "--render-music": renderMusicDir = args.next()
    case "--tracks": renderTracks = Set((args.next() ?? "").split(separator: ",").map(String.init))
    case "--compare": comparePath = args.next()
    case "--starting-items": options.startingItemsOnly = true
    case "--endless": options.endless = true
    case "--freeze-after": options.freezeAfter = Int(args.next() ?? "")
    case "--ablate": options.ablate = true
    case "--picks": options.picks = true
    case "--jobs": jobs = Int(args.next() ?? "") ?? jobs
    case "--until-sure": untilSure = true
    case "--favorites": favoritesMode = true
    case "--favorites-file": favoritesFile = args.next() ?? favoritesFile
    case "--snapshot": snapshotFile = args.next()
    case "--bench": benchFile = args.next()
    case "--calibrate": calibrateMode = true
    case "--fingerprint": fingerprintMode = true
    case "--no-seal": noSeal = true
    case "--make-rivals": makeRivalsMode = true
    case "--env": envMode = true
    case "--weights": weightsFile = args.next() ?? weightsFile
    default: print("Unknown argument \(arg)"); exit(2)
    }
}

if let renderMusicDir {
    renderMusic(contentPath: contentPath, to: renderMusicDir, only: renderTracks)
    exit(0)
}

func load(_ path: String) -> ContentLibrary {
    do { return try ContentLibrary.load(from: URL(fileURLWithPath: path)) } catch {
        print("Could not load content from \(path): \(error)")
        exit(1)
    }
}
let content = load(contentPath)
if envMode {
    runEnv(content: content, contentPath: contentPath)
    exit(0)
}
let other = comparePath.map(load)

// Learned Expert plays a trained network (GDD 14aa, M46 step 3).
if styleArg == LearnedPlayer.style.id {
    do {
        let network = try LearnedNetwork(contentsOf: URL(fileURLWithPath: weightsFile))
        for (path, library) in [(contentPath, content)] + (comparePath.map { [($0, other!)] } ?? []) {
            _ = try network.reader(for: LearnedSpace(content: library))
            let hash = contentHash(path)
            if hash != network.contentHash {
                print("Warning: \(weightsFile) was trained on content \(network.contentHash), and \(path) is \(hash). "
                      + "Fine-tune it on this content before trusting its numbers (GDD 14aa).")
            }
        }
        options.learned = network
    } catch {
        print("Could not load the Learned Expert weights from \(weightsFile): \(error)")
        exit(1)
    }
    if options.endless || options.freezeAfter != nil || options.startingItemsOnly {
        print("Learned Expert plays every Item unlocked, to Boss 3, and is never frozen: "
              + "--endless, --freeze-after and --starting-items do not apply to it.")
        exit(2)
    }
}

// A single Cultivator plays on their own Sect.
if let id = cultivatorArg, id != "all" {
    guard let c = content.cultivator(id) else { print("Unknown Cultivator \(id)"); exit(2) }
    pathArg = c.path
    options.cultivatorID = id
}
let pathIDs = pathArg == "all" ? content.paths.map(\.id) : [pathArg]
for id in pathIDs where content.path(id) == nil { print("Unknown Sect \(id)"); exit(2) }
let tableRows: [TableRow] = cultivatorArg == "all"
    ? pathIDs.flatMap { p in content.cultivators(path: p).map { TableRow(label: $0.id, pathID: p, cultivatorID: $0.id) } }
    : options.cultivatorID.map { [TableRow(label: $0, pathID: pathArg, cultivatorID: $0)] }
    ?? pathIDs.map { TableRow(label: $0, pathID: $0, cultivatorID: nil) }
let favorites = FavoritesFile.load(favoritesFile)
func styles(for pathID: String) -> [PlayStyle] {
    let all = PlayStyle.all(favorites: favorites?.paths[pathID] ?? []).map { s -> PlayStyle in
        var s = s
        if noSeal { s.seals = false }
        return s
    }
    if styleArg == "all" { return all }
    if styleArg == LearnedPlayer.style.id { return [LearnedPlayer.style] }
    guard let style = all.first(where: { $0.id == styleArg }) else { print("Unknown Play Style \(styleArg)"); exit(2) }
    return [style]
}
let start = Date()

if makeRivalsMode {
    makeRivals(content: content, runs: runs ?? 100, firstSeed: firstSeed, jobs: jobs, to: URL(fileURLWithPath: contentPath).appendingPathComponent("rivals.json"))
} else if fingerprintMode {
    printFingerprint(pathIDs: pathIDs, styles: styles, learned: options.learned, content: content, runs: runs ?? 20, firstSeed: firstSeed, jobs: jobs)
} else if let benchFile {
    runBench(benchFile, content: content, other: other, jobs: jobs)
} else if favoritesMode {
    let file = measureFavorites(pathIDs: pathIDs, content: content, runs: runs ?? 200, firstSeed: firstSeed, jobs: jobs)
    file.save(favoritesFile)
    print("Wrote \(favoritesFile)")
} else if calibrateMode {
    calibrate(pathIDs: pathIDs, content: content, runs: runs ?? 100, firstSeed: firstSeed, jobs: jobs)
} else if tableRows.count > 1 || styleArg == "all" {
    runTable(rows: tableRows, styles: styles, content: content, other: other, options: options,
             runs: runs ?? 100, firstSeed: firstSeed, untilSure: untilSure, jobs: jobs)
} else {
    var o = options
    o.pathID = pathIDs[0]
    o.style = styles(for: o.pathID)[0]
    if snapshotFile != nil { o.snapshotRounds = [4, 10, 16] }
    let path = content.path(o.pathID)!
    let result = playPaired(content: content, other: other, options: o, runs: runs ?? (untilSure ? 400 : 200),
                            firstSeed: firstSeed, untilSure: untilSure && other != nil, jobs: jobs)
    print("\(GameCore.title) Simulator: \(result.n) \(path.name) Sect Runs from seed \(firstSeed)"
          + (o.cultivatorID.flatMap { content.cultivator($0)?.name }.map { " as \($0)" } ?? "")
          + (o.style.id == "expert" ? "" : ", \(o.style.name) Play Style")
          + (o.startingItemsOnly ? ", starting Items only" : ", all Items") + (o.endless ? ", into Endless" : "")
          + (o.freezeAfter.map { ", Backpack frozen after Round \($0)" } ?? ""))
    if let paired = result.paired {
        print("\nCompared with \(comparePath!) on the same seeds:")
        print("  " + paired.summary)
        if o.ablate, let b = result.otherTotal { printWorthChanges(result.total, b, content: content, other: other!, pathID: o.pathID) }
        print("")
    }
    printReport(result.total, content: content, pathID: o.pathID, runs: result.n, endless: o.endless)
    if o.picks { printPicks(result.total, content: content, pathID: o.pathID, runs: result.n) }
    if let snapshotFile {
        SnapshotFile(snapshots: result.total.snapshots).save(snapshotFile)
        print("\nWrote \(result.total.snapshots.count) Backpacks to \(snapshotFile)")
    }
}
print(String(format: "\nSimulated in %.1fs", Date().timeIntervalSince(start)))
