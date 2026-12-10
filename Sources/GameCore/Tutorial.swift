/// The tutorial (GDD 14ab, M47): a guided first Run whose first Rounds are scripted, then a tip
/// the first time each later topic comes up. Loaded from `Content/tutorial.json`.
public struct TutorialScript: Codable, Hashable, Sendable {
    /// The Sect the guided Run plays, and its seed, so the Region and the Fortuitous
    /// Encounter's Round are the same every time.
    public var path: String
    public var seed: UInt64
    /// The scripted Rounds, in order.
    public var rounds: [TutorialRound]
    /// The guided Run's steps, in order.
    public var steps: [TutorialStep]
    /// The text of each first-time tip, by topic.
    public var tips: [TipTopic: String]

    public init(path: String, seed: UInt64, rounds: [TutorialRound], steps: [TutorialStep], tips: [TipTopic: String]) {
        self.path = path; self.seed = seed; self.rounds = rounds; self.steps = steps; self.tips = tips
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        path = try c.decode(String.self, forKey: .path)
        seed = try c.decode(UInt64.self, forKey: .seed)
        rounds = try c.decode([TutorialRound].self, forKey: .rounds)
        steps = try c.decode([TutorialStep].self, forKey: .steps)
        // Keyed by topic name in JSON; an unknown topic is a content error, caught by validation.
        let raw = try c.decode([String: String].self, forKey: .tips)
        var tips: [TipTopic: String] = [:]
        for (key, text) in raw {
            guard let topic = TipTopic(rawValue: key) else {
                throw DecodingError.dataCorruptedError(forKey: .tips, in: c, debugDescription: "Unknown tip topic \(key)")
            }
            tips[topic] = text
        }
        self.tips = tips
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(path, forKey: .path)
        try c.encode(seed, forKey: .seed)
        try c.encode(rounds, forKey: .rounds)
        try c.encode(steps, forKey: .steps)
        try c.encode(Dictionary(uniqueKeysWithValues: tips.map { ($0.key.rawValue, $0.value) }), forKey: .tips)
    }

    private enum CodingKeys: String, CodingKey { case path, seed, rounds, steps, tips }

    /// The scripted Round, if `round` is one.
    public func round(_ round: Int) -> TutorialRound? { rounds.first { $0.round == round } }

    /// The step to show now, given how many steps are done and the Round in hand, with its
    /// index. A step of an earlier Round that was never done is passed over; a step of a later
    /// Round waits. Nil once every step is done or none belongs to this Round yet.
    public func currentStep(done: Int, round: Int) -> (index: Int, step: TutorialStep)? {
        guard let index = steps.indices.first(where: { $0 >= done && steps[$0].round >= round }),
              steps[index].round == round else { return nil }
        return (index, steps[index])
    }

    /// How many steps are done once `fired` has happened in `run`: the step showing is done
    /// when it fired, and so is each next one whose state already holds (a Line already laid).
    public func advance(done: Int, fired: Set<TutorialTrigger>, run: Run) -> Int {
        var done = done
        while let (index, step) = currentStep(done: done, round: run.state.round),
              fired.contains(step.doneWhen) || step.doneWhen.holds(in: run) {
            done = index + 1
        }
        return done
    }

    /// Whether the guided steps are all behind the player at `round`.
    public func isFinished(done: Int, round: Int) -> Bool {
        !steps.indices.contains { $0 >= done && steps[$0].round >= round }
    }
}

/// One scripted Round of the guided Run: its shop and its enemies, in place of the seed's.
public struct TutorialRound: Codable, Hashable, Sendable {
    public var round: Int
    /// Item ids, one per shop slot. Rerolls draw as usual.
    public var shop: [String]
    /// Enemy ids. A scripted Round has no Rival.
    public var enemies: [String]

    public init(round: Int, shop: [String], enemies: [String]) {
        self.round = round; self.shop = shop; self.enemies = enemies
    }
}

/// One step of the guided Run: a line of text that stays until the player does what it says.
public struct TutorialStep: Codable, Hashable, Sendable {
    public var id: String
    public var round: Int
    public var text: String
    public var doneWhen: TutorialTrigger

    public init(id: String, round: Int, text: String, doneWhen: TutorialTrigger) {
        self.id = id; self.round = round; self.text = text; self.doneWhen = doneWhen
    }
}

/// What finishes a guided step.
public enum TutorialTrigger: String, Codable, Hashable, Sendable, CaseIterable {
    /// The player taps "Got it".
    case gotIt
    /// An Item is bought.
    case buy
    /// An Item or a shop offer is turned.
    case rotate
    /// A battle starts.
    case fight
    /// A Recipe is crafted.
    case refine
    /// The Backpack has a Line of two or more Items.
    case line
    /// An Item goes into the Storage Ring.
    case store
    case sell
    /// An offer is Sealed.
    case seal

    /// The trigger an action fires, if any. `refine` and `line` come from what the action did
    /// (`fired(after:refined:run:)`), and turning a shop offer is the app's to report.
    public static func of(_ action: RunAction) -> TutorialTrigger? {
        switch action {
        case .buy, .buyToStorage: return .buy
        case .rotate: return .rotate
        case .move(_, _, let rotation): return rotation == nil ? nil : .rotate
        case .fight: return .fight
        case .store: return .store
        case .sell: return .sell
        case .toggleSeal: return .seal
        default: return nil
        }
    }

