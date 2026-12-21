import Foundation

/// One Scene (CONTEXT.md): a picture of a place, listed in `Content/scenes.json` and drawn by
/// `tools/make_scenes.py`. Cosmetic only (GDD 14af).
public struct SceneDefinition: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    /// Its image, relative to `Content/`.
    public var file: String
    /// The Ambience over it.
    public var ambience: String?

    public init(id: String, file: String, ambience: String? = nil) {
        self.id = id
        self.file = file
        self.ambience = ambience
    }

    /// Every Scene is drawn at this size, and cropped to its center to fill a screen.
    public static let width = 640, height = 400
}

/// One Ambience (CONTEXT.md): small pieces, such as snowflakes, that drift over a Scene. Sizes are
/// in the Scene's own pixels and speeds in those pixels a second.
public struct Ambience: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    /// 6-digit hex colors, shared out among the pieces.
    public var colors: [String]
    public var count: Int
    public var width: Int
    public var height: Int
    /// Downward speed; negative rises.
    public var fall: Double
    /// Rightward speed; negative goes left.
    public var drift: Double
    /// How far a piece swings from side to side.
    public var sway: Double
    /// How much a piece dims as it glimmers: 0 never, 1 until it is gone.
    public var twinkle: Double
    public var opacity: Double
    /// The rows of the Scene the pieces stay between.
    public var top: Int
    public var bottom: Int

    /// One piece at one moment, in the Scene's pixels.
    public struct Piece: Equatable, Sendable {
        public var x: Int, y: Int
        public var opacity: Double
        /// Index into `colors`.
        public var color: Int
    }

    /// Where every piece is at a time in seconds. It depends on nothing else, so nothing is stored
    /// and no random number is drawn. `web/js/ambience.js` has the same sums.
    public func pieces(at time: Double) -> [Piece] {
        (0..<count).map { i in
            func pick(_ k: Double) -> Double {
                let v = sin(Double(i) * 12.9898 + k * 78.233) * 43758.5453
                return v - v.rounded(.down)
            }
            func wrap(_ v: Double, _ span: Double) -> Double { v - (v / span).rounded(.down) * span }
            let speed = 0.7 + 0.6 * pick(3)
            let swing = sway * sin(time * 0.9 * speed + pick(2) * 2 * .pi)
            let across = Double(SceneDefinition.width + width), down = Double(bottom - top + height)
            let glimmer = 0.5 + 0.5 * sin(time * 1.7 * speed + pick(4) * 2 * .pi)
            return Piece(x: Int(wrap(pick(0) * across + drift * speed * time + swing, across).rounded(.down)) - width,
                         y: Int(wrap(pick(1) * down + fall * speed * time, down).rounded(.down)) - height + top,
                         opacity: opacity * (1 - twinkle * glimmer), color: i % max(1, colors.count))
        }
    }

    /// Sideways shift of one of a piece's rows, and how much shorter it is at each end: tall pieces
    /// lean along their path, as rain does, and long flat ones narrow to a lens, as mist does.
    public func row(_ row: Int) -> (shift: Int, inset: Int) {
        if height > width, fall != 0 { return (Int((Double(row) * drift / fall).rounded()), 0) }
        if width >= 8 * height { return (0, abs(2 * row + 1 - height) * width / (3 * height)) }
        return (0, 0)
    }

    /// Redraws a second. Few, to suit pixel art and save power.
    public static let framesPerSecond = 15.0

    var problems: [String] {
        var out: [String] = []
        if colors.isEmpty || colors.contains(where: { $0.count != 6 || UInt64($0, radix: 16) == nil }) { out.append("\(id): bad Ambience colors") }
        if !(1...300).contains(count) || width < 1 || height < 1 { out.append("\(id): bad Ambience count or size") }
        if !(0...1).contains(twinkle) || !(0...1).contains(opacity) { out.append("\(id): Ambience twinkle and opacity go from 0 to 1") }
        if top < 0 || bottom > SceneDefinition.height || top >= bottom { out.append("\(id): Ambience rows are outside the Scene") }
        return out
    }
}

/// `scenes.json`: every Scene, and the ones that belong to no Region or Encounter.
public struct SceneList: Codable, Hashable, Sendable {
    /// Behind the menus.
    public var menu: String
    /// While the Treasure Pavilion is open.
    public var pavilion: String
    public var scenes: [SceneDefinition]
    public var ambiences: [Ambience]

    public init(menu: String, pavilion: String, scenes: [SceneDefinition], ambiences: [Ambience] = []) {
        self.menu = menu
        self.pavilion = pavilion
        self.scenes = scenes
        self.ambiences = ambiences
    }
}

/// What of a Run is on screen, which decides whose Scene shows behind it.
public enum RunMoment: Sendable {
    /// The Round itself, or whatever else the Run's phase shows.
    case round
    /// A battle already fought, being watched.
    case battle
    case regionMap
}

extension ContentLibrary {
    public func scene(_ id: String) -> SceneDefinition? { scenes?.scenes.first { $0.id == id } }

    public func ambience(of scene: SceneDefinition) -> Ambience? { scenes?.ambiences.first { $0.id == scene.ambience } }

    /// The Scene behind the screen: the Run's, or the menus' when there is no Run on screen.
    public func scene(for run: Run?, at moment: RunMoment = .round) -> SceneDefinition? {
        guard let run else { return scenes.flatMap { scene($0.menu) } }
        return run.sceneID(at: moment).flatMap(scene)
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
        problems += scenes.ambiences.flatMap(\.problems)
        if Set(scenes.ambiences.map(\.id)).count != scenes.ambiences.count { problems.append("Duplicate Ambience ids") }
        for scene in scenes.scenes where ambience(of: scene) == nil { problems.append("\(scene.id): unknown Ambience \(scene.ambience ?? "none")") }
        check(scenes.menu, "menus")
        check(scenes.pavilion, "Treasure Pavilion")
        for encounter in encounters { check(encounter.scene, encounter.id) }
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
    /// Where the Cultivator is (GDD 14af). That is the Region of this Round, in its Boss version
    /// from the start of the Boss Round until the Boss is beaten, unless they have stepped into a
    /// Fortuitous Encounter or the Treasure Pavilion. A battle being watched is shown in the
    /// place it was fought, which a win has already left behind.
    public func sceneID(at moment: RunMoment = .round) -> String? {
        let watching = moment == .battle
        let round = watching ? state.lastFoughtRound : state.round
        // The only battle in an Encounter's Round is the one inside it: the Ancient Tomb's.
        if watching || (moment == .round && state.phase == .encounter), let scene = encounter(round: round)?.scene { return scene }
        if moment == .round, isPavilionOpen, let scenes = content.scenes { return scenes.pavilion }
        guard let region = content.region(round: round, regionIDs: regionIDs) else { return nil }
        let bossBeaten: Bool
        switch state.phase {
        case .breakthrough, .victory, .cashedOut: bossBeaten = !watching
        default: bossBeaten = false
        }
        return content.isBossRound(round) && !bossBeaten ? region.bossScene : region.scene
    }
}
