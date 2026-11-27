import XCTest
@testable import GameCore

/// The Region Map (GDD 14p, M23).
final class RegionMapTests: XCTestCase {
    let content = TestContent.library

    func testTheMapShowsTheRegionsSixRoundsWithItsEncounterAndBoss() {
        let run = Run(content: content, seed: 3)
        let map = run.regionMap
        XCTAssertEqual(map.regionName, run.region?.name)
        XCTAssertEqual(map.nodes.map(\.round), Array(1...6))
        XCTAssertEqual(map.nodes.last?.kind, .boss)
        XCTAssertEqual(map.nodes.filter { $0.kind == .encounter }.count, 1, "one Fortuitous Encounter")
        XCTAssertEqual(map.nodes.first?.kind, .fight, "never the first Round")
        XCTAssertEqual(map.currentIndex, 0)
        XCTAssertTrue(map.nodes.allSatisfy { !$0.cleared })
        XCTAssertTrue(map.breakthroughAfterBoss)
    }

    func testEachNodeLinksToTheNextSoBranchesCanBeAddedLater() {
        let map = Run(content: content, seed: 3).regionMap
        for (a, b) in zip(map.nodes, map.nodes.dropFirst()) { XCTAssertEqual(a.next, [b.round]) }
        XCTAssertEqual(map.nodes.last?.next, [])
    }

    func testClearedNodesAndTheLastRegionHasNoBreakthrough() {
        var state = Run(content: content, seed: 3).state
        state.round = 16
        let map = Run(content: content, state: state).regionMap
        XCTAssertEqual(map.nodes.map(\.round), Array(13...18))
        XCTAssertEqual(map.nodes.filter(\.cleared).map(\.round), [13, 14, 15])
        XCTAssertEqual(map.currentIndex, 3)
        XCTAssertFalse(map.breakthroughAfterBoss, "Boss 3 ends the Run or leads to Endless")
    }

    func testTheEncounterNodeMatchesTheRoundsPlan() {
        // The node marked as the Encounter is the Round the Run will face it in.
        var run = Run(content: content, seed: 21)
        let encounter = run.regionMap.nodes.first { $0.kind == .encounter }!.round
        var state = run.state
        state.round = encounter - 1
        run = Run(content: content, state: state)
        XCTAssertEqual(run.regionMap.nodes.first { $0.kind == .encounter }?.round, encounter)
    }
}
