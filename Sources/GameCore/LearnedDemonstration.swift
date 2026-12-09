/// The heuristic Expert's Run as the Learned Play Style sees it (GDD 14aa, M46 step 4): each
/// step's environment before the action, with the pick and target the Expert took. The trainer
/// first learns to copy these, then keeps a fading pull toward them while PPO trains.
public struct LearnedDemonstration: Sendable {
    public struct Step: Sendable {
        /// The Run before the action, so its observation and masks are what the learner sees.
        public let before: LearnedEnvironment
        public let pick: Int
        public let target: Int?
        public let reward: Double
    }

    public let steps: [Step]
    /// True when the demonstration ends where the Expert's Run ended. False when an action
    /// could not be taken under the learner's shop action cap, so the rest was left out.
    public let complete: Bool
    public let won: Bool

    /// Plays the heuristic Expert from `seed` and replays its recorded actions through a
    /// `LearnedEnvironment` with the learner's shop action cap.
    public init(content: ContentLibrary, seed: UInt64, pathID: String, cultivatorID: String? = nil,
                style: PlayStyle = .expert, space: LearnedSpace? = nil) {
        var observer = NoObserver()
        let played = AutoPlayer.play(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID,
                                     style: style, recordActions: true, observer: &observer)
        var env = LearnedEnvironment(content: content, seed: seed, pathID: pathID, cultivatorID: cultivatorID,
                                     space: space)
        var steps: [Step] = []
        var complete = true
        for action in played.actionLog ?? [] {
            guard !env.isDone else { break }
            // `step` refuses an action its masks shut, as past the cap.
            let before = env
            guard let encoded = env.encode(action),
                  let result = try? env.step(pick: encoded.pick, target: encoded.target) else { complete = false; break }
            steps.append(Step(before: before, pick: encoded.pick, target: encoded.target, reward: result.reward))
        }
        self.steps = steps
        self.complete = complete && env.isDone
        self.won = env.run.hasWon
    }
}