    /// Whether the Run already shows what the trigger asks for, so its step is done before
    /// the player acts. Only `line` is a state; the others are things the player does.
    public func holds(in run: Run) -> Bool {
        self == .line && run.analysis.items.contains(where: { $0.lineLength > 0 })
    }

    /// Every trigger the action fired: its own, `refine` when it crafted a Recipe, and `line`
    /// when the Backpack now has a Line.
    public static func fired(after action: RunAction, refined: Bool, run: Run) -> Set<TutorialTrigger> {
        var fired = Set([of(action)].compactMap { $0 })
        if refined { fired.insert(.refine) }
        if TutorialTrigger.line.holds(in: run) { fired.insert(.line) }
        return fired
    }
}

/// A topic that gets a tip the first time it comes up (GDD 14ab).
public enum TipTopic: String, Codable, Hashable, Sendable, CaseIterable {
    /// The Sect's grid rule, on the first Round of that Sect's first Run. Its text is the Sect's own.
    case sect
    /// Locked cells for sale in the shop.
    case cells
    /// A Breakthrough's Boons.
    case breakthrough
    /// A Fortuitous Encounter.
    case encounter
    /// A Boss coming up.
    case boss
    /// The Treasure Pavilion open in the shop.
    case pavilion
    /// An Item that applies a Status.
    case statuses

    /// The key a seen tip is remembered by: the Sect tip once per Sect, the others once.
    public func key(pathID: String) -> String { self == .sect ? "sect.\(pathID)" : rawValue }

    /// The first-time tip to show now: the first topic that applies and has not been seen.
    /// None while a guided Round is scripted, so the guided steps have the banner to themselves.
    public static func next(for run: Run, seen: Set<String>) -> TipTopic? {
        if run.scriptedRound != nil { return nil }
        return applying(to: run).first { !seen.contains($0.key(pathID: run.state.pathID)) }
    }

    /// The topics that apply to the Run right now, in the order their tips are shown.
    public static func applying(to run: Run) -> [TipTopic] {
        var topics: [TipTopic] = []
        switch run.state.phase {
        case .shop:
            if run.state.round == 1 { topics.append(.sect) }
            if run.state.pavilion != nil { topics.append(.pavilion) }
            if run.state.upcomingEnemies.contains(where: { run.content.enemy($0)?.boss ?? false }) { topics.append(.boss) }
            if !run.buyableCells.isEmpty { topics.append(.cells) }
            if run.state.backpack.items.contains(where: { run.content.item($0.itemID)?.appliesStatus ?? false }) {
                topics.append(.statuses)
            }
        case .breakthrough: topics.append(.breakthrough)
        case .encounter: topics.append(.encounter)
        default: break
        }
        return topics
    }
}

extension ItemDefinition {
    /// Whether any effect puts a Status on an enemy.
    public var appliesStatus: Bool {
        effects.contains { [.burn, .poison, .stun, .chill, .weaken].contains($0.kind) }
    }
}

extension ContentLibrary {
    /// Problems with `tutorial.json` (GDD 14ab).
    func validateTutorial() -> [String] {
        guard let t = tutorial else { return [] }
        var problems: [String] = []
        guard let sect = path(t.path), sect.playable else { return ["tutorial: unknown Sect \(t.path)"] }
        for r in t.rounds {
            if r.shop.count != balance.shopSize { problems.append("tutorial round \(r.round): needs \(balance.shopSize) shop Items") }
            for id in r.shop {
                guard let def = item(id) else { problems.append("tutorial round \(r.round): unknown Item \(id)"); continue }
                if def.isEvolved { problems.append("tutorial round \(r.round): \(id) is not sold in the shop") }
                if let paths = def.paths, !paths.contains(sect.id) { problems.append("tutorial round \(r.round): \(id) is not a \(sect.name) Item") }
                if def.unlockCost != nil { problems.append("tutorial round \(r.round): \(id) must not need unlocking") }
            }
            if r.enemies.isEmpty { problems.append("tutorial round \(r.round): needs an enemy") }
            for id in r.enemies where enemy(id) == nil { problems.append("tutorial round \(r.round): unknown enemy \(id)") }
            if isBossRound(r.round) { problems.append("tutorial round \(r.round): a Boss Round can't be scripted") }
        }
        if Set(t.rounds.map(\.round)).count != t.rounds.count { problems.append("tutorial: a Round is scripted twice") }
        if Set(t.steps.map(\.id)).count != t.steps.count { problems.append("tutorial: duplicate step ids") }
        if t.steps.map(\.round) != t.steps.map(\.round).sorted() { problems.append("tutorial: steps must be in Round order") }
        for s in t.steps where s.text.isEmpty { problems.append("tutorial step \(s.id): needs text") }
        for topic in TipTopic.allCases where topic != .sect && (t.tips[topic] ?? "").isEmpty {
            problems.append("tutorial: no tip for \(topic.rawValue)")
        }
        return problems
    }
}
