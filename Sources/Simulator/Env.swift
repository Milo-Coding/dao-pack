import Foundation
import GameCore

// The step mode for training the Learned Play Style (GDD 14aa, M46 step 1). One Run at a time
// over JSON lines: each line on stdin is a command, and each answer is one line on stdout.
//
//   {"cmd":"spec"}                                   the sizes, field names and vocabularies
//   {"cmd":"reset","seed":1,"path":"sword"}           a new Run ("cultivator" is optional)
//   {"cmd":"targets","pick":12}                       the target mask after that pick
//   {"cmd":"step","pick":12,"target":40}              take an action ("target" only if needed)
//   {"cmd":"demo","seed":5,"path":"mage"}              the heuristic Expert's Run ("cultivator" optional)
//   {"cmd":"quit"}
//
// "reset" and "step" answer with the Run's state: "obs" (global, tokens, enemies, grid) and
// "pickMask"; "step" adds "reward", "done" and "won". Masks are strings of 0 and 1. A refused
// command answers {"error": ...} and changes nothing.
//
// "demo" is the one command with more than one line: first {"demo": N, "won", "complete"},
// then N states, each as "reset" gives it plus the Expert's "pick", "target" (or null),
// "targetMask" (or null) and "reward". It leaves the current Run as it was.

/// The protocol's version, bumped when a command or answer changes.
let envProtocolVersion = 2

func runEnv(content: ContentLibrary, contentPath: String) {
    // Fully buffered, flushed once per answer: one write per line, on every system.
    setvbuf(stdout, nil, _IOFBF, 1 << 16)
    let space = LearnedSpace(content: content)
    let hash = contentHash(contentPath)
    var env: LearnedEnvironment?

    func send(_ object: [String: Any]) {
        if let data = try? JSONSerialization.data(withJSONObject: object), let line = String(data: data, encoding: .utf8) {
            print(line)
        } else {
            print("{\"error\":\"could not encode the answer\"}")
        }
        fflush(stdout)
    }
    func bits(_ mask: [Bool]) -> String { mask.map { $0 ? "1" : "0" }.joined() }
    /// The Run's state, written by hand: Foundation's JSONSerialization took most of a step's
    /// time on Windows (M46 step 1).
    func sendState(_ env: LearnedEnvironment, step: LearnedStep? = nil, demo: LearnedDemonstration.Step? = nil) {
        let o = env.observation()
        var w = JSONLineWriter()
        w.raw("{\"round\":"); w.number(Double(env.run.state.round))
        w.raw(",\"phase\":"); w.string(phaseName(env.run.state.phase))
        w.raw(",\"obs\":{\"global\":"); w.array(o.global)
        w.raw(",\"tokens\":"); w.arrays(o.tokens)
        w.raw(",\"enemies\":"); w.arrays(o.enemies)
        w.raw(",\"grid\":"); w.array(o.grid)
        w.raw("},\"pickMask\":"); w.string(bits(env.pickMask()))
        if let step {
            w.raw(",\"reward\":"); w.number(step.reward)
            w.raw(",\"done\":"); w.raw(step.done ? "true" : "false")
            w.raw(",\"won\":"); w.raw(step.won ? "true" : "false")
        }
        if let demo {
            w.raw(",\"pick\":"); w.number(Double(demo.pick))
            w.raw(",\"target\":")
            if let target = demo.target { w.number(Double(target)) } else { w.raw("null") }
            w.raw(",\"targetMask\":")
            if demo.target != nil { w.string(bits(env.targetMask(pick: demo.pick))) } else { w.raw("null") }
            w.raw(",\"reward\":"); w.number(demo.reward)
        }
        w.raw("}\n")
        w.write()
    }

    while let line = readLine() {
        guard let data = line.data(using: .utf8),
              let command = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let cmd = command["cmd"] as? String else {
            send(["error": "not a command"]); continue
        }
        switch cmd {
        case "spec":
            send([
                "protocol": envProtocolVersion, "observationVersion": LearnedObservation.version, "contentHash": hash,
                "pickCount": space.pickCount, "targetCount": space.targetCount,
                "columns": space.columns, "rows": space.rows,
                "slots": ["offer": space.offerSlots, "owned": space.ownedSlots, "encounter": space.encounterSlots,
                          "boon": space.boonSlots, "enemy": LearnedObservation.enemySlots],
                "picks": ["offer": space.offerBase, "owned": space.ownedBase, "seal": space.sealBase,
                          "reroll": space.rerollPick, "buyCell": space.buyCellPick, "fight": space.fightPick,
                          "passPavilion": space.passPavilionPick, "enterEncounter": space.enterEncounterPick,
                          "encounter": space.encounterBase, "boon": space.boonBase],
                "targets": ["place": 0, "storage": space.storageTarget, "sell": space.sellTarget],
                "fields": ["global": LearnedObservation.globalFields(space), "token": LearnedObservation.tokenFields,
                           "enemy": LearnedObservation.enemyFields, "grid": LearnedObservation.gridFields],
                "vocab": ["item": space.itemIDs, "enemy": space.enemyIDs, "cultivator": space.cultivatorIDs,
                          "path": space.pathIDs, "boon": space.boonIDs, "region": space.regionIDs,
                          "encounter": space.encounterIDs],
                // Each Cultivator's Sect, so the trainer can start a Run as any of them.
                "cultivatorPaths": Dictionary(uniqueKeysWithValues: content.cultivators.map { ($0.id, $0.path) }),
                "shopActionCap": LearnedEnvironment.defaultShopActionCap,
                "roundReward": LearnedEnvironment.defaultRoundReward,
            ])
        case "reset":
            let seed = UInt64(max(0, jsonInt(command["seed"]) ?? 1))
            let path = command["path"] as? String ?? "sword"
            let cultivator = command["cultivator"] as? String
            guard content.path(path) != nil else { send(["error": "unknown Sect \(path)"]); continue }
            if let cultivator, content.cultivator(cultivator)?.path != path {
                send(["error": "unknown Cultivator \(cultivator) for \(path)"]); continue
            }
            let fresh = LearnedEnvironment(content: content, seed: seed, pathID: path, cultivatorID: cultivator, space: space)
            env = fresh
            sendState(fresh)
        case "targets":
            guard let current = env else { send(["error": "no Run: reset first"]); continue }
            guard let pick = jsonInt(command["pick"]) else { send(["error": "no pick"]); continue }
            send(["targetMask": bits(current.targetMask(pick: pick))])
        case "step":
            guard var current = env else { send(["error": "no Run: reset first"]); continue }
            guard let pick = jsonInt(command["pick"]) else { send(["error": "no pick"]); continue }
            do {
                let result = try current.step(pick: pick, target: jsonInt(command["target"]))
                env = current
                sendState(current, step: result)
            } catch {
                send(["error": "\(error)"])
            }
        case "demo":
            let seed = UInt64(max(0, jsonInt(command["seed"]) ?? 1))
            let path = command["path"] as? String ?? "sword"
            let cultivator = command["cultivator"] as? String
            guard content.path(path) != nil else { send(["error": "unknown Sect \(path)"]); continue }
            if let cultivator, content.cultivator(cultivator)?.path != path {
                send(["error": "unknown Cultivator \(cultivator) for \(path)"]); continue
            }
            let demo = LearnedDemonstration(content: content, seed: seed, pathID: path, cultivatorID: cultivator, space: space)
            send(["demo": demo.steps.count, "won": demo.won, "complete": demo.complete])
            for step in demo.steps { sendState(step.before, demo: step) }
        case "quit":
            return
        default:
            send(["error": "unknown command \(cmd)"])
        }
    }
}

