#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// The Learned Play Style's network, played in plain Swift (GDD 14aa, M46 step 3, ADR 0013).
/// It is the network of `ml/dao/model.py`, read from the weights file `ml/export.py` writes.
///
/// Only multiply, add, divide, max and ReLU, in a fixed loop order, with no `exp`, `pow` or
/// softmax, and no fused multiply-add: the same weights and observation give the same numbers,
/// bit for bit, on a Mac and on Windows. Play takes the highest-scoring open action (argmax).
public struct LearnedNetwork: Sendable {
    /// The weights file's format, bumped when its layout changes.
    public static let format = 1

    public let width: Int
    public let rounds: Int
    /// A line about where the weights come from (the training run and its steps).
    public let note: String
    /// The `Content/` hash the weights were trained on (`Simulator --env`'s hash).
    public let contentHash: String
    let file: WeightsFile

    // Lookups, row 0 is "none".
    let item, enemy, cultivator, path, region, encounter, boon: Table
    let gIn, tIn, eIn: MLP
    let oIn, cIn, coverIn: Dense
    let cellPos: [Float]
    let exchanges: [Exchange]
    let offerLogit, ownedLogit, sealLogit, plainLogit, optionLogit, boonLogit: Dense
    let query, placeKey, otherTarget: Dense

    public enum LoadError: Error, Equatable, CustomStringConvertible {
        case format(Int)
        case observationVersion(Int)
        case missing(String)
        case shape(String)
        /// The weights were trained for other slot counts or another grid.
        case space(String)

        public var description: String {
            switch self {
            case .format(let f): return "weights file format \(f), this build reads \(LearnedNetwork.format)"
            case .observationVersion(let v):
                return "weights trained on observation version \(v), this build has \(LearnedObservation.version)"
            case .missing(let name): return "the weights file has no \(name)"
            case .shape(let name): return "\(name) has the wrong shape"
            case .space(let what): return "the weights were trained for another \(what)"
            }
        }
    }

