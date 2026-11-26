import XCTest
@testable import GameCore

/// Every Item plays a Motion when it triggers (GDD 14p, M21).
final class MotionTests: XCTestCase {
    func testTypesHaveStandardMotions() {
        XCTAssertEqual(Motion.standard(for: .weapon), .swing)
        XCTAssertEqual(Motion.standard(for: .beast), .pounce)
        XCTAssertEqual(Motion.standard(for: .pill), .quaff)
        XCTAssertEqual(Motion.standard(for: .scroll), .unfurl)
        XCTAssertEqual(Motion.standard(for: .flag), .wave)
        XCTAssertEqual(Motion.standard(for: .charm), .glow)
    }

    func testAnItemMayNameItsOwnMotion() {
        let lib = TestContent.library
        XCTAssertEqual(lib.item("iron_spear")?.resolvedMotion, .thrust)
        XCTAssertEqual(lib.item("flying_dagger")?.resolvedMotion, .throw)
        XCTAssertEqual(lib.item("bronze_gong")?.resolvedMotion, .ring)
        XCTAssertEqual(lib.item("rusty_jian")?.resolvedMotion, .swing)
    }

    func testOnlyAttacksTravelToTheEnemy() {
        XCTAssertTrue(Motion.swing.travels)
        XCTAssertFalse(Motion.quaff.travels)
    }
}
