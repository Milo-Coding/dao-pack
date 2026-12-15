/// Number and word formatting for player-facing text, written in plain Swift so GameCore needs
/// only FoundationEssentials on the web, where full Foundation would add tens of megabytes of
/// locale data (ADR 0014). Each matches the C format it replaces.
public enum Format {
    /// Like `String(format: "%.<digits>f", value)`: rounds the exact binary value, and an exact
    /// tie to even, as C does.
    public static func fixed(_ value: Double, digits: Int) -> String {
        guard value.isFinite else { return "\(value)" }
        var scale = 1.0
        for _ in 0..<max(0, digits) { scale *= 10 }
        let magnitude = abs(value)
        let floor = (magnitude * scale).rounded(.down)
        // The sign of magnitude * scale - (floor + 0.5), computed with one rounding, is exact.
        let past = (-(floor + 0.5)).addingProduct(magnitude, scale)
        let scaled = past > 0 || (past == 0 && floor.truncatingRemainder(dividingBy: 2) != 0) ? floor + 1 : floor
        let text = String(UInt64(scaled))
        var out = value < 0 || (value == 0 && value.sign == .minus) ? "-" : ""
        if digits > 0 {
            let padded = String(repeating: "0", count: max(0, digits + 1 - text.count)) + text
            out += padded.dropLast(digits) + "." + padded.suffix(digits)
        } else {
            out += text
        }
        return out
    }

    /// Like `String(format: "%g", value)` for the numbers Item text uses (from 0.0001 up to a
    /// million): six significant digits, trailing zeros dropped.
    public static func general(_ value: Double) -> String {
        guard value.isFinite, value != 0 else { return value == 0 ? "0" : "\(value)" }
        var exponent = 0
        var magnitude = abs(value)
        while magnitude >= 10 { magnitude /= 10; exponent += 1 }
        while magnitude < 1 { magnitude *= 10; exponent -= 1 }
        var text = fixed(value, digits: max(0, 5 - exponent))
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text
    }
}

extension String {
    /// Each word with its first letter upper case and the rest lower case, like Foundation's
    /// `capitalized` for the plain ASCII words content uses.
    public var capitalizedWords: String {
        split(separator: " ", omittingEmptySubsequences: false)
            .map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }
            .joined(separator: " ")
    }
}

extension StringProtocol {
    /// Without leading and trailing spaces, tabs and line breaks.
    public var trimmingWhitespace: String {
        let kept = drop(while: \.isWhitespace)
        return String(kept.reversed().drop(while: \.isWhitespace).reversed())
    }
}