    /// Reads a weights file written by `ml/export.py`.
    public init(data: Data) throws {
        let file = try JSONDecoder().decode(WeightsFile.self, from: data)
        guard file.format == Self.format else { throw LoadError.format(file.format) }
        guard file.observationVersion == LearnedObservation.version else {
            throw LoadError.observationVersion(file.observationVersion)
        }
        self.file = file
        width = file.width
        rounds = file.rounds
        note = file.note
        contentHash = file.contentHash

        var tensors: [String: Tensor] = [:]
        for (name, t) in file.tensors {
            guard let bytes = Data(base64Encoded: t.data) else { throw LoadError.shape(name) }
            let values: [Float] = bytes.withUnsafeBytes { raw in
                (0..<bytes.count / 4).map { Float(bitPattern: UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self))) }
            }
            guard values.count == t.shape.reduce(1, *) else { throw LoadError.shape(name) }
            tensors[name] = Tensor(shape: t.shape, values: values)
        }
        func tensor(_ name: String) throws -> Tensor {
            guard let t = tensors[name] else { throw LoadError.missing(name) }
            return t
        }
        func dense(_ name: String) throws -> Dense { try Dense(weight: tensor("\(name).weight"), bias: tensor("\(name).bias"), name: name) }
        func mlp(_ name: String) throws -> MLP { MLP(first: try dense("\(name).0"), second: try dense("\(name).2")) }
        func table(_ name: String) throws -> Table {
            let t = try tensor("\(name).weight")
            guard t.shape.count == 2 else { throw LoadError.shape(name) }
            return Table(rows: t.shape[0], width: t.shape[1], values: t.values)
        }
        item = try table("item"); enemy = try table("enemy"); cultivator = try table("cultivator")
        path = try table("path"); region = try table("region"); encounter = try table("encounter"); boon = try table("boon")
        gIn = try mlp("g_in"); tIn = try mlp("t_in"); eIn = try mlp("e_in")
        oIn = try dense("o_in"); cIn = try dense("c_in"); coverIn = try dense("cover_in")
        let cells = file.columns * file.rows
        cellPos = try tensor("cell_pos").values
        guard cellPos.count == cells * width else { throw LoadError.shape("cell_pos") }
        exchanges = try (0..<rounds).map { i in
            let p = "exchanges.\(i)"
            return Exchange(run: try mlp("\(p).run"),
                            conv1: try Conv3(weight: tensor("\(p).conv1.weight"), bias: tensor("\(p).conv1.bias"), name: "\(p).conv1"),
                            conv2: try Conv3(weight: tensor("\(p).conv2.weight"), bias: tensor("\(p).conv2.bias"), name: "\(p).conv2"),
                            cellRun: try dense("\(p).cell_run"), cellCover: try dense("\(p).cell_cover"),
                            owned: try mlp("\(p).owned"), other: try mlp("\(p).other"))
        }
        offerLogit = try dense("offer_logit"); ownedLogit = try dense("owned_logit"); sealLogit = try dense("seal_logit")
        plainLogit = try dense("plain_logit"); optionLogit = try dense("option_logit"); boonLogit = try dense("boon_logit")
        query = try dense("query"); placeKey = try dense("place_key"); otherTarget = try dense("other_target")
        guard plainLogit.outputs == 5, otherTarget.outputs == 2, placeKey.outputs == 4 * width,
              gIn.outputs == width, tIn.outputs == width, eIn.outputs == width, boon.width == width else {
            throw LoadError.shape("a head")
        }
    }

    public init(contentsOf url: URL) throws {
        try self.init(data: Data(contentsOf: url))
    }

    // MARK: Reading an observation

    /// Reads observations into the network's inputs by field name and looks ids up in the
    /// vocabularies the network was trained on, so it reads content whose fields or ids have
    /// moved. A field the network knows but the observation lacks reads 0, and an id it was
    /// not trained on reads row 0 ("none").
    public struct Reader: Sendable {
        let gNum, gCat, tNum, eNum, cNum: [Int]
        let options: [[Int]]
        let tItem, eEnemy, eRival, cSlot: Int
        /// Remaps of observed vocabulary values (index + 1) to the network's.
        let gCatMap: [[Int]]
        let itemMap, enemyMap, rivalMap: [Int]
        /// Where "present" sits in the numeric token and enemy inputs.
        let tPresent, ePresent: Int
        let gridWidth: Int
    }

    /// The reader for observations of a Run with `space`. Throws if the network was trained for
    /// other slot counts or another grid.
    public func reader(for space: LearnedSpace) throws -> Reader {
        let s = file.slots
        guard file.columns == space.columns, file.rows == space.rows else { throw LoadError.space("Backpack grid") }
        guard s["offer"] == space.offerSlots, s["owned"] == space.ownedSlots, s["encounter"] == space.encounterSlots,
              s["boon"] == space.boonSlots, s["enemy"] == LearnedObservation.enemySlots else {
            throw LoadError.space("number of offers, owned Items, Encounter options, Boons or enemies")
        }
        let fields = Fields(global: LearnedObservation.globalFields(space), token: LearnedObservation.tokenFields,
                            enemy: LearnedObservation.enemyFields, grid: LearnedObservation.gridFields)
        let vocab = ["item": space.itemIDs, "enemy": space.enemyIDs, "cultivator": space.cultivatorIDs,
                     "path": space.pathIDs, "boon": space.boonIDs, "region": space.regionIDs, "encounter": space.encounterIDs]
        return try reader(fields: fields, vocab: vocab)
    }

    /// The reader for observations in the weights file's own fields and ids, as its `checks`
    /// are written (for tests).
    func fileReader() throws -> Reader { try reader(fields: file.fields, vocab: file.vocab) }

    func reader(fields: Fields, vocab: [String: [String]]) throws -> Reader {
        let l = file.layout
        func indexes(_ names: [String], in list: [String]) -> [Int] {
            let at = Dictionary(list.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
            return names.map { at[$0] ?? -1 }
        }
        func remap(_ name: String) throws -> [Int] {
            guard let trained = file.vocab[name] else { throw LoadError.missing("vocab \(name)") }
            let at = Dictionary(trained.enumerated().map { ($1, $0 + 1) }, uniquingKeysWith: { a, _ in a })
            return [0] + (vocab[name] ?? []).map { at[$0] ?? 0 }
        }
        func vocabName(_ field: String) -> String { field.hasPrefix("boonOffer") ? "boon" : field }
        guard let tPresent = l.tokenNumeric.firstIndex(of: "present"), let ePresent = l.enemyNumeric.firstIndex(of: "present") else {
            throw LoadError.missing("present")
        }
        guard l.globalCategorical.prefix(4) == ["region", "path", "cultivator", "encounter"], l.globalCategorical.count == 7,
              l.options.allSatisfy({ $0.count == oIn.inputs }), l.options.count == file.slots["encounter"] else {
            throw LoadError.shape("layout")
        }
        return Reader(
            gNum: indexes(l.globalNumeric, in: fields.global), gCat: indexes(l.globalCategorical, in: fields.global),
            tNum: indexes(l.tokenNumeric, in: fields.token), eNum: indexes(l.enemyNumeric, in: fields.enemy),
            cNum: indexes(l.gridNumeric, in: fields.grid), options: l.options.map { indexes($0, in: fields.global) },
            tItem: indexes([l.tokenItem], in: fields.token)[0], eEnemy: indexes([l.enemyEnemy], in: fields.enemy)[0],
            eRival: indexes([l.enemyRival], in: fields.enemy)[0], cSlot: indexes([l.gridSlot], in: fields.grid)[0],
            gCatMap: try l.globalCategorical.map { try remap(vocabName($0)) },
            itemMap: try remap("item"), enemyMap: try remap("enemy"), rivalMap: try remap("cultivator"),
            tPresent: tPresent, ePresent: ePresent, gridWidth: fields.grid.count)
    }

    // MARK: Playing

    /// The vectors after the exchanges, from which the pick and target scores are read.
    public struct Encoded: Sendable {
        var run: [Float]
        var offers, owned, options, boons, cells: Rows
    }

    /// Runs the network over an observation.
    public func encode(_ o: LearnedObservation, reader r: Reader) -> Encoded {
        func value(_ row: [Double], _ i: Int) -> Float { i >= 0 && i < row.count ? Float(row[i]) : 0 }
        func code(_ row: [Double], _ i: Int, _ map: [Int]) -> Int {
            let v = Int(value(row, i))
            return v >= 0 && v < map.count ? map[v] : 0
        }
        let w = width
        // The Run.
        let cat = r.gCat.enumerated().map { code(o.global, $1, r.gCatMap[$0]) }
        var gInput = r.gNum.map { value(o.global, $0) }
        gInput += cultivator.row(cat[2]) + path.row(cat[1]) + region.row(cat[0]) + encounter.row(cat[3])
        var run = gIn.apply(Rows(1, gInput.count, gInput)).values
        // Enemies, then every token: offers, owned Items, Encounter options.
        let enemyRows = o.enemies.map { e in r.eNum.map { value(e, $0) } + enemy.row(code(e, r.eEnemy, r.enemyMap)) + cultivator.row(code(e, r.eRival, r.rivalMap)) }
        var enemies = eIn.apply(Rows(enemyRows))
        let tokenRows = o.tokens.map { t in r.tNum.map { value(t, $0) } + item.row(code(t, r.tItem, r.itemMap)) }
        let items = tIn.apply(Rows(tokenRows))
        let no = file.slots["offer"] ?? 0, nw = file.slots["owned"] ?? 0
        var offers = items.slice(0, no), owned = items.slice(no, no + nw)
        var options = items.slice(no + nw, items.count)
        options.add(oIn.apply(Rows(r.options.map { slot in slot.map { value(o.global, $0) } })))
        var boons = Rows(cat[4...].map { boon.row($0) })
        let presentItems = o.tokens.map { value($0, r.tNum[r.tPresent]) }
        let presentEnemies = o.enemies.map { value($0, r.eNum[r.ePresent]) }
        // Cells, with the owned Item covering each.
        let cellCount = file.columns * file.rows
        let gridRows = (0..<cellCount).map { c in Array(o.grid[c * r.gridWidth..<min(o.grid.count, (c + 1) * r.gridWidth)]) }
        let slot = gridRows.map { Int(value($0, r.cSlot)) }
        var cells = cIn.apply(Rows(gridRows.map { row in r.cNum.map { value(row, $0) } }))
        cells.add(Rows(cellCount, w, cellPos))
        cells.add(coverIn.apply(Self.cover(owned, slot)))

        for x in exchanges {
            x.forward(run: &run, enemies: &enemies, offers: &offers, owned: &owned, options: &options, boons: &boons,
                      cells: &cells, presentItems: presentItems, presentEnemies: presentEnemies, slot: slot,
                      rows: file.rows, columns: file.columns)
        }
        return Encoded(run: run, offers: offers, owned: owned, options: options, boons: boons, cells: cells)
    }

    /// For each cell, the vector of the owned Item covering it (slot k + 1), or zeros.
    static func cover(_ owned: Rows, _ slot: [Int]) -> Rows {
        var out = Rows(slot.count, owned.width, Array(repeating: 0, count: slot.count * owned.width))
        for (c, s) in slot.enumerated() where s > 0 && s <= owned.count {
            for d in 0..<owned.width { out.values[c * owned.width + d] = owned.values[(s - 1) * owned.width + d] }
        }
        return out
    }

    /// A score for every pick, in `LearnedSpace`'s pick order.
    public func pickScores(_ x: Encoded) -> [Float] {
        offerLogit.apply(x.offers).values + ownedLogit.apply(x.owned).values + sealLogit.apply(x.offers).values
            + plainLogit.apply(Rows(1, width, x.run)).values + optionLogit.apply(x.options).values
            + boonLogit.apply(x.boons).values
    }

    /// A score for every target after `pick`: each cell with each rotation, the Storage Ring, sell.
    public func targetScores(_ x: Encoded, pick: Int) -> [Float] {
        let w = width
        let no = x.offers.count, nw = x.owned.count
        let picked = pick < no ? x.offers.row(pick) : pick < no + nw ? x.owned.row(pick - no) : x.run
        let q = query.apply(Rows(1, w, picked)).values
        let keys = placeKey.apply(x.cells)
        let scale = Float(w).squareRoot()
        var scores: [Float] = []
        scores.reserveCapacity(x.cells.count * 4 + 2)
        for c in 0..<x.cells.count {
            for rotation in 0..<4 {
                let base = c * 4 * w + rotation * w
                var dot: Float = 0
                for d in 0..<w { dot += keys.values[base + d] * q[d] }
                scores.append(dot / scale)
            }
        }
        return scores + otherTarget.apply(Rows(1, w, picked)).values
    }

    /// The index of the highest score among the open ones, the first on a tie; nil if none is open.
    public static func best(_ scores: [Float], open: [Bool]) -> Int? {
        var best: Int?
        for i in scores.indices where i < open.count && open[i] {
            if best == nil || scores[i] > scores[best!] { best = i }
        }
        return best
    }

    /// The action the network takes in `env`: the best open pick, then its best open target.
    /// Every score it reads goes into `digest`.
    public func choose(_ env: LearnedEnvironment, reader: Reader, digest: inout ScoreDigest) -> (pick: Int, target: Int?)? {
        let x = encode(env.observation(), reader: reader)
        let picks = pickScores(x)
        digest.add(picks)
        guard let pick = Self.best(picks, open: env.pickMask()) else { return nil }
        guard env.space.pick(pick)?.needsTarget == true else { return (pick, nil) }
        let targets = targetScores(x, pick: pick)
        digest.add(targets)
        guard let target = Self.best(targets, open: env.targetMask(pick: pick)) else { return nil }
        return (pick, target)
    }
}

