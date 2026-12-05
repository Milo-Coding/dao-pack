import Foundation
import GameCore

/// `--fingerprint` (GDD 14x): one line per Run that changes whenever any battle, shop choice,
/// Refinement or Encounter in it plays out differently. A refactor that changes nothing about
/// play must print the same lines before and after. Every Sect and Play Style is played, and
/// a few Runs carry on into Endless. Learned Expert (M46) plays from `learned` and never into Endless.
func printFingerprint(pathIDs: [String], styles: (String) -> [PlayStyle], learned: LearnedNetwork?, content: ContentLibrary,
                      runs: Int, firstSeed: UInt64, jobs: Int) {
    struct Job { var pathID: String; var style: PlayStyle; var seed: UInt64; var endless: Bool }
    var plan: [Job] = []
    for pathID in pathIDs {
        for style in styles(pathID) {
            for i in 0..<runs {
                let isLearned = style.id == LearnedPlayer.style.id
                plan.append(Job(pathID: pathID, style: style, seed: firstSeed + UInt64(i), endless: !isLearned && i % 5 == 0))
            }
        }
    }
    let lines = parallelMap(plan.count, jobs: jobs) { i -> String in
        let job = plan[i]
        let run: Run
        var scores = ""
        if job.style.id == LearnedPlayer.style.id, let learned {
            // Every score the network gave, so a last-bit difference shows even if no choice changes.
            var observer = NoObserver()
            var digest = ScoreDigest()
            guard let played = try? LearnedPlayer.play(network: learned, content: content, seed: job.seed, pathID: job.pathID,
                                                       observer: &observer, digest: &digest) else {
                return "\(job.pathID) \(job.style.id) \(job.seed): could not play"
            }
            run = played
            scores = " scores " + String(digest.value, radix: 16)
        } else {
            run = AutoPlayer.play(content: content, seed: job.seed, pathID: job.pathID, endless: job.endless,
                                  throughRound: job.endless ? 30 : nil, style: job.style)
        }
        return "\(job.pathID) \(job.style.id) \(job.seed)\(job.endless ? " endless" : ""): " + fingerprint(run) + scores
    }
    print("\(GameCore.title) Simulator fingerprint: \(runs) Runs per Sect and Play Style from seed \(firstSeed)")
    for line in lines { print(line) }
}

/// Where a Run ended up. Total battle seconds sums the length of every battle, so it moves if
/// any one of them changes.
func fingerprint(_ run: Run) -> String {
    let s = run.state
    func items(_ list: [PlacedItem]) -> String {
        list.sorted { $0.id < $1.id }
            .map { "\($0.id):\($0.itemID)@\($0.origin.column),\($0.origin.row)r\($0.rotation)" }
            .joined(separator: " ")
    }
    return "R\(s.round) \(s.phase.fingerprintName) hp\(s.health) ss\(s.spiritStones)"
        + String(format: " t%.4f", s.battleSeconds)
        + " cells\(s.cellsBought) boss\(s.bossesDefeated) won\(s.roundsCleared)"
        + " bonusHP\(s.bonusMaxHealth) next\(s.nextInstanceID)"
        + " boons[\(s.boonIDs.joined(separator: ","))]"
        + " regions[\(s.regionIDs.joined(separator: ","))|\(s.endlessRegionIDs.joined(separator: ","))]"
        + " pack[\(items(s.backpack.items))] ring[\(items(s.storage))]"
}

private extension RunPhase {
    var fingerprintName: String {
        switch self {
        case .shop: "shop"
        case .encounter: "encounter"
        case .pavilion: "pavilion"
        case .breakthrough: "breakthrough"
        case .victory: "victory"
        case .defeat: "defeat"
        case .cashedOut: "cashedOut"
        }
    }
}
