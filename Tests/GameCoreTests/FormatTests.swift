import XCTest
@testable import GameCore

/// GameCore formats numbers without full Foundation so the web build stays small (ADR 0014).
/// These pin the output to the C formats it replaced, so the iOS text does not change.
final class FormatTests: XCTestCase {
    private let samples: [Double] = [0, 0.04, 0.05, 0.1, 0.15, 0.25, 0.35, 0.5, 0.55, 0.75, 0.8, 0.95, 1, 1.05,
                                     1.2, 1.25, 1.333, 1.5, 1.75, 2.25, 2.5, 2.675, 3.14159, 9.95, 9.99, 10, 12.345,
                                     99.995, 120, 0.333333, 0.666666, 7.0 / 3, 1e-3, 123456.0, -1.25, -0.04]

    func testFixedMatchesPrintf() {
        for value in samples {
            for digits in 0...2 {
                XCTAssertEqual(Format.fixed(value, digits: digits), String(format: "%.\(digits)f", value), "\(value) to \(digits)")
            }
        }
    }

    func testGeneralMatchesPrintf() {
        for value in samples where abs(value) >= 1e-4 && abs(value) < 1e6 {
            XCTAssertEqual(Format.general(value), String(format: "%g", value), "\(value)")
        }
    }

    func testCapitalizedWordsMatchesFoundation() {
        for word in Element.allCases.map(\.rawValue) + ItemType.allCases.map(\.rawValue) + ["two words", "mIxEd"] {
            XCTAssertEqual(word.capitalizedWords, word.capitalized)
        }
    }

    func testTrimmingWhitespace() {
        XCTAssertEqual("  Hits hard. \t".trimmingWhitespace, "Hits hard.")
        XCTAssertEqual("".trimmingWhitespace, "")
    }
}
