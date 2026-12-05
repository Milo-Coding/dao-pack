/// One thing the player does to a Run, as a value: the actions `Run` takes through its methods
/// (GDD 14aa, M46). A Run can record the actions it takes (`startRecording`), and `apply` plays
/// one back, so a Run played by the AutoPlayer can be replayed step by step.
public enum RunAction: Hashable, Sendable {
    /// Buys a shop offer, dropped on the Backpack at `origin` with `rotation`.
    case buy(slot: Int, origin: Cell, rotation: Int)
    /// Buys a shop offer into the Storage Ring.
    case buyToStorage(slot: Int, rotation: Int)
    case sell(instanceID: Int)
    case buyCell(Cell)
    /// Moves an owned Item onto the Backpack; a nil rotation keeps its own.
    case move(instanceID: Int, origin: Cell, rotation: Int?)
    case rotate(instanceID: Int)
    case store(instanceID: Int)
    case reroll
    case toggleSeal(slot: Int)
    case passPavilion
    case fight
    case enterEncounter
    /// With the Recipes the player had discovered, which the Sect Library will not teach again.
    case chooseEncounterOption(EncounterChoice, knownRecipes: Set<String>)
    case chooseBoon(String)
    case cashOut
    case continueEndless
}

extension Run {
    /// Starts keeping every action taken from now on in `actionLog`. Off by default, so the
    /// AutoPlayer's many trial copies pay nothing for it.
    public mutating func startRecording() {
        if actionLog == nil { actionLog = [] }
    }

    /// Adds an action to the log, when recording.
    mutating func record(_ action: RunAction) {
        actionLog?.append(action)
    }

    /// Takes one action, exactly as calling its method would.
    public mutating func apply(_ action: RunAction) throws {
        switch action {
        case .buy(let slot, let origin, let rotation): _ = try buy(slot: slot, at: origin, rotation: rotation)
        case .buyToStorage(let slot, let rotation): _ = try buyToStorage(slot: slot, rotation: rotation)
        case .sell(let id): try sell(id)
        case .buyCell(let cell): try buyCell(cell)
        case .move(let id, let origin, let rotation): _ = try move(id, to: origin, rotation: rotation)
        case .rotate(let id): _ = try rotate(id)
        case .store(let id): _ = try store(id)
        case .reroll: try reroll()
        case .toggleSeal(let slot): try toggleSeal(slot: slot)
        case .passPavilion: try passPavilion()
        case .fight: _ = try fight()
        case .enterEncounter: try enterEncounter()
        case .chooseEncounterOption(let choice, let known): _ = try chooseEncounterOption(choice, knownRecipes: known)
        case .chooseBoon(let id): try chooseBoon(id)
        case .cashOut: try cashOut()
        case .continueEndless: try continueEndless()
        }
    }
}
