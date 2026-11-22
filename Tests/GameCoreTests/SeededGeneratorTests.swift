import XCTest
@testable import GameCore

final class SeededGeneratorTests: XCTestCase {
    func testSameSeedGivesSameSequence() {
        var a = SeededGenerator(seed: 42)
        var b = SeededGenerator(seed: 42)
        XCTAssertEqual((0..<100).map { _ in a.next() }, (0..<100).map { _ in b.next() })
    }

    func testDifferentSeedsDiverge() {
        var a = SeededGenerator(seed: 1)
        var b = SeededGenerator(seed: 2)
        XCTAssertNotEqual((0..<10).map { _ in a.next() }, (0..<10).map { _ in b.next() })
    }

    /// Reference value for SplitMix64 with seed 0. Guards against accidental changes
    /// that would silently alter every saved seed's Run.
    func testKnownReferenceValue() {
        var g = SeededGenerator(seed: 0)
        XCTAssertEqual(g.next(), 0xE220_A839_7B1D_CDAF)
    }

    func testSaveSchemaVersionStartsAtOne() {
        XCTAssertEqual(GameCore.saveSchemaVersion, 1)
    }
}