/// FNV-1a over the exact bits of every score the network gave, so `--fingerprint` shows a
/// difference in the last bit of any number on another computer, even one that changes no choice.
public struct ScoreDigest: Sendable, Equatable {
    public private(set) var value: UInt64 = 0xcbf2_9ce4_8422_2325

    public init() {}

    mutating func add(_ scores: [Float]) {
        for s in scores {
            var bits = s.bitPattern
            for _ in 0..<4 {
                value = (value ^ UInt64(bits & 0xFF)) &* 0x0000_0100_0000_01B3
                bits >>= 8
            }
        }
    }
}

// MARK: The weights file

struct Fields: Codable, Sendable {
    var global, token, enemy, grid: [String]
}

struct WeightsFile: Decodable, Sendable {
    struct Layout: Codable, Sendable {
        var globalNumeric, globalCategorical: [String]
        var options: [[String]]
        var tokenNumeric: [String]
        var tokenItem: String
        var enemyNumeric: [String]
        var enemyEnemy, enemyRival: String
        var gridNumeric: [String]
        var gridSlot: String
    }
    struct TensorData: Decodable, Sendable {
        var shape: [Int]
        var data: String
    }
    var format: Int
    var note: String
    var observationVersion: Int
    var contentHash: String
    var width, rounds, columns, rows: Int
    var slots: [String: Int]
    var fields: Fields
    var layout: Layout
    var vocab: [String: [String]]
    var tensors: [String: TensorData]
}

