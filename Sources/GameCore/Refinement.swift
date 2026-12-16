#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// A Recipe crafted as the result of an action (GDD section 5).
public struct RefinementEvent: Hashable, Sendable {
    /// The Evolved Item made.
    public var itemID: String
    public var instanceID: Int
    public var recipeID: String
    /// True if there was no room in the Backpack, so the Evolved Item went to the Storage Ring.
    public var stored: Bool

    public init(itemID: String, instanceID: Int, recipeID: String, stored: Bool = false) {
        self.itemID = itemID; self.instanceID = instanceID; self.recipeID = recipeID; self.stored = stored
    }
}

/// A Recipe whose two ingredients are both in the Backpack but not crafted: apart, or side by
/// side with no room anywhere for the result. The app shows it as a hint (a "?" for
/// undiscovered Recipes, or "no room", GDD section 5 and 14k).
public struct RecipeHint: Hashable, Sendable {
    public var recipeID: String
    /// One instance of each ingredient.
    public var instanceIDs: [Int]
    /// The ingredients sit side by side, but the result fits neither the Backpack nor the
    /// Storage Ring, so the Recipe waits.
    public var noRoom: Bool

    public init(recipeID: String, instanceIDs: [Int], noRoom: Bool = false) {
        self.recipeID = recipeID; self.instanceIDs = instanceIDs; self.noRoom = noRoom
    }
}

/// Refinement by Recipe (GDD section 5, 14v; ADRs 0005, 0006 and 0008): which Recipes a
/// Backpack crafts, where each Evolved Item lands, and which Recipes wait as hints. It knows
/// nothing of the Run, so its rules can be tested with a bare Backpack.
public enum Refinement {
    /// Crafts every Recipe whose Vessel and Reagent sit adjacent and legally placed, repeating
    /// until nothing changes, so chains craft in one go. Each Evolved Item takes the Vessel's
    /// instance and lands on the Vessel's cells, growing into free cells (the Reagent's among
    /// them) if it is bigger; else any free spot; else the Storage Ring, if it has room. With
    /// no room anywhere the Recipe waits. Recipes go in content order, oldest pair first.
    public static func settle(_ backpack: inout Backpack, storage: inout [PlacedItem], storageSlots: Int,
                              content: ContentLibrary) -> [RefinementEvent] {
        var events: [RefinementEvent] = []
        while let event = craftFirst(&backpack, storage: &storage, storageSlots: storageSlots, content: content) {
            events.append(event)
        }
        return events
    }

    /// Recipes whose ingredients are both in the Backpack but not crafted, in content order.
    /// A pair waiting side by side for room comes first, as a "no room" hint.
    public static func hints(in backpack: Backpack, content: ContentLibrary) -> [RecipeHint] {
        let items = backpack.items.sorted { $0.id < $1.id }
        let legal = legalItems(backpack)
        return recipes(within: Set(items.map(\.itemID)), content: content).compactMap { recipe in
            if let (a, b) = adjacentPairs(recipe, among: legal, in: backpack).first {
                return RecipeHint(recipeID: recipe.id, instanceIDs: [a.id, b.id], noRoom: true)
            }
            guard let (a, b) = pairs(recipe, among: items).first else { return nil }
            return RecipeHint(recipeID: recipe.id, instanceIDs: [a.id, b.id])
        }
    }

    /// Recipes whose ingredients the player would own both of after buying `itemID`: the
    /// other ingredient is among `owned` (one copy already owned, for a Recipe that takes two
    /// copies).
    public static func recipesCompleted(byBuying itemID: String, owned: [PlacedItem], content: ContentLibrary) -> [String] {
        let ownedIDs = owned.map(\.itemID)
        return content.recipes(using: itemID).filter { recipe in
            var other = recipe.ingredients
            other.remove(at: other.firstIndex(of: itemID)!)
            return ownedIDs.contains(other[0])
        }.map(\.id)
    }

    // MARK: Inside

