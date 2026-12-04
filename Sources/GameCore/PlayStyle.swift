/// One way of playing a Run that the AutoPlayer can copy (GDD 14r). Play Styles change only
/// the AutoPlayer's choices, never the rules. All numbers are (tune).
public struct PlayStyle: Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    /// A buy must raise the score by more than this per Spirit Stone.
    public var minGainPerStone = 0.05
    /// Rerolls a Round at most.
    public var rerolls = 3
    /// Spirit Stones kept after a reroll, in Tier 1 prices: Expert only rerolls while it can
    /// still buy a Tier 1 Item afterwards.
    public var rerollReserveTiers = 1
    /// Backpack cells are bought only from this Round on.
    public var cellsFromRound = 1
    /// Multiplies the gain of a buy that also buys a cell.
    public var cellGainFactor = 1.0
    /// Tier 1 Items are not bought after this Round.
    public var skipsTierOneAfterRound: Int?
    /// Buys the cheapest offer that helps at all, not the one that helps most per Spirit Stone.
    public var cheapestFirst = false
    /// Moves ingredients next to each other to craft Recipes.
    public var craftsRecipes = true
    /// Buys only its Sect's Items, and Items that make a Recipe with one it holds.
    public var pathOnly = false
    /// Item ids bought before any other offer, never sold and never moved away (Favorites).
    public var favorites: [String] = []
    /// At the first shop after a Boss, a held Item with this many times the Worth per cell of
    /// the weakest held favorite takes its place.
    public var favoriteSwapFactor = 1.5
    /// Checks the best few buys with a test battle against the next enemy (M26d).
    public var testBattles = true
    /// How many of the best buys by score get a test battle.
    public var testBattleShortlist = 3
    /// Passes over the Backpack when arranging.
    public var arrangePasses = 2
    /// Multiplies the gain of a buy whose Item the Cultivator's Innate boosts (Attuned).
    public var innateGainFactor = 1.0
    /// Seals an offer that completes a Recipe for next Round (GDD 14z, M41).
    public var seals = true
    /// Sealed offers kept at most (tune): 2 Sealed made Expert lose more than 1.
    public var maxSeals = 1
    /// The Rival generator's strength setting (GDD 14z, M43): each buy is picked among the top
    /// this many by gain instead of always the best, by a hash of `buySeed` and the shop, so it
    /// is the same every time. 1 is Expert. Only the Simulator's `--make-rivals` sets it.
    public var topBuys = 1
    /// Seeds the `topBuys` pick.
    public var buySeed: UInt64 = 0

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    /// The AutoPlayer as it was before Play Styles, plus test battles when buying.
    public static let expert = PlayStyle(id: "expert", name: "Expert")

    /// Spends everything every Round and buys cells late.
    public static let tempo: PlayStyle = {
        var s = PlayStyle(id: "tempo", name: "Tempo")
        s.minGainPerStone = 0
        s.rerolls = 6
        s.rerollReserveTiers = 0
        s.cellsFromRound = 13
        return s
    }()

    /// Saves Spirit Stones, buys cells early and buys fewer but bigger Items.
    public static let greedy: PlayStyle = {
        var s = PlayStyle(id: "greedy", name: "Greedy")
        s.minGainPerStone = 0.12
        s.rerolls = 1
        s.rerollReserveTiers = 2
        s.cellGainFactor = 1.5
        s.skipsTierOneAfterRound = 3
        return s
    }()

    /// Buys only its Sect's Items and Recipe partners, and rerolls to find them.
    public static let committed: PlayStyle = {
        var s = PlayStyle(id: "committed", name: "Committed")
        s.pathOnly = true
        s.rerolls = 5
        return s
    }()

    /// Buys the cheapest Item that helps, never rerolls or buys cells, and crafts only the
    /// Recipes it happens to place side by side.
    public static let novice: PlayStyle = {
        var s = PlayStyle(id: "novice", name: "Novice")
        s.minGainPerStone = 0
        s.rerolls = 0
        s.cellsFromRound = .max
        s.cheapestFirst = true
        s.craftsRecipes = false
        s.testBattles = false
        s.arrangePasses = 1
        s.seals = false
        return s
    }()

    /// The developer's own way of playing: a few powerful Items, as many copies as possible.
    /// `favorites` comes from the Simulator's measured list for the Sect.
    public static func favorites(_ ids: [String]) -> PlayStyle {
        var s = PlayStyle(id: "favorites", name: "Favorites")
        s.favorites = ids
        return s
    }

    /// Expert that plays to its Cultivator's Innate: it leans toward the Items of the Element
    /// or Type the Innate boosts, as a player who chose that Cultivator would (GDD 14y).
    public static let attuned: PlayStyle = {
        var s = PlayStyle(id: "attuned", name: "Attuned")
        s.innateGainFactor = 1.5
        return s
    }()

    /// Every Play Style, Favorites with the given list.
    public static func all(favorites ids: [String]) -> [PlayStyle] {
        [.expert, .tempo, .greedy, .committed, .novice, .favorites(ids), .attuned]
    }
}