struct Tensor {
    var shape: [Int]
    var values: [Float]
}

// MARK: Layers

/// Rows of vectors, row-major.
struct Rows: Sendable {
    var count: Int
    var width: Int
    var values: [Float]

    init(_ count: Int, _ width: Int, _ values: [Float]) {
        self.count = count; self.width = width; self.values = values
    }

    init(_ rows: [[Float]]) {
        count = rows.count
        width = rows.first?.count ?? 0
        values = rows.flatMap { $0 }
    }

    func row(_ i: Int) -> [Float] { Array(values[i * width..<(i + 1) * width]) }
    func slice(_ from: Int, _ to: Int) -> Rows { Rows(to - from, width, Array(values[from * width..<to * width])) }

    mutating func add(_ other: Rows) {
        precondition(other.values.count == values.count)
        for i in values.indices { values[i] += other.values[i] }
    }

    /// Adds `vector` to every row.
    mutating func addToEach(_ vector: [Float]) {
        for r in 0..<count { for d in 0..<width { values[r * width + d] += vector[d] } }
    }

    /// Each row joined with `other`'s row (or `other`'s only row) side by side.
    func joined(_ other: Rows) -> Rows {
        var out: [Float] = []
        out.reserveCapacity(count * (width + other.width))
        for r in 0..<count {
            out += values[r * width..<(r + 1) * width]
            let o = other.count == 1 ? 0 : r
            out += other.values[o * other.width..<(o + 1) * other.width]
        }
        return Rows(count, width + other.width, out)
    }
}

