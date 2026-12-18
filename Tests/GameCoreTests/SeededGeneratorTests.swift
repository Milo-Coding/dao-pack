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

    /// Reference picks for seed 42, worked out with 64-bit arithmetic outside Swift. The web
    /// app runs `GameCore` as 32-bit WebAssembly, and must pick the same as the iOS app.
    func testPicksAreTheSameOnEveryPlatform() {
        var g = SeededGenerator(seed: 42)
        XCTAssertEqual([7, 100, 3, 1000, 2, 52, 9, 1].map { g.int(below: $0) }, [5, 15, 0, 344, 0, 45, 1, 0])
    }

    /// On 64-bit platforms the pick is what `Int.random(in:using:)` gave, so Runs saved
    /// before it keep playing the same.
    func testPicksMatchWhatIOSPickedBefore() throws {
        try XCTSkipIf(Int.bitWidth != 64)
        var a = SeededGenerator(seed: 9)
        var b = SeededGenerator(seed: 9)
        for n in [1, 2, 3, 5, 7, 10, 52, 100, 1000, 123_457] + Array(1...60) {
            XCTAssertEqual(a.int(below: n), Int.random(in: 0..<n, using: &b))
        }
    }

    /// `Int.random(in:using:)` picks by the platform's word size, so `GameCore` must not use it.
    func testGameCoreDrawsEveryPickWithTheSeededGenerator() throws {
        let sources = TestContent.directory.deletingLastPathComponent().appendingPathComponent("Sources/GameCore")
        for file in try FileManager.default.contentsOfDirectory(atPath: sources.path) where file.hasSuffix(".swift") {
            let code = try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
            let lines = code.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            XCTAssertFalse(lines.contains { $0.contains(".random(in:") }, "\(file) uses .random(in:); use SeededGenerator.int(below:)")
        }
    }

    func testSaveSchemaVersionStartsAtOne() {
        XCTAssertEqual(GameCore.saveSchemaVersion, 1)
    }
}
