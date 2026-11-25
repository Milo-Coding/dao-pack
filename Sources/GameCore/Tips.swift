/// Hints about the next fight for the Next panel (GDD 14p, M19).
public enum Tips {
    /// At most `limit` tips for a group of enemies, most important first and without repeats.
    /// A hand-written `tip` wins over the generated one; Bosses always come first.
    public static func forEncounter(_ enemies: [EnemyDefinition], limit: Int = 2) -> [String] {
        var tips: [String] = []
        let ordered = enemies.filter { $0.boss ?? false } + enemies.filter { !($0.boss ?? false) }
        for enemy in ordered {
            for tip in forEnemy(enemy) where !tips.contains(tip) { tips.append(tip); break }
        }
        let attackers = enemies.count
        if attackers >= 2 {
            let group = "\(attackers) enemies: damage to all enemies pays off."
            if !tips.contains(group) { tips.append(group) }
        }
        return Array(tips.prefix(limit))
    }

    /// Tips for one enemy, best first. The first is the one shown.
    public static func forEnemy(_ enemy: EnemyDefinition) -> [String] {
        var tips: [String] = []
        if let tip = enemy.tip { tips.append(tip) }
        if let percent = enemy.reflect?.burnPercent {
            tips.append("Bounces \(percent)% of burns back onto you: lean on direct damage.")
        }
        if enemy.enragePercentPerSecond ?? 0 > 0 {
            tips.append("Hits harder every second: end the fight fast.")
        }
        let heals = enemy.abilities.filter { $0.kind == .heal }
        if let heal = heals.min(by: { $0.cooldown < $1.cooldown }) {
            tips.append("Heals every \(seconds(heal.cooldown)): bring burst damage.")
        }
        // Statuses it puts on the Cultivator (GDD 14p).
        let kinds = Set(enemy.abilities.map(\.kind))
        if kinds.contains(.stun) { tips.append("Stuns one of your Items at a time: spread damage over many Items.") }
        if kinds.contains(.poison) { tips.append("Poisons you, through shields: bring healing.") }
        if kinds.contains(.chill) { tips.append("Chills you, slowing your cooldowns: hit hard early.") }
        if kinds.contains(.weaken) { tips.append("Weakens your hits: burn and poison ignore weaken.") }
        if let armor = enemy.armor, armor > 0 {
            tips.append("Armor \(armor) blunts every hit: big hits and burn get through.")
        }
        if enemy.abilities.contains(where: { $0.kind == .shield }) {
            tips.append("Shields itself: steady damage wears the shield down.")
        }
        if enemy.abilities.contains(where: { ($0.selfDamage ?? 0) > 0 }) {
            tips.append("Hurts itself when it attacks: shields buy time.")
        }
        let attacks = enemy.abilities.filter { $0.kind == .attack }
        if let fast = attacks.min(by: { $0.cooldown < $1.cooldown }), fast.cooldown <= 1.2 {
            tips.append("Attacks fast: shields and healing pay off.")
        }
        if let heavy = attacks.max(by: { $0.amount < $1.amount }), heavy.amount >= 9 {
            tips.append("Hits hard every \(seconds(heavy.cooldown)): stack shields.")
        }
        if tips.isEmpty, let attack = attacks.first {
            tips.append("Attacks every \(seconds(attack.cooldown)), nothing more: raw damage wins.")
        }
        return tips
    }

    static func seconds(_ value: Double) -> String {
        "\(Describe.number(value)) s"
    }
}
