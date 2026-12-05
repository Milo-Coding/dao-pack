/// Plays a whole Run as Learned Expert (GDD 14aa, M46 step 3): the network's highest-scoring
/// open action, one step at a time, through `LearnedEnvironment`, so it plays by the same masks
/// and shop action cap it was trained with. The Run ends at Boss 3 or a defeat: no Endless.
public enum LearnedPlayer {
    /// The Play Style's id and name, as `--style` and reports show it.
    public static let style = PlayStyle(id: "learned-expert", name: "Learned Expert")

    /// Plays one Run, telling `observer` what happens, as `AutoPlayer.play` does.
    /// - `throughRound`: stop once that Round is played.
    public static func play<Observer: AutoPlayObserver>(
        network: LearnedNetwork, content: ContentLibrary, seed: UInt64, pathID: String = "sword",
        cultivatorID: String? = nil, throughRound: Int? = nil, observer: inout Observer
    ) throws -> Run {
        var digest = ScoreDigest()
        return try play(network: network, content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID,
                        throughRound: throughRound, observer: &observer, digest: &digest)
    }

    /// Plays one Run, also adding every score the network gives to `digest` (`--fingerprint`).
    public static func play<Observer: AutoPlayObserver>(
        network: LearnedNetwork, content: ContentLibrary, seed: UInt64, pathID: String = "sword",
        cultivatorID: String? = nil, throughRound: Int? = nil, observer: inout Observer, digest: inout ScoreDigest
    ) throws -> Run {
        var env = LearnedEnvironment(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID)
        let reader = try network.reader(for: env.space)
        var pavilionBefore: Run?
        while !env.isDone, throughRound.map({ env.run.state.round <= $0 }) ?? true {
            if env.run.state.phase == .shop, env.run.isPavilionOpen, pavilionBefore == nil { pavilionBefore = env.run }
            // A pick is always open until the Run ends (LearnedEnvironmentTests).
            guard let (pick, target) = network.choose(env, reader: reader, digest: &digest) else { break }
            let before = env.run
            let round = before.state.round
            let fighting = pick == env.space.fightPick
            if fighting { observer.willFight(before) }
            try env.step(pick: pick, target: target)
            if fighting, let report = env.run.state.lastBattle { observer.didFight(report, round: round, shopped: true) }
            if case .encounterOption(let i) = env.space.pick(pick) {
                observer.didChoose(before.encounterOptions()[i].choice, before: before)
            }
            if let start = pavilionBefore, !(env.run.state.phase == .shop && env.run.isPavilionOpen) {
                observer.didVisitPavilion(before: start, after: env.run)
                pavilionBefore = nil
            }
        }
        return env.run
    }

    public static func play(network: LearnedNetwork, content: ContentLibrary, seed: UInt64, pathID: String = "sword",
                            cultivatorID: String? = nil, throughRound: Int? = nil) throws -> Run {
        var observer = NoObserver()
        return try play(network: network, content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID,
                        throughRound: throughRound, observer: &observer)
    }
}
