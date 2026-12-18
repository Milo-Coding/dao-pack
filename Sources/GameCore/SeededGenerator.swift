/// The Run's seeded random number generator (SplitMix64).
///
/// Everything random inside `GameCore` must draw from this generator, never from
/// the system generator or the clock (ADR 0004). The same seed always yields the
/// same sequence on every platform.
public struct SeededGenerator: RandomNumberGenerator, Hashable, Codable, Sendable {
    public private(set) var state: UInt64

    public init(seed: UInt64) {
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A number in `0..<upperBound`, the same on every platform. Draw every random pick with
    /// this, never `Int.random(in:using:)`: that maps a draw onto the range by the platform's
    /// word size, so 32-bit WebAssembly picked differently from 64-bit iOS for the same seed.
    /// This always works in 64 bits, as `Int.random` does on iOS, so iOS Runs are unchanged.
    public mutating func int(below upperBound: Int) -> Int {
        precondition(upperBound > 0, "upperBound must be positive")
        return Int(next(upperBound: UInt64(upperBound)))
    }
}
