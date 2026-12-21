/// One Scene (CONTEXT.md): a picture of a place, listed in `Content/scenes.json` and drawn by
/// `tools/make_scenes.py`. Cosmetic only (GDD 14af).
public struct SceneDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    /// Its image, relative to `Content/`.
    public var file: String

    public init(id: String, file: String) {
        self.id = id
        self.file = file
    }

    /// Every Scene is drawn at this size, and cropped to its center to fill a screen.
    public static let width = 640, height = 400
}

/// `scenes.json`: every Scene, and the one shown behind the menus.
public struct SceneList: Codable, Hashable, Sendable {
    public var menu: String
    public var scenes: [SceneDefinition]

    public init(menu: String, scenes: [SceneDefinition]) {
        self.menu = menu
        self.scenes = scenes
    }
}

extension ContentLibrary {
    public func scene(_ id: String) -> SceneDefinition? { scenes?.scenes.first { $0.id == id } }

    /// The Scene behind the screen: the Run's, or the menus' when there is no Run on screen.
    public func scene(for run: Run?, watchingBattle: Bool = false) -> SceneDefinition? {
        guard let run else { return scenes.flatMap { scene($0.menu) } }
        return run.sceneID(watchingBattle: watchingBattle).flatMap(scene)
    }

    func validateScenes() -> [String] {
        guard let scenes else { return [] }
        var problems: [String] = []
        let ids = Set(scenes.scenes.map(\.id))
        if ids.count != scenes.scenes.count { problems.append("Duplicate Scene ids") }
        func check(_ id: String?, _ user: String) {
            guard let id else { problems.append("\(user): no Scene"); return }
            if !ids.contains(id) { problems.append("\(user): unknown Scene \(id)") }
        }
        check(scenes.menu, "menus")
        for region in regions {
            check(region.scene, region.id)
            check(region.bossScene, "\(region.id) Boss")
        }
        return problems
    }
}

extension RunState {
    /// The Round of the fight just fought. The state is saved after the fight, so a win has
    /// already moved it on to the next Round; a loss leaves it where it was.
    public var lastFoughtRound: Int { phase == .defeat ? round : max(1, roundsCleared) }
}

extension Run {
    /// Where the Cultivator is (GDD 14af): the Region of this Round, in its Boss version from the
    /// start of the Boss Round until the Boss is beaten. While a battle is being watched, it is
    /// the place that battle was fought, which a win has already left behind.
    public func sceneID(watchingBattle: Bool = false) -> String? {
        let round = watchingBattle ? state.lastFoughtRound : state.round
        guard let region = content.region(round: round, regionIDs: regionIDs) else { return nil }
        let bossBeaten: Bool
        switch state.phase {
        case .breakthrough, .victory, .cashedOut: bossBeaten = !watchingBattle
        default: bossBeaten = false
        }
        return content.isBossRound(round) && !bossBeaten ? region.bossScene : region.scene
    }
}
