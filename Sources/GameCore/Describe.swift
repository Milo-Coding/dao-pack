#if os(WASI)
import FoundationEssentials
import WASILibc
#else
import Foundation
#endif

/// Player-facing text generated from content, shared by the app and the Simulator.
public enum Describe {
    static func number(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : Format.fixed(value, digits: 1)
    }

    public static func effect(_ kind: EffectKind, amount: Int, tag: Tag?) -> String {
        switch kind {
        case .damage: return "\(amount) damage"
        case .damageAll: return "\(amount) damage to all enemies"
        case .heal: return "heal \(amount)"
        case .shield: return "\(amount) shield"
        case .burn: return "\(amount) burn"
        case .triggerAdjacent: return "fire adjacent \(tag?.displayName ?? "") Items"
        case .poison: return "\(amount) poison"
        case .stun: return "stun \(number(Double(amount) / 10))s"
        case .chill: return "\(amount) chill"
        case .weaken: return "\(amount) weaken"
        }
    }

    /// "12 damage (1.2x Qi)": the worked number at the starting stats, then the multiple.
    static func scaled(_ multiple: Double, _ stat: CultivatorStat, balance: BalanceConfig) -> (amount: Int, note: String) {
        let base: Double
        switch stat {
        case .qi: base = balance.qi
        case .defense: base = balance.defense
        case .maxHealth: base = Double(balance.baseMaxHealth)
        }
        return (Int((multiple * base).rounded()), "(\(Format.general(multiple))x \(stat.displayName))")
    }

    /// An effect from content, its stat multiple worked out at the starting stats.
    public static func effect(_ e: EffectDefinition, balance: BalanceConfig) -> String {
        let raw = e.amount ?? 0
        guard let stat = e.kind.scalingStat else { return effect(e.kind, amount: Int(raw.rounded()), tag: e.tag) }
        let worked = scaled(raw, stat, balance: balance)
        return "\(effect(e.kind, amount: worked.amount, tag: e.tag)) \(worked.note)"
    }

    public static func bonus(_ bonus: Bonus, balance: BalanceConfig? = nil) -> String {
        let n = number(bonus.amount)
        if let balance, let stat = bonus.stat.scalingStat {
            let worked = scaled(bonus.amount, stat, balance: balance)
            let word = bonus.stat == .heal ? "healing" : bonus.stat.rawValue
            return "+\(worked.amount) \(word) \(worked.note)"
        }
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

    /// Rules text for an Item, before placement bonuses.
    public static func rules(for item: ItemDefinition, content: ContentLibrary) -> [String] {
        var lines: [String] = []
        let balance = content.balance
        func text(_ e: EffectDefinition) -> String {
            let t = effect(e, balance: balance)
            switch e.limit {
            case 1?: return "\(t) (once per battle)"
            case 2?: return "\(t) (twice per battle)"
            case let n?: return "\(t) (\(n) times per battle)"
            case nil: return t
            }
        }
        let atStart = item.trigger == .cooldown ? item.effects.filter { $0.trigger == .battleStart && $0.condition == nil && $0.every == nil } : []
        if !atStart.isEmpty { lines.append("Battle start: \(atStart.map(text).joined(separator: ", ")).") }
        let plain = item.effects.filter { $0.condition == nil && $0.every == nil && !atStart.contains($0) }
        let effects = plain.map(text).joined(separator: ", ")
        if !plain.isEmpty {
            switch item.trigger {
            case .cooldown: lines.append("Every \(number(item.cooldown ?? 0))s: \(effects).")
            case .battleStart: lines.append("Battle start: \(effects).")
            case .passive: break
            }
        }
        for e in item.effects where e.condition != nil || e.every != nil {
            lines.append("\(conditionText(e)): \(text(e)).")
        }
        if item.consumable ?? false { lines.append("Used up after one battle.") }
        for b in item.bonuses ?? [] { lines.append("\(bonus(b, balance: balance).capitalizedFirst).") }
        for s in item.synergies ?? [] {
            if s.relation == .corner {
                lines.append("\(bonus(s.bonus, balance: balance).capitalizedFirst) while in a corner.")
            } else {
                let each = (s.perMatch ?? false) ? " per" : " while next to an"
                let rel = relation(s.relation, tag: s.tag)
                lines.append((s.perMatch ?? false)
                    ? "\(bonus(s.bonus, balance: balance).capitalizedFirst)\(each) \(rel)."
                    : "\(bonus(s.bonus, balance: balance).capitalizedFirst) with any \(rel).")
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
            lines.append("\(target) \(bonus(a.bonus, balance: balance)).")
        }
        return lines
    }

    /// "Every 3rd firing", "On hit", "Below half health", or both joined.
    public static func conditionText(_ e: EffectDefinition) -> String {
        var parts: [String] = []
        if let every = e.every { parts.append("Every \(ordinal(every)) firing") }
        switch e.condition {
        case .onHit?: parts.append(parts.isEmpty ? "On hit" : "on hit")
        case .belowHalf?: parts.append(parts.isEmpty ? "Below half health" : "below half health")
        case nil: break
        }
        return parts.joined(separator: ", ")
    }

    static func ordinal(_ n: Int) -> String {
        let suffix: String
        switch (n % 10, n % 100) {
        case (_, 11...13): suffix = "th"
        case (1, _): suffix = "st"
        case (2, _): suffix = "nd"
        case (3, _): suffix = "rd"
        default: suffix = "th"
        }
        return "\(n)\(suffix)"
    }

    /// The resolved numbers for a placed Item, including every bonus.
    public static func current(_ item: ResolvedItem) -> String {
        let effects = item.effects.map { e -> String in
            let t = effect(e.kind, amount: e.amount, tag: e.tag)
            let when = [e.every.map { "every \(ordinal($0))" }, e.condition.map { $0 == .onHit ? "on hit" : "below half" }].compactMap { $0 }
            return when.isEmpty ? t : "\(t) (\(when.joined(separator: ", ")))"
        }.joined(separator: ", ")
        var parts: [String] = []
        switch item.trigger {
        case .cooldown:
            parts.append("Now: \(effects) every \(Format.fixed(item.effectiveCooldownSeconds ?? 0, digits: 2))s")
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

    /// A Cultivator's starting numbers that differ from `balance.json`, each with its worked
    /// value and the difference, such as "Qi 12 (+2)" (GDD 14y). Empty for one who differs in nothing.
    public static func cultivatorStats(_ cultivator: CultivatorDefinition, balance: BalanceConfig) -> [String] {
        guard let s = cultivator.stats else { return [] }
        let b = s.applied(to: balance)
        func line(_ name: String, _ value: Double, _ change: Double?) -> String? {
            guard let change, change != 0 else { return nil }
            return "\(name) \(number(value)) (\(change > 0 ? "+" : "\u{2212}")\(number(abs(change))))"
        }
        return [
            line("Qi", b.qi, s.qi),
            line("Defense", b.defense, s.defense),
            line("Health", Double(b.baseMaxHealth), s.maxHealth.map(Double.init)),
            line("Spirit Stones", Double(b.startingSpiritStones), s.spiritStones.map(Double.init)),
            line("Income", Double(b.incomeBase), s.income.map(Double.init)),
            line("Storage Ring", Double(b.storageRingSlots ?? 3), s.storageSlots.map(Double.init)),
            line("Free rerolls", Double(b.freeRerollsPerRound), s.freeRerolls.map(Double.init)),
        ].compactMap { $0 }
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
