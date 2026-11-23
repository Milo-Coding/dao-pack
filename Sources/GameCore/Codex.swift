/// What the Item info overlay shows of the Recipes an Item belongs to (GDD 14k, M15). Items the
/// player has not discovered, or has not unlocked, are black silhouettes, and a Recipe's result
/// stays a silhouette until that Recipe is crafted (or learned at a Sect Library).
public struct ItemCodex: Sendable {
    public let content: ContentLibrary
    public let meta: MetaProgress

    public init(content: ContentLibrary, meta: MetaProgress) {
        self.content = content
        self.meta = meta
    }

    /// What tapping an Item in a Recipe strip does.
    public enum Tap: Hashable, Sendable {
        /// Opens the Item's own info.
        case info
        /// A silhouetted Evolved Item: opens its own Recipe, with its ingredients shown or silhouetted.
        case recipe
        /// A silhouetted Base Item: nothing.
        case none
    }

    /// One Item in a Recipe strip.
    public struct Slot: Hashable, Sendable {
        public var itemID: String
        /// False for a black silhouette named "???".
        public var shown: Bool
        public var tap: Tap
    }

    /// One Recipe in a strip: its two ingredients and its result.
    public struct Entry: Hashable, Sendable, Identifiable {
        public var id: String { recipeID }
        public var recipeID: String
        public var ingredients: [Slot]
        public var result: Slot
        /// Crafted or learned.
        public var known: Bool
    }

    /// True if the Item can be shown: discovered and, for an Item bought with Insight, unlocked.
    public func isShown(_ itemID: String) -> Bool {
        guard let def = content.item(itemID) else { return false }
        return meta.isDiscovered(itemID) && meta.isUnlocked(def)
    }

    /// Every Recipe the Item belongs to: the one that makes it first, then those it is an
    /// ingredient of, in content order. Empty until the Item is discovered.
    public func strip(for itemID: String) -> [Entry] {
        guard meta.isDiscovered(itemID) else { return [] }
        let making = content.recipe(making: itemID).map { [$0] } ?? []
        return (making + content.recipes(using: itemID)).map { entry(for: $0, viewing: itemID) }
    }

    /// The Recipe that makes an Evolved Item, for a silhouetted result tapped in a strip. Its
    /// ingredients are shown or silhouetted by the usual rules.
    public func recipe(making itemID: String) -> Entry? {
        content.recipe(making: itemID).map { entry(for: $0, viewing: nil) }
    }

    private func entry(for recipe: RecipeDefinition, viewing: String?) -> Entry {
        let known = meta.isDiscovered(recipe: recipe.id)
        let ingredients = recipe.ingredients.map { slot($0, shown: $0 == viewing || isShown($0)) }
        // The result of the Recipe being viewed from its own page is the Item itself.
        let result = slot(recipe.result, shown: recipe.result == viewing || known)
        return Entry(recipeID: recipe.id, ingredients: ingredients, result: result, known: known)
    }

    private func slot(_ itemID: String, shown: Bool) -> Slot {
        let evolved = content.item(itemID)?.isEvolved ?? false
        return Slot(itemID: itemID, shown: shown, tap: shown ? .info : (evolved ? .recipe : .none))
    }
}
