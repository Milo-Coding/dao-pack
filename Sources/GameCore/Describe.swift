import Foundation

/// Player-facing text generated from content, shared by the app and the Simulator.
public enum Describe {
    static func number(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }

    public static func effect(_ kind: EffectKind, amount: Int, tag: Tag?) -> String {
        switch kind {
        case .damage: return "\(amount) damage"
        case .damageAll: return "\(amount) damage to all enemies"
        case .heal: return "heal \(amount)"
        case .shield: return "\(amount) shield"
        case .burn: return "\(amount) burn"
        case .triggerAdjacent: return "fire adjacent \(tag?.displayName ?? "") Items"
        }
    }

    public static func bonus(_ bonus: Bonus, multiplier: Double = 1) -> String {
        let n = number(bonus.amount * multiplier)
        switch bonus.stat {
        case .damage: return "+\(n) damage"
        case .shield: return "+\(n) shield"
        case .heal: return "+\(n) healing"
        case .burn: return "+\(n) burn"
        case .power: return "+\(n)% power"
        case .speed: return "+\(n)% speed"
        case .maxHealth: return "+\(n) max health"
        case .income: return "+\(n) Spirit Stones per Round"
        }
    }

    static func relation(_ relation: Relation, tag: Tag?) -> String {
        let tagText = tag.map { "\($0.displayName) Item" } ?? "Item"
        switch relation {
        case .adjacent: return "adjacent \(tagText)"
        case .sameRow: return "\(tagText) in the same row"
        case .sameColumn: return "\(tagText) in the same column"
        case .corner: return "corner"
        }
    }

    /// Rules text for an Item at a Tier, before placement bonuses.
    public static func rules(for item: ItemDefinition, tier: Int, content: ContentLibrary) -> [String] {
        let mult = content.powerMultiplier(tier: tier)
        var lines: [String] = []
        let effects = item.effects.map { e -> String in
            let text = effect(e.kind, amount: Int(((e.amount ?? 0) * mult).rounded()), tag: e.tag)
            return (e.oncePerBattle ?? false) ? "\(text) (once per battle)" : text
        }.joined(separator: ", ")
        switch item.trigger {
        case .cooldown: lines.append("Every \(number(item.cooldown ?? 0))s: \(effects).")
        case .battleStart: lines.append("Battle start: \(effects).")
        case .passive: break
        }
        if item.consumable ?? false { lines.append("Used up after one battle.") }
        for b in item.bonuses ?? [] { lines.append("\(bonus(b, multiplier: mult).capitalizedFirst).") }
        for s in item.synergies ?? [] {
            if s.relation == .corner {
                lines.append("\(bonus(s.bonus, multiplier: mult).capitalizedFirst) while in a corner.")
            } else {
                let each = (s.perMatch ?? false) ? " per" : " while next to an"
                let rel = relation(s.relation, tag: s.tag)
                lines.append((s.perMatch ?? false)
                    ? "\(bonus(s.bonus, multiplier: mult).capitalizedFirst)\(each) \(rel)."
                    : "\(bonus(s.bonus, multiplier: mult).capitalizedFirst) with any \(rel).")
            }
        }
        for a in item.auras ?? [] {
            let target: String
            switch a.relation {
            case .adjacent: target = "Adjacent \(a.tag.displayName) Items get"
            case .sameRow: target = "\(a.tag.displayName) Items in the same row get"
            case .sameColumn: target = "\(a.tag.displayName) Items in the same column get"
            case .corner: target = "Items get"
            }
            lines.append("\(target) \(bonus(a.bonus, multiplier: mult)).")
        }
        return lines
    }

    /// The resolved numbers for a placed Item, including every bonus.
    public static func current(_ item: ResolvedItem) -> String {
        let effects = item.effects.map { effect($0.kind, amount: $0.amount, tag: $0.tag) }.joined(separator: ", ")
        var parts: [String] = []
        switch item.trigger {
        case .cooldown:
            parts.append("Now: \(effects) every \(String(format: "%.2f", item.effectiveCooldownSeconds ?? 0))s")
        case .battleStart:
            parts.append("Now: \(effects) at battle start")
        case .passive:
            parts.append("Passive")
        }
        if item.lineLength > 0 { parts.append("Line +\(item.lineLength)") }
        if item.inRing { parts.append("in a Ring") }
        if item.clusterSize > 0 { parts.append("Cluster +\(item.clusterSize)") }
        if item.range > 1 { parts.append("reaches \(item.range) cells") }
        if item.headStartPercent > 0 { parts.append("head start \(Int(item.headStartPercent))%") }
        if item.countered { parts.append("countered: bonuses halved") }
        return parts.joined(separator: " · ")
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
