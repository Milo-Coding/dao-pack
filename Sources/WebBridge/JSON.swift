#if os(WASI)
import FoundationEssentials
#else
import Foundation
#endif
import GameCore

/// A JSON value built by hand, so the web page gets exactly the shape it draws from, with
/// object keys in a fixed order.
public indirect enum JSON: Equatable {
    case null
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    case array([JSON])
    case object([(String, JSON)])

    public static func == (a: JSON, b: JSON) -> Bool { a.serialized() == b.serialized() }

    public func serialized() -> String {
        var out = ""
        write(to: &out)
        return out
    }

    private func write(to out: inout String) {
        switch self {
        case .null: out += "null"
        case .bool(let b): out += b ? "true" : "false"
        case .int(let i): out += String(i)
        case .double(let d):
            if d.isFinite {
                out += d == d.rounded() && abs(d) < 1e15 ? String(Int(d)) : String(d)
            } else {
                out += "null"
            }
        case .string(let s): JSON.writeString(s, to: &out)
        case .array(let items):
            out += "["
            for (i, item) in items.enumerated() {
                if i > 0 { out += "," }
                item.write(to: &out)
            }
            out += "]"
        case .object(let pairs):
            out += "{"
            for (i, pair) in pairs.enumerated() {
                if i > 0 { out += "," }
                JSON.writeString(pair.0, to: &out)
                out += ":"
                pair.1.write(to: &out)
            }
            out += "}"
        }
    }

    private static func writeString(_ s: String, to out: inout String) {
        out += "\""
        for scalar in s.unicodeScalars {
            switch scalar {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            default:
                if scalar.value < 0x20 {
                    let hex = String(scalar.value, radix: 16)
                    out += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        out += "\""
    }
}

extension JSON: ExpressibleByStringLiteral, ExpressibleByIntegerLiteral, ExpressibleByBooleanLiteral,
    ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral, ExpressibleByNilLiteral, ExpressibleByFloatLiteral {
    public init(stringLiteral value: String) { self = .string(value) }
    public init(integerLiteral value: Int) { self = .int(value) }
    public init(booleanLiteral value: Bool) { self = .bool(value) }
    public init(arrayLiteral elements: JSON...) { self = .array(elements) }
    public init(dictionaryLiteral elements: (String, JSON)...) { self = .object(elements) }
    public init(nilLiteral: ()) { self = .null }
    public init(floatLiteral value: Double) { self = .double(value) }
}

/// Builds JSON from the GameCore values the page draws.
protocol JSONConvertible { var json: JSON { get } }

extension String: JSONConvertible { var json: JSON { .string(self) } }
extension Int: JSONConvertible { var json: JSON { .int(self) } }
extension Double: JSONConvertible { var json: JSON { .double(self) } }
extension Bool: JSONConvertible { var json: JSON { .bool(self) } }
extension Optional where Wrapped: JSONConvertible { var json: JSON { self?.json ?? .null } }
extension Array where Element: JSONConvertible { var json: JSON { .array(map(\.json)) } }
extension Cell: JSONConvertible { var json: JSON { [.int(column), .int(row)] } }

extension Sequence where Element == Cell {
    /// Cells in reading order, so the page gets a stable list.
    var sortedJSON: JSON { .array(sorted().map(\.json)) }
}

/// A parsed JSON value from the page.
public enum Value: Decodable {
    case null, bool(Bool), number(Double), string(String), array([Value]), object([String: Value])

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([Value].self) { self = .array(a) }
        else { self = .object(try c.decode([String: Value].self)) }
    }

    var number: Double? {
        switch self {
        case .number(let n): return n
        case .string(let s): return Double(s)
        case .bool(let b): return b ? 1 : 0
        default: return nil
        }
    }
    var string: String? { if case .string(let s) = self { return s } else { return nil } }
}

/// A request from the page: a command name and its arguments.
public struct Request {
    let values: [String: Value]

    public init(_ data: Data) throws {
        guard case .object(let values) = try JSONDecoder().decode(Value.self, from: data) else {
            throw BridgeError.badRequest
        }
        self.values = values
    }

    var command: String { values["cmd"]?.string ?? "" }
    func string(_ key: String) -> String? { values[key]?.string }
    func int(_ key: String) -> Int? { values[key]?.number.map { Int($0) } }
    func double(_ key: String) -> Double? { values[key]?.number }
    func bool(_ key: String) -> Bool? { values[key]?.number.map { $0 != 0 } }
    /// A seed, sent as a decimal string so no digits are lost in JavaScript numbers.
    func seed(_ key: String) -> UInt64? {
        if let s = values[key]?.string { return UInt64(s) }
        return values[key]?.number.map { UInt64(max(0, $0)) }
    }
    func cell(_ key: String) -> Cell? {
        guard case .array(let a)? = values[key], a.count == 2,
              let c = a[0].number, let r = a[1].number else { return nil }
        return Cell(Int(c), Int(r))
    }
    func intRows(_ key: String) -> [[Int]] {
        guard case .array(let rows)? = values[key] else { return [] }
        return rows.map { row in
            guard case .array(let a) = row else { return [] }
            return a.compactMap { $0.number.map { Int($0) } }
        }
    }
    func strings(_ key: String) -> [String: String] {
        guard case .object(let o)? = values[key] else { return [:] }
        return o.compactMapValues(\.string)
    }
}

enum BridgeError: Error { case badRequest, unknownCommand(String), noContent }
