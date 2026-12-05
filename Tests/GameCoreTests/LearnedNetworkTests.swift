import Foundation
import XCTest
@testable import GameCore

/// The Swift playback of the Learned Play Style (GDD 14aa, M46 step 3): it computes what
/// PyTorch computes, and the same weights and seed give the same Run.
///
/// `Fixtures/learned-tiny.json` is a small random network written by `ml/export.py --tiny`,
/// with observations from real Runs and PyTorch's scores for them.
final class LearnedNetworkTests: XCTestCase {
    let content = TestContent.library

    static let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("Fixtures/learned-tiny.json")

    static let network: LearnedNetwork = try! LearnedNetwork(contentsOf: fixture)

    struct Check: Decodable {
        struct Observation: Decodable {
            var global: [Double]
            var tokens: [[Double]]
            var enemies: [[Double]]
            var grid: [Double]
        }
        var obs: Observation
        var pickMask: String
        var pickLogits: [Float]
        var targetPick: Int?
        var targetLogits: [Float]?
        var bestPick: Int
    }

    func checks(_ url: URL) throws -> [Check] {
        struct File: Decodable { var checks: [Check]? }
        return try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).checks ?? []
    }

    /// The scores PyTorch gave, within float rounding (sums run in another order).
    func testMatchesPyTorch() throws {
        try assertMatchesPyTorch(Self.network, checks(Self.fixture))
    }

    /// A weights file named by `DAO_LEARNED_WEIGHTS`, exported with `--checks`, such as a full
    /// trained network: skipped without it.
    func testNamedWeightsMatchPyTorch() throws {
        guard let path = ProcessInfo.processInfo.environment["DAO_LEARNED_WEIGHTS"] else {
            throw XCTSkip("set DAO_LEARNED_WEIGHTS to a weights file with checks")
        }
        let url = URL(fileURLWithPath: path)
        try assertMatchesPyTorch(LearnedNetwork(contentsOf: url), checks(url))
    }

    func assertMatchesPyTorch(_ network: LearnedNetwork, _ checks: [Check]) throws {
        let reader = try network.fileReader()
        XCTAssertGreaterThanOrEqual(checks.count, 4)
        for (n, check) in checks.enumerated() {
            let o = LearnedObservation(global: check.obs.global, tokens: check.obs.tokens, enemies: check.obs.enemies,
                                       grid: check.obs.grid)
            let x = network.encode(o, reader: reader)
            let picks = network.pickScores(x)
            XCTAssertEqual(picks.count, check.pickLogits.count)
            for (i, (a, b)) in zip(picks, check.pickLogits).enumerated() {
                XCTAssertEqual(a, b, accuracy: 1e-3 * max(1, abs(b)), "check \(n) pick \(i)")
            }
            let open = check.pickMask.map { $0 == "1" }
            XCTAssertEqual(LearnedNetwork.best(picks, open: open), check.bestPick, "check \(n)")
            if let p = check.targetPick, let expected = check.targetLogits {
                let targets = network.targetScores(x, pick: p)
                XCTAssertEqual(targets.count, expected.count)
                for (i, (a, b)) in zip(targets, expected).enumerated() {
                    XCTAssertEqual(a, b, accuracy: 1e-3 * max(1, abs(b)), "check \(n) target \(i)")
                }
            }
        }
    }

    /// The same weights and seed give the same Run, bit for bit, played through to its end.
    func testSameSeedSameRun() throws {
        for (seed, path) in [(UInt64(1), "sword"), (2, "mage")] {
            let a = try LearnedPlayer.play(network: Self.network, content: content, seed: seed, pathID: path)
            let b = try LearnedPlayer.play(network: Self.network, content: content, seed: seed, pathID: path)
            XCTAssertEqual(a.state, b.state, path)
            XCTAssertTrue(a.isOver || a.state.phase == .victory, "the Run ends")
        }
    }

    /// The observer hears every fight, as with the AutoPlayer.
    func testObserverHearsFights() throws {
        struct Count: AutoPlayObserver {
            var will = 0, did = 0
            mutating func willFight(_ run: Run) { will += 1 }
            mutating func didFight(_ report: BattleReport, round: Int, shopped: Bool) { did += 1 }
        }
        var count = Count()
        _ = try LearnedPlayer.play(network: Self.network, content: content, seed: 3, pathID: "formation", observer: &count)
        XCTAssertGreaterThan(count.did, 0)
        XCTAssertEqual(count.will, count.did)
    }

    /// Ids are looked up by name: an Item the network never saw reads as "none", and the rest
    /// keep their rows however the content orders them.
    func testVocabularyByID() throws {
        let network = Self.network
        let fileItems = network.file.vocab["item"]!
        let space = LearnedSpace(content: content)
        let reader = try network.reader(for: space)
        for (i, id) in space.itemIDs.enumerated() {
            XCTAssertEqual(reader.itemMap[i + 1], (fileItems.firstIndex(of: id) ?? -1) + 1, id)
        }
        let fields = Fields(global: LearnedObservation.globalFields(space), token: LearnedObservation.tokenFields,
                            enemy: LearnedObservation.enemyFields, grid: LearnedObservation.gridFields)
        var vocab = network.file.vocab
        vocab["item"] = ["new_item"] + fileItems.reversed()
        let moved = try network.reader(fields: fields, vocab: vocab)
        XCTAssertEqual(moved.itemMap[1], 0)
        XCTAssertEqual(moved.itemMap[2], fileItems.count)
    }

    /// Weights for another observation version are refused.
    func testRefusesAnotherObservationVersion() throws {
        var json = try JSONSerialization.jsonObject(with: Data(contentsOf: Self.fixture)) as! [String: Any]
        json["observationVersion"] = LearnedObservation.version + 1
        json["checks"] = nil
        let data = try JSONSerialization.data(withJSONObject: json)
        XCTAssertThrowsError(try LearnedNetwork(data: data)) { error in
            XCTAssertEqual(error as? LearnedNetwork.LoadError, .observationVersion(LearnedObservation.version + 1))
        }
    }
}