/// Builds one JSON line as bytes and writes it in one go. Numbers are written as 32-bit floats
/// (about 7 digits), plenty for a network's inputs and much shorter than full doubles.
struct JSONLineWriter {
    var out: [UInt8] = []

    init() { out.reserveCapacity(1 << 14) }

    mutating func raw(_ s: String) { out.append(contentsOf: s.utf8) }

    mutating func number(_ d: Double) {
        if d == 0 { out.append(UInt8(ascii: "0")); return }
        if d == d.rounded(), abs(d) < 1e9 { raw(String(Int(d))); return }
        guard d.isFinite else { out.append(UInt8(ascii: "0")); return }
        raw(Float(d).description)
    }

    mutating func array(_ values: [Double]) {
        out.append(UInt8(ascii: "["))
        for (i, d) in values.enumerated() {
            if i > 0 { out.append(UInt8(ascii: ",")) }
            number(d)
        }
        out.append(UInt8(ascii: "]"))
    }

    mutating func arrays(_ rows: [[Double]]) {
        out.append(UInt8(ascii: "["))
        for (i, row) in rows.enumerated() {
            if i > 0 { out.append(UInt8(ascii: ",")) }
            array(row)
        }
        out.append(UInt8(ascii: "]"))
    }

    /// Only ids, names and masks are written, but quotes and backslashes are escaped anyway.
    mutating func string(_ s: String) {
        out.append(UInt8(ascii: "\""))
        for byte in s.utf8 {
            if byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "\\") { out.append(UInt8(ascii: "\\")) }
            out.append(byte)
        }
        out.append(UInt8(ascii: "\""))
    }

    func write() {
        out.withUnsafeBufferPointer { _ = fwrite($0.baseAddress, 1, $0.count, stdout) }
        fflush(stdout)
    }
}

/// A whole number from parsed JSON, which arrives as `Int`, `Double` or `NSNumber` depending on
/// the platform's Foundation.
func jsonInt(_ value: Any?) -> Int? {
    switch value {
    case let i as Int: return i
    case let d as Double where d == d.rounded(): return Int(d)
    case let n as NSNumber: return n.intValue
    default: return nil
    }
}

func phaseName(_ phase: RunPhase) -> String {
    switch phase {
    case .shop: return "shop"
    case .breakthrough: return "breakthrough"
    case .encounter: return "encounter"
    case .pavilion: return "pavilion"
    case .victory: return "victory"
    case .defeat: return "defeat"
    case .cashedOut: return "cashedOut"
    }
}

/// FNV-1a over every JSON file in the content folder, in path order, so trained weights can
/// tell which content they were trained on (GDD 14aa). Line endings are ignored, so a Windows
/// checkout hashes like a Mac's.
func contentHash(_ contentPath: String) -> String {
    let root = URL(fileURLWithPath: contentPath)
    guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return "" }
    var files: [(String, URL)] = []
    for case let url as URL in walker where url.pathExtension == "json" {
        files.append((url.path.replacingOccurrences(of: root.path, with: "").replacingOccurrences(of: "\\", with: "/"), url))
    }
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    func add(_ byte: UInt8) { hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3 }
    for (name, url) in files.sorted(by: { $0.0 < $1.0 }) {
        for byte in name.utf8 { add(byte) }
        add(0)
        guard let data = try? Data(contentsOf: url) else { continue }
        for byte in data where byte != 13 { add(byte) }
        add(0)
    }
    return String(hash, radix: 16)
}
