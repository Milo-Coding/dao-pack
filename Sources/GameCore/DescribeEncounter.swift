#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// The text of Fortuitous Encounter choices (GDD 14k, 14n): what each one costs and its odds
/// in plain words, written from the Run's real numbers.
extension Describe {
    /// The title and detail line of an Encounter choice in `run`. `knownRecipes` are the
    /// Recipes the player has discovered, as passed to `Run.encounterOptions`.
    public static func encounterOption(_ option: EncounterOption, in run: Run,
                                       knownRecipes: Set<String> = []) -> (title: String, detail: String) {
        let active = run.state.activeEncounter
        let encounter = run.activeEncounter
        let amount = Int(encounter?.amount ?? 0)
        func kind(_ def: ItemDefinition) -> String {
            "\(ContentLibrary.tierName(def.tier)) \(def.element.rawValue.capitalizedWords) \(def.type.rawValue.capitalizedWords)"
        }
        switch option.choice {
        case .takeItem(let index):
            guard let def = active.flatMap({ run.content.item($0.itemIDs[index]) }) else { return ("", "") }
            return ("Take \(def.name)", "\(kind(def)), free")
        case .takeCostlyItem(let index):
            guard let def = active.flatMap({ run.content.item($0.costlyItemIDs[index]) }) else { return ("", "") }
            return ("Take \(def.name) for \(option.healthCost) health",
                    "\(kind(def)): pay \(encounter?.healthCostPercent ?? 0)% of your maximum health")
        case .drink:
            return ("Drink", "Heal to full (+\(run.maxHealth - run.state.health) health)")
        case .absorb:
            return ("Absorb", "+\(amount) maximum health for the rest of the Run")
        case .openTomb:
            guard let def = active?.itemIDs.first.flatMap(run.content.item), let guardian = run.tombGuardian else { return ("", "") }
            return ("Open the tomb",
                    "Fight a \(guardian.name) at \(amount)% strength to win \(def.name) (\(ContentLibrary.tierName(def.tier))). "
                        + "Losing ends the Run, like any lost battle.")
        case .study:
            let left = run.recipesToLearn(knownRecipes: knownRecipes).count
            return ("Study", left > 0 ? "Learn a Recipe you have not discovered"
                                      : "Nothing new here: sell the scraps for \(amount) Spirit Stones")
        case .studyAllNight:
            return ("Study through the night", "Learn two Recipes you have not discovered, for \(option.healthCost) health")
        case .stake(let stake):
            return ("Stake \(stake)", "\(encounter?.winPercent ?? 50)% chance to win \(stake) more, else lose \(stake)")
        case .walkOn:
            return ("Walk on", "Take nothing and go on to the next Round")
        }
    }

    /// Why an Encounter choice cannot be made now.
    public static func encounterBlock(_ block: EncounterBlock) -> String {
        switch block {
        case .noRoom: "No room in the Backpack or the Storage Ring"
        case .notEnoughSpiritStones: "Not enough Spirit Stones"
        }
    }
}