    /// Crafts the first Recipe (in content order) whose Vessel and Reagent sit adjacent, using
    /// the oldest such pair that has room.
    private static func craftFirst(_ backpack: inout Backpack, storage: inout [PlacedItem], storageSlots: Int,
                                   content: ContentLibrary) -> RefinementEvent? {
        let items = legalItems(backpack)
        for recipe in recipes(within: Set(items.map(\.itemID)), content: content) {
            guard let result = content.item(recipe.result) else { continue }
            for (vessel, reagent) in adjacentPairs(recipe, among: items, in: backpack) {
                var trial = backpack
                _ = try? trial.remove(vessel.id)
                _ = try? trial.remove(reagent.id)
                if let spot = spot(for: result.footprint, covering: vessel, in: trial)
                    ?? trial.firstFit(footprint: result.footprint).map({ ($0.origin, $0.rotation) }) {
                    let evolved = PlacedItem(id: vessel.id, itemID: result.id, footprint: result.footprint,
                                             origin: spot.0, rotation: spot.1)
                    try! trial.place(evolved)
                    backpack = trial
                    return RefinementEvent(itemID: result.id, instanceID: vessel.id, recipeID: recipe.id)
                }
                guard storage.count < storageSlots else { continue }
                backpack = trial
                storage.append(PlacedItem(id: vessel.id, itemID: result.id, footprint: result.footprint, origin: Cell(0, 0)))
                return RefinementEvent(itemID: result.id, instanceID: vessel.id, recipeID: recipe.id, stored: true)
            }
        }
        return nil
    }

    /// Pairs of distinct instances that match a Recipe's Vessel and Reagent, in that order,
    /// oldest pair first. For a Recipe that takes two copies of one Item, each pair is listed
    /// once, with the copy placed first as the Vessel.
    static func pairs(_ recipe: RecipeDefinition, among items: [PlacedItem]) -> [(PlacedItem, PlacedItem)] {
        let same = recipe.ingredients[0] == recipe.ingredients[1]
        let firsts = items.filter { $0.itemID == recipe.ingredients[0] }
        let seconds = items.filter { $0.itemID == recipe.ingredients[1] }
        return firsts.flatMap { a in seconds.map { (a, $0) } }
            .filter { $0.0.id != $0.1.id && (!same || $0.0.id < $0.1.id) }
            .sorted { (min($0.0.id, $0.1.id), max($0.0.id, $0.1.id)) < (min($1.0.id, $1.1.id), max($1.0.id, $1.1.id)) }
    }

    /// Legally placed Backpack Items, oldest first: no Recipe fires through an overlap or from a
    /// locked cell, or from the Storage Ring.
    private static func legalItems(_ backpack: Backpack) -> [PlacedItem] {
        let illegal = Set(backpack.illegalItemIDs)
        return backpack.items.filter { !illegal.contains($0.id) }.sorted { $0.id < $1.id }
    }

    /// Adjacent pairs of a Recipe's ingredients among `items`.
    private static func adjacentPairs(_ recipe: RecipeDefinition, among items: [PlacedItem],
                                      in backpack: Backpack) -> [(PlacedItem, PlacedItem)] {
        pairs(recipe, among: items).filter { backpack.areAdjacent($0.0, $0.1) }
    }

    /// Recipes whose ingredients are all among `itemIDs`, in content order.
    private static func recipes(within itemIDs: Set<String>, content: ContentLibrary) -> [RecipeDefinition] {
        content.recipes.filter { itemIDs.contains($0.ingredients[0]) && itemIDs.contains($0.ingredients[1]) }
    }

    /// A free spot for `footprint` on `item`'s cells: first one covering all of them (its own
    /// origin and rotation first, then the rest in reading order), then one covering its
    /// top-left cell.
    private static func spot(for footprint: [Cell], covering item: PlacedItem, in backpack: Backpack) -> (Cell, Int)? {
        let mine = Set(item.cells)
        var candidates = [(item.origin, item.rotation)]
        for rotation in 0..<4 {
            for cell in Footprint.rotate(footprint, quarterTurns: rotation) {
                for target in item.cells {
                    candidates.append((Cell(target.column - cell.column, target.row - cell.row), rotation))
                }
            }
        }
        let ordered = [candidates[0]] + candidates.dropFirst().sorted { ($0.0, $0.1) < ($1.0, $1.1) }
        let free = ordered.filter { backpack.canOccupy(PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1)) }
        return free.first { mine.isSubset(of: PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1)) }
            ?? free.first { PlacedItem.cells(footprint: footprint, origin: $0.0, rotation: $0.1).contains(item.anchor) }
    }
}