@inline(__always) func relu(_ v: [Float]) -> [Float] { v.map { $0 > 0 ? $0 : 0 } }

/// A lookup table; row 0 is "none".
struct Table: Sendable {
    var rows: Int
    var width: Int
    var values: [Float]

    func row(_ i: Int) -> [Float] {
        let i = i >= 0 && i < rows ? i : 0
        return Array(values[i * width..<(i + 1) * width])
    }
}

/// `nn.Linear`, stored input by input so each input adds a run of outputs.
struct Dense: Sendable {
    let inputs: Int
    let outputs: Int
    /// weights[i * outputs + o]
    let weights: [Float]
    let bias: [Float]

    init(weight: Tensor, bias: Tensor, name: String) throws {
        guard weight.shape.count == 2, bias.values.count == weight.shape[0] else { throw LearnedNetwork.LoadError.shape(name) }
        outputs = weight.shape[0]
        inputs = weight.shape[1]
        var t = [Float](repeating: 0, count: inputs * outputs)
        for o in 0..<outputs { for i in 0..<inputs { t[i * outputs + o] = weight.values[o * inputs + i] } }
        weights = t
        self.bias = bias.values
    }

    func apply(_ x: Rows) -> Rows {
        precondition(x.width == inputs, "input width \(x.width), layer takes \(inputs)")
        var out = [Float](repeating: 0, count: x.count * outputs)
        let n = x.count, inputs = self.inputs, outputs = self.outputs
        weights.withUnsafeBufferPointer { w in
            bias.withUnsafeBufferPointer { b in
                x.values.withUnsafeBufferPointer { xs in
                    out.withUnsafeMutableBufferPointer { ys in
                        for r in 0..<n {
                            let y = ys.baseAddress! + r * outputs
                            for o in 0..<outputs { y[o] = b[o] }
                            for i in 0..<inputs {
                                let v = xs[r * inputs + i]
                                if v == 0 { continue }
                                let wi = w.baseAddress! + i * outputs
                                for o in 0..<outputs { y[o] = y[o] + wi[o] * v }
                            }
                        }
                    }
                }
            }
        }
        return Rows(n, outputs, out)
    }
}

/// Linear, ReLU, Linear.
struct MLP: Sendable {
    let first: Dense
    let second: Dense
    var outputs: Int { second.outputs }

    func apply(_ x: Rows) -> Rows {
        var h = first.apply(x)
        h.values = relu(h.values)
        return second.apply(h)
    }
}

/// `nn.Conv2d(width, width, 3, padding=1)` over the Backpack's cells.
struct Conv3: Sendable {
    let channels: Int
    /// weights[((k * channels) + in) * channels + out], k = ky * 3 + kx
    let weights: [Float]
    let bias: [Float]

    init(weight: Tensor, bias: Tensor, name: String) throws {
        guard weight.shape.count == 4, weight.shape[0] == weight.shape[1], weight.shape[2] == 3, weight.shape[3] == 3,
              bias.values.count == weight.shape[0] else { throw LearnedNetwork.LoadError.shape(name) }
        let c = weight.shape[0]
        channels = c
        var t = [Float](repeating: 0, count: 9 * c * c)
        for o in 0..<c { for i in 0..<c { for k in 0..<9 { t[(k * c + i) * c + o] = weight.values[(o * c + i) * 9 + k] } } }
        weights = t
        self.bias = bias.values
    }

