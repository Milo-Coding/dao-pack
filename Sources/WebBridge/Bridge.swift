#if os(WASI)
import FoundationEssentials
#else
import Foundation
#endif
import GameCore

/// Turns the page's JSON requests into WebApp calls and replies (ADR 0014).
///
/// Every reply is a JSON object: `state` (what to draw), `writes` (files to save, null to
/// delete), `effects` (sound effects to play), `haptic`, `toast`, and `result` for queries.
/// The one exception is `synth`, which replies with raw little-endian Float32 samples.
public final class Bridge {
    nonisolated(unsafe) public static let shared = Bridge()

    public private(set) var app: WebApp?

    public init() {}

    public func handle(_ request: [UInt8]) -> [UInt8] {
        do {
            let request = try Request(Data(request))
            if request.command == "synth" { return synth(request) }
            return Array(try reply(to: request).serialized().utf8)
        } catch {
            return Array(JSON.object([("error", .string("\(error)"))]).serialized().utf8)
        }
    }

    /// Handles one request. Public so tests can drive the bridge without bytes.
    public func reply(to request: Request) throws -> JSON {
        if request.command == "init" {
            let files = request.strings("files").mapValues { Data($0.utf8) }
            let app = try WebApp(contentFiles: files, saves: request.strings("saves"), today: request.int("today") ?? 0)
            self.app = app
            return envelope(app, extra: [("catalog", app.catalog)])
        }
        guard let app else { throw BridgeError.noContent }
        // Asked on every pointer move while dragging, so it skips the state.
        if request.command == "canOccupy" { return canOccupy(request, app: app) }
        // Asked for as the arena moves, so it carries no state either.
        if request.command == "arena" {
            return ["result": app.arenaJSON(width: request.double("width") ?? 0, height: request.double("height") ?? 0,
                                            tick: request.double("tick") ?? 0, measures: request.intRows("measures"))]
        }
        if let today = request.int("today") { app.today = today }
        let result = try perform(request, on: app)
        return envelope(app, extra: result.map { [("result", $0)] } ?? [])
    }

    public func reply(json: String) throws -> JSON { try reply(to: Request(Data(json.utf8))) }

    private func envelope(_ app: WebApp, extra: [(String, JSON)]) -> JSON {
        let writes: [(String, JSON)] = app.writes.sorted { $0.key.rawValue < $1.key.rawValue }.map { ($0.key.rawValue, $0.value.json) }
        let pairs: [(String, JSON)] = [
            ("state", app.state),
            ("writes", .object(writes)),
            ("effects", .array(app.effects.map(JSON.string))),
            ("haptic", app.haptic.json),
            ("toast", app.toast.json),
        ] + extra
        app.writes = [:]
        app.effects = []
        app.haptic = nil
        app.toast = nil
        return .object(pairs)
    }

