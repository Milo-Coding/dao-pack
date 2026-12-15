#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// Rule explanations the app shows, written from the real numbers so they cannot go stale
/// when balance changes (ADR 0009).
extension Describe {
    /// Under a locked cell for sale: what buying it means.
    public static func cellOffer(_ run: Run) -> String {
        "Yours for the rest of the Run. Next one +\(run.cellPriceRise)."
    }

    /// How Backpack cell prices grow.
    public static func cellPricing(_ run: Run) -> String {
        "Each costs \(run.cellPriceRise) Spirit Stones more than the last."
    }

    /// What a Region holds (GDD section 2).
    public static func regionShape(_ content: ContentLibrary) -> String {
        let fights = content.roundsPerRegion - 2
        return "Each Region is \(content.roundsPerRegion) Rounds: \(word(fights)) fights, one Fortuitous Encounter "
            + "in place of a battle, then the Region's Boss."
    }

    /// After Boss 3: what entering Endless means (GDD section 2, 14p).
    public static func endlessOffer(_ content: ContentLibrary) -> String {
        "Endless never stops getting harder. Every \(content.roundsPerRegion) Rounds it takes you to a random Region, "
            + "ending with an Ascendant Boss that adds another Boss's trick to its own. "
            + "Your victory is safe, and you may Cash Out after any Round. "
            + "Fall, and you keep only \(content.balance.endless.defeatKeepsPercent)% of the Insight earned in Endless."
    }

    /// Small counts as words, larger ones as digits.
    static func word(_ n: Int) -> String {
        let words = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return words.indices.contains(n) ? words[n] : String(n)
    }
}
