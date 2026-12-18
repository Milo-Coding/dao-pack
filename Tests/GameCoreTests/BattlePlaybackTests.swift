import XCTest
@testable import GameCore

/// A fight closed partway through resumes paused with its own Run (GDD 14o).
final class BattlePlaybackTests: XCTestCase {
    let content = TestContent.library

    func fought() throws -> (run: Run, playback: BattlePlayback) {
        var run = Run(content: content, seed: 7, pathID: "sword")
        let before = run.state.backpack
        let report = try run.fight()
        let playback = BattlePlayback(seed: run.state.seed, round: run.state.round, tick: Double(report.ticks) / 2,
                                      report: report, backpack: before)
        return (run, playback)
    }

    func testPlaybackRoundTrips() throws {
        let (_, playback) = try fought()
        XCTAssertEqual(try BattlePlayback.decode(playback.encode()), playback)
    }

    func testResumesOnlyItsOwnRunAndRound() throws {
        let (run, playback) = try fought()
        XCTAssertTrue(playback.resumes(run.state))
        var other = run.state
        other.seed += 1
        XCTAssertFalse(playback.resumes(other), "another Run's fight is not resumed")
        other = run.state
        other.round += 1
        XCTAssertFalse(playback.resumes(other), "a fight from an earlier Round is not resumed")
    }

    func testAWatchedFightDoesNotResume() throws {
        var (run, playback) = try fought()
        playback.tick = Double(playback.report.ticks)
        XCTAssertFalse(playback.resumes(run.state))
        _ = run
    }

    func testFoughtRoundIsTheRoundOfTheFightNotTheNextOne() throws {
        let (run, playback) = try fought()
        var won = run.state
        won.phase = .shop
        won.roundsCleared = 4
        won.round = 5
        XCTAssertEqual(playback.foughtRound(in: won), 4, "a win has already moved the saved Run on to Round 5")
        var lost = run.state
        lost.phase = .defeat
        lost.roundsCleared = 2
        lost.round = 3
        XCTAssertEqual(playback.foughtRound(in: lost), 3, "a loss leaves the Round where it was")
    }

    func testOtherSchemaVersionsAreRefused() throws {
        var (_, playback) = try fought()
        playback.schemaVersion = GameCore.saveSchemaVersion + 1
        XCTAssertThrowsError(try BattlePlayback.decode(playback.encode()))
    }
}
