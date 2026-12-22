import Foundation
import GameCore
import XCTest
@testable import WebBridge

/// The web app's bridge drives GameCore the way the iOS app's AppModel does (ADR 0014).
final class BridgeTests: XCTestCase {
    static let contentDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Content")

    /// Every JSON file in Content/, as the page fetches them.
    static let files: [String: String] = {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: contentDirectory.path)) ?? []
        var files: [String: String] = [:]
        for name in names where name.hasSuffix(".json") {
            files[name] = try? String(contentsOf: contentDirectory.appendingPathComponent(name), encoding: .utf8)
        }
        return files
    }()

    private func start(saves: [String: String] = [:]) throws -> (Bridge, [String: Any]) {
        let bridge = Bridge()
        let reply = try call(bridge, ["cmd": "init", "files": Self.files, "saves": saves, "today": 740_000])
        return (bridge, reply)
    }

    @discardableResult
    private func call(_ bridge: Bridge, _ request: [String: Any]) throws -> [String: Any] {
        let data = try JSONSerialization.data(withJSONObject: request)
        let text = try bridge.reply(to: Request(data)).serialized()
        return try JSONSerialization.jsonObject(with: Data(text.utf8)) as! [String: Any]
    }

    private func run(_ reply: [String: Any]) -> [String: Any]? {
        (reply["state"] as? [String: Any])?["run"] as? [String: Any]
    }

    func testInitSendsCatalogAndHome() throws {
        let (_, reply) = try start()
        let catalog = try XCTUnwrap(reply["catalog"] as? [String: Any])
        XCTAssertEqual((catalog["items"] as? [String: Any])?.count, TestContentCount.items)
        let state = try XCTUnwrap(reply["state"] as? [String: Any])
        XCTAssertEqual(state["screen"] as? String, "home")
        XCTAssertEqual(state["music"] as? String, "menu")
        XCTAssertEqual(state["scene"] as? String, "scenes/sect_gate.png")
        let ambiences = try XCTUnwrap((reply["catalog"] as? [String: Any])?["ambiences"] as? [String: [String: Any]])
        XCTAssertEqual(ambiences.count, 19)
        XCTAssertEqual((ambiences["scenes/sect_gate.png"]?["rows"] as? [Any])?.count, 2)
    }

    func testRunSavesAndResumes() throws {
        let (bridge, _) = try start()
        let started = try call(bridge, ["cmd": "startRun", "path": "sword", "cultivator": "sword_disciple", "seed": "12345"])
        let writes = try XCTUnwrap(started["writes"] as? [String: Any])
        let save = try XCTUnwrap(writes["run.json"] as? String)
        XCTAssertNotNil(writes["meta.json"] as? String)
        XCTAssertNotNil(run(started)?["shop"])
        let scene = (started["state"] as? [String: Any])?["scene"] as? String
        XCTAssertTrue(["thunder_peak_foothills", "bamboo_sea"].contains { scene == "scenes/\($0).png" }, scene ?? "no Scene")

        // A new page with the same saves asks to carry on, then resumes on the same Round.
        let (again, reply) = try start(saves: ["run.json": save, "meta.json": writes["meta.json"] as! String])
        let state = try XCTUnwrap(reply["state"] as? [String: Any])
        XCTAssertEqual(state["askToContinue"] as? Bool, true)
        let resumed = try call(again, ["cmd": "continueRun"])
        XCTAssertEqual(run(resumed)?["round"] as? Int, 1)
    }

    func testBuyPlaceAndFight() throws {
        let (bridge, _) = try start(saves: ["settings.json": #"{"schemaVersion":1,"settings":{"haptics":true,"soundEffects":true,"music":true,"tutorialStep":0,"guidedRunDone":true,"seenTips":[]}}"#])
        var reply = try call(bridge, ["cmd": "startRun", "path": "sword", "cultivator": "sword_disciple", "seed": "777"])
        let shop = try XCTUnwrap(run(reply)?["shop"] as? [String: Any])
        let offers = try XCTUnwrap(shop["offers"] as? [Any])
        let slot = try XCTUnwrap(offers.firstIndex { ($0 as? [String: Any])?["affordable"] as? Bool == true })
        // Buy into the Storage Ring, which always has room at the start, then place it.
        reply = try call(bridge, ["cmd": "buyToStorage", "slot": slot, "rotation": 0])
        XCTAssertEqual(reply["effects"] as? [String], ["buy"])
        let stored = try XCTUnwrap((run(reply)?["shop"] as? [String: Any])?["storage"] as? [[String: Any]])
        XCTAssertFalse(stored.isEmpty)

        reply = try call(bridge, ["cmd": "fight"])
        let battle = try XCTUnwrap(run(reply)?["battle"] as? [String: Any])
        XCTAssertNotNil(battle["events"] as? [Any])
        XCTAssertEqual((reply["state"] as? [String: Any])?["music"] as? String, "battle")
        // Where everyone stands, for the sprites the page says it draws.
        let enemies = try XCTUnwrap(battle["enemies"] as? [Any]), measures = [48, 8, 134, 154, 34, 41, 129, 158, 160, 128]
        XCTAssertEqual((battle["deaths"] as? [Any])?.count, enemies.count)
        let arena = try call(bridge, ["cmd": "arena", "width": 400, "height": 550, "tick": 3.5, "measures": Array(repeating: measures, count: enemies.count + 1)])
        let places = try XCTUnwrap(arena["result"] as? [[String: Any]])
        XCTAssertEqual(places.count, enemies.count + 1)
        XCTAssertNotNil(places[0]["footY"] as? Double)
        XCTAssertNil(arena["state"])
        reply = try call(bridge, ["cmd": "finishBattle"])
        XCTAssertNil(run(reply)?["battle"])
        XCTAssertTrue(try call(bridge, ["cmd": "arena", "measures": [measures]])["result"] is NSNull)
    }

    func testSameSeedSameRun() throws {
        func firstOffers() throws -> String {
            let (bridge, _) = try start()
            let reply = try call(bridge, ["cmd": "startRun", "path": "sword", "cultivator": "sword_disciple", "seed": "424242"])
            let shop = try XCTUnwrap(run(reply)?["shop"] as? [String: Any])
            return "\(shop["offers"] ?? "")"
        }
        XCTAssertEqual(try firstOffers(), try firstOffers())
    }

    func testUnknownCommandIsAnError() throws {
        let (bridge, _) = try start()
        let reply = Bridge.parse(bridge.handle(Array(#"{"cmd":"nope"}"#.utf8)))
        XCTAssertNotNil(reply["error"])
    }

    func testSynthRepliesWithSamples() throws {
        let (bridge, _) = try start()
        let bytes = bridge.handle(Array(#"{"cmd":"synth","name":"buy","kind":"effect","sampleRate":22050}"#.utf8))
        XCTAssertGreaterThan(bytes.count, 100)
        XCTAssertEqual(bytes.count % 4, 0)
    }
}

enum TestContentCount {
    static let items = (try? ContentLibrary.load(from: BridgeTests.contentDirectory).items.count) ?? -1
}

extension Bridge {
    static func parse(_ bytes: [UInt8]) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: Data(bytes)) as? [String: Any]) ?? [:]
    }
}