    /// Runs one command. Returns a result for queries, nil for actions.
    private func perform(_ r: Request, on app: WebApp) throws -> JSON? {
        func int(_ key: String) -> Int { r.int(key) ?? -1 }
        switch r.command {
        case "state": break
        // Navigation and meta
        case "screen":
            if let screen = r.string("screen").flatMap(WebApp.Screen.init(rawValue:)) { app.screen = screen }
        case "dismissContinue": app.askToContinue = false
        case "continueRun": app.continueRun()
        case "startRun":
            guard let path = r.string("path"), let cultivator = r.string("cultivator") else { throw BridgeError.badRequest }
            app.startRun(pathID: path, cultivatorID: cultivator, seed: r.seed("seed") ?? 1)
        case "leaveRun": app.leaveRun()
        case "checkIn": app.checkIn()
        case "dismissCheckIn": app.checkInResult = nil
        case "unlock": app.unlock(r.string("item") ?? "")
        case "buyCultivator": app.buyCultivator(r.string("cultivator") ?? "")
        case "buySkin": app.buySkin(r.string("skin") ?? "")
        case "equipSkin": app.equipSkin(r.string("skin"), cultivator: r.string("cultivator") ?? "")
        case "buyTheme": app.buyTheme(r.string("theme") ?? "")
        case "selectTheme": app.selectTheme(r.string("theme") ?? "")
        case "drawFateLot": app.drawFateLot(path: r.string("path") ?? "", seed: r.seed("seed") ?? 1)
        case "dismissFateLot": app.fateLotResult = nil
        case "setting":
            let on = r.bool("value") ?? true
            switch r.string("name") {
            case "haptics": app.updateSettings { $0.haptics = on }
            case "soundEffects": app.updateSettings { $0.soundEffects = on }
            case "music": app.updateSettings { $0.music = on }
            default: throw BridgeError.badRequest
            }
        case "replayTutorial":
            app.updateSettings { $0.replayTutorial() }
            app.toast = "The tutorial will play again"
        case "resetProgress": app.resetProgress()
        // Run actions
        case "buyCell": if let cell = r.cell("cell") { app.buyCell(cell) }
        case "buy": if let origin = r.cell("origin") { app.buy(slot: int("slot"), at: origin, rotation: r.int("rotation") ?? 0) }
        case "buyToStorage": app.buyToStorage(slot: int("slot"), rotation: r.int("rotation") ?? 0)
        case "sell": app.sell(int("id"))
        case "toggleSeal": app.toggleSeal(slot: int("slot"))
        case "reroll": app.reroll()
        case "rotate": app.rotate(int("id"))
        case "rotatedOffer": app.rotatedOffer()
        case "store": app.store(int("id"))
        case "move": if let origin = r.cell("origin") { app.move(int("id"), to: origin, rotation: r.int("rotation")) }
        case "chooseBoon": app.chooseBoon(r.string("boon") ?? "")
        case "fight": app.fight()
        case "enterEncounter": app.enterEncounter()
        case "chooseEncounter":
            let options = app.encounterOptions
            let index = int("index")
            guard options.indices.contains(index) else { throw BridgeError.badRequest }
            app.chooseEncounterOption(options[index].choice)
        case "passPavilion": app.passPavilion()
        case "cashOut": app.cashOut()
        case "continueEndless": app.continueEndless()
        case "battleEnded": app.battleEnded()
        case "pauseBattle": app.pauseBattle(at: r.double("tick") ?? 0)
        case "finishBattle": app.finishBattle()
        case "showRegionMap": app.regionMap = false
        case "closeRegionMap": app.regionMap = nil
        case "tutorialGotIt": app.tutorialDid([.gotIt])
        case "skipTutorial": app.skipTutorial()
        case "dismissTip": if let topic = r.string("topic").flatMap(TipTopic.init(rawValue:)) { app.dismissTip(topic) }
        // Queries
        case "sectSheet": return app.sectSheetJSON(pathID: r.string("path") ?? "", randomSeed: r.seed("randomSeed"))
        case "randomPath":
            guard let path = app.meta.randomPath(seed: r.seed("seed") ?? 1, content: app.content) else { return .null }
            return .string(path.id)
        case "codex": return app.codexJSON(itemID: r.string("item") ?? "", hidden: r.bool("hidden") ?? false)
        case "collectionDetail": return app.collectionDetailJSON(r.string("item") ?? "")
        case "sounds":
            let bank = app.sounds
            return [
                "effects": .array((bank?.effects.keys.sorted() ?? []).map(JSON.string)),
                "music": .array((bank?.music.keys.sorted() ?? []).map(JSON.string)),
                "crossfadeSeconds": .double(bank?.crossfadeSeconds ?? 0.6),
            ]
        default: throw BridgeError.unknownCommand(r.command)
        }
        return nil
    }

    /// Where a dragged Item would land and whether it fits there (the drop preview).
    private func canOccupy(_ r: Request, app: WebApp) -> JSON {
        guard let pack = app.run?.state.backpack, let origin = r.cell("origin"),
              let def = app.content.item(r.string("item") ?? "") else { return ["result": .null] }
        let cells = Footprint.rotate(def.footprint, quarterTurns: r.int("rotation") ?? 0).map { $0.offset(by: origin) }
        let ignoring: Set<Int> = r.int("ignoring").map { [$0] } ?? []
        return ["result": ["cells": .array(cells.filter(pack.isOnGrid).map(\.json)), "legal": .bool(pack.canOccupy(cells, ignoring: ignoring))]]
    }

    /// One sound effect or music loop, synthesized by GameCore, as Float32 samples.
    private func synth(_ r: Request) -> [UInt8] {
        guard let bank = app?.sounds, let name = r.string("name") else { return [] }
        let rate = r.double("sampleRate") ?? 44_100
        let samples: [Float]
        if r.string("kind") == "music" {
            guard let loop = bank.music[name] else { return [] }
            samples = Synth.music(loop, sampleRate: rate)
        } else {
            guard let tones = bank.effects[name] else { return [] }
            samples = Synth.effect(tones, sampleRate: rate)
        }
        var bytes = [UInt8]()
        bytes.reserveCapacity(samples.count * 4)
        for sample in samples {
            let bits = sample.bitPattern
            bytes.append(UInt8(bits & 0xFF))
            bytes.append(UInt8((bits >> 8) & 0xFF))
            bytes.append(UInt8((bits >> 16) & 0xFF))
            bytes.append(UInt8((bits >> 24) & 0xFF))
        }
        return bytes
    }
}
