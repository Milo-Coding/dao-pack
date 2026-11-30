import XCTest
@testable import GameCore

/// `AutoPlayer.play` tells an observer what happens, so the Simulator only counts (GDD 14x).
final class AutoPlayObserverTests: XCTestCase {
    struct Recorder: AutoPlayObserver {
        var rounds: [Int] = []
        var beforeBattle = 0
        var choices: [EncounterChoice] = []
        var unshopped = 0
        mutating func willFight(_ run: Run) { beforeBattle += 1 }
        mutating func didFight(_ report: BattleReport, round: Int, shopped: Bool) {
            rounds.append(round)
            if !shopped { unshopped += 1 }
        }
        mutating func didChoose(_ choice: EncounterChoice, before: Run) { choices.append(choice) }
    }

    func testEveryBattleAndEncounterIsReported() {
        var recorder = Recorder()
        let run = AutoPlayer.play(content: TestContent.library, seed: 4, throughRound: 7, observer: &recorder)
        XCTAssertEqual(recorder.beforeBattle, recorder.rounds.count)
        XCTAssertEqual(recorder.rounds, recorder.rounds.sorted(), "one battle per Round, in order")
        XCTAssertEqual(recorder.rounds.count + recorder.choices.count, min(7, run.roundsCleared + (run.isOver ? 1 : 0)))
        XCTAssertEqual(recorder.choices.count, 1, "one Fortuitous Encounter in the first Region")
        XCTAssertEqual(recorder.unshopped, 0)
    }

    func testTheSameRunWithOrWithoutAnObserver() {
        var recorder = Recorder()
        let watched = AutoPlayer.play(content: TestContent.library, seed: 6, pathID: "alchemy", throughRound: 6, observer: &recorder)
        let plain = AutoPlayer.play(content: TestContent.library, seed: 6, pathID: "alchemy", throughRound: 6)
        XCTAssertEqual(watched.state, plain.state)
    }

    func testAFrozenBackpackWalksOnAndStillFights() {
        var recorder = Recorder()
        _ = AutoPlayer.play(content: TestContent.library, seed: 4, throughRound: 6, freezeAfter: 1, observer: &recorder)
        XCTAssertTrue(recorder.choices.isEmpty, "a frozen Backpack Walks on, which is not a choice the AutoPlayer weighs")
        XCTAssertGreaterThan(recorder.unshopped, 0)
    }
}
