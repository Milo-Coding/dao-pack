/// The current Region's Rounds as a path of nodes, for the Region Map (CONTEXT.md, GDD 14p).
/// Each node links to the nodes after it, so a branching path can be added later without
/// changing the shape of the data; today every node has one next node.
public struct RegionMap: Hashable, Sendable {
    public enum NodeKind: String, Hashable, Sendable {
        case fight, encounter, boss, rival
    }

    public struct Node: Hashable, Sendable, Identifiable {
        /// The Round it stands for.
        public var round: Int
        public var kind: NodeKind
        /// Won or resolved already.
        public var cleared: Bool
        /// The Round being played now.
        public var current: Bool
        /// Rounds of the nodes that follow it.
        public var next: [Int]
        public var id: Int { round }
    }

    public var regionName: String
    public var nodes: [Node]
    /// A Breakthrough (or, in Endless, a Boon) follows the Boss.
    public var breakthroughAfterBoss: Bool

    /// Where the current node is in `nodes`.
    public var currentIndex: Int? { nodes.firstIndex(where: \.current) }
}

extension Run {
    /// The map of the Region the Run is in now.
    public var regionMap: RegionMap {
        let perRegion = content.roundsPerRegion
        let first = (state.round - 1) / perRegion * perRegion + 1
        let rounds = Array(first..<(first + perRegion))
        let spot = encounterSpot(state.round)
        // After a Boss win the Round stays put while the Breakthrough or victory is shown.
        let wonThisRound: Bool
        switch state.phase {
        case .breakthrough, .victory, .cashedOut: wonThisRound = true
        default: wonThisRound = false
        }
        let nodes = rounds.enumerated().map { index, round -> RegionMap.Node in
            let rivalHere = !state.rivalIDs.isEmpty && !content.isEndless(round: round) && content.isRivalRound(round)
                // A scripted Round of the guided Run has no Rival (GDD 14ab), also once the
                // guidance has ended after it.
                && !(content.tutorial?.round(round) != nil && (state.guided || round <= (state.guidanceEndedRound ?? 0)))
            let kind: RegionMap.NodeKind = content.isBossRound(round) ? .boss
                : rivalHere ? .rival
                : (content.roundInRegion(round) == spot ? .encounter : .fight)
            let cleared = round < state.round || (round == state.round && wonThisRound)
            return RegionMap.Node(round: round, kind: kind, cleared: cleared, current: round == state.round,
                                  next: index + 1 < rounds.count ? [rounds[index + 1]] : [])
        }
        let bossRound = rounds.last ?? state.round
        let breakthrough = content.balance.breakthroughRounds.contains(bossRound) || content.isEndless(round: bossRound)
        return RegionMap(regionName: region?.name ?? "", nodes: nodes, breakthroughAfterBoss: breakthrough)
    }
}