    func apply(_ x: Rows, rows: Int, columns: Int) -> Rows {
        let c = channels
        var out = [Float](repeating: 0, count: rows * columns * c)
        weights.withUnsafeBufferPointer { w in
            x.values.withUnsafeBufferPointer { xs in
                out.withUnsafeMutableBufferPointer { ys in
                    for row in 0..<rows {
                        for column in 0..<columns {
                            let y = ys.baseAddress! + (row * columns + column) * c
                            for o in 0..<c { y[o] = bias[o] }
                            for ky in 0..<3 {
                                let r = row + ky - 1
                                guard r >= 0, r < rows else { continue }
                                for kx in 0..<3 {
                                    let col = column + kx - 1
                                    guard col >= 0, col < columns else { continue }
                                    let source = (r * columns + col) * c
                                    let k = ky * 3 + kx
                                    for i in 0..<c {
                                        let v = xs[source + i]
                                        if v == 0 { continue }
                                        let wi = w.baseAddress! + (k * c + i) * c
                                        for o in 0..<c { y[o] = y[o] + wi[o] * v }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        return Rows(rows * columns, c, out)
    }
}

/// Max and mean over the present rows, zeros when none is present.
func pooled(_ x: Rows, present: [Float]) -> [Float] {
    var big = [Float](repeating: 0, count: x.width)
    var sum = [Float](repeating: 0, count: x.width)
    var count: Float = 0
    var any = false
    for r in 0..<x.count where present[r] != 0 {
        let p = present[r]
        count += p
        for d in 0..<x.width {
            let v = x.values[r * x.width + d]
            sum[d] += v * p
            if p > 0, !any || v > big[d] { big[d] = v }
        }
        if p > 0 { any = true }
    }
    let divisor = max(count, 1)
    return big + sum.map { $0 / divisor }
}

/// One round of every vector reading the others (`Exchange` in `ml/dao/model.py`).
struct Exchange: Sendable {
    let run: MLP
    let conv1, conv2: Conv3
    let cellRun, cellCover: Dense
    let owned, other: MLP

    func forward(run vector: inout [Float], enemies: inout Rows, offers: inout Rows, owned ownedRows: inout Rows,
                 options: inout Rows, boons: inout Rows, cells: inout Rows,
                 presentItems: [Float], presentEnemies: [Float], slot: [Int], rows: Int, columns: Int) {
        let w = vector.count
        // The Run reads the pooled Items, enemies and cells.
        var items = offers
        items.values += ownedRows.values + options.values
        items.count += ownedRows.count + options.count
        var cellMean = [Float](repeating: 0, count: w), cellMax = cells.row(0)
        for c in 0..<cells.count {
            for d in 0..<w {
                let v = cells.values[c * w + d]
                cellMean[d] += v
                if v > cellMax[d] { cellMax[d] = v }
            }
        }
        cellMean = cellMean.map { $0 / Float(cells.count) }
        let context = vector + pooled(items, present: presentItems) + pooled(enemies, present: presentEnemies) + cellMean + cellMax
        let delta = run.apply(Rows(1, context.count, context)).values
        for d in 0..<w { vector[d] += delta[d] }

        // The cells read their neighbors on the grid.
        var h = conv1.apply(Rows(cells.count, w, relu(cells.values)), rows: rows, columns: columns)
        h.values = relu(h.values)
        cells.add(conv2.apply(h, rows: rows, columns: columns))
        cells.addToEach(cellRun.apply(Rows(1, w, vector)).values)

        // Owned Items read the mean of the cells they cover.
        var under = Rows(ownedRows.count, w, Array(repeating: 0, count: ownedRows.count * w))
        var counts = [Float](repeating: 0, count: ownedRows.count)
        for (c, s) in slot.enumerated() where s > 0 && s <= ownedRows.count {
            counts[s - 1] += 1
            for d in 0..<w { under.values[(s - 1) * w + d] += cells.values[c * w + d] }
        }
        for k in 0..<ownedRows.count { for d in 0..<w { under.values[k * w + d] /= max(counts[k], 1) } }
        let runRow = Rows(1, w, vector)
        ownedRows.add(owned.apply(ownedRows.joined(under).joined(runRow)))

        // Cells read the Item covering them.
        cells.add(cellCover.apply(LearnedNetwork.cover(ownedRows, slot)))
        offers.add(other.apply(offers.joined(runRow)))
        options.add(other.apply(options.joined(runRow)))
        enemies.add(other.apply(enemies.joined(runRow)))
        boons.add(other.apply(boons.joined(runRow)))
    }
}
