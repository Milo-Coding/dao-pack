/// Damage, healing and damage prevented by one Item in one battle (GDD section 4 debrief).
public struct Contribution: Codable, Hashable, Sendable {
    public var damage: Int = 0
    public var healing: Int = 0
    public var prevented: Int = 0

    public init(damage: Int = 0, healing: Int = 0, prevented: Int = 0) {
        self.damage = damage
        self.healing = healing
        self.prevented = prevented
    }

    public var total: Int { damage + healing + prevented }
}

public enum BattleOutcome: String, Codable, Sendable {
    case victory, defeat
}

/// One number shown in battle: who it landed on, what kind it is and how much (GDD 14i).
public struct BattleAmount: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case damage, burn, heal, shield, reflect, pressure
        /// Poison damage (GDD 14p).
        case poison
    }

    /// The enemy's index, or nil for the Cultivator.
    public var enemy: Int?
    public var kind: Kind
    public var amount: Int

    public init(enemy: Int?, kind: Kind, amount: Int) {
        self.enemy = enemy
        self.kind = kind
        self.amount = amount
    }
}

/// What happened at one moment, with the state right after it.
public struct BattleEvent: Codable, Hashable, Sendable {
    public enum Kind: Codable, Hashable, Sendable {
        case itemFired(instanceID: Int)
        case enemyActed(index: Int, ability: EnemyAbilityKind, amount: Int)
        case burn
        case pressure(amount: Int)
        case reflect(amount: Int)
    }

    public var tick: Int
    public var kind: Kind
    public var cultivatorHealth: Int
    public var cultivatorShield: Int
    public var enemyHealth: [Int]
    public var enemyShield: [Int]
    /// Burn stacks on each enemy. Optional so saves from before M10 still load.
    public var enemyBurn: [Int]?
    /// Burn stacks on the Cultivator, from Mirror Skin (GDD 14n). Optional so older saves load.
    public var cultivatorBurn: Int?
    /// The numbers this moment produced, in the order they happened.
    public var amounts: [BattleAmount]?
    /// How full each cooldown Item's cooldown is (0 to 1), by instance id.
    public var itemProgress: [Int: Double]?
    /// Every harmful Status on each enemy, by `StatusKind` raw value (GDD 14p). Stun counts
    /// tenths of a second left. Optional so older saves load.
    public var enemyStatuses: [[String: Int]]?
    /// Every harmful Status on the Cultivator. Stun counts the Items stunned right now.
    public var cultivatorStatuses: [String: Int]?
    /// Cultivator's Items stunned right now, by instance id.
    public var stunnedItems: [Int]?

    /// Stacks of `status` on an enemy, reading the M10 burn field for older saves.
    public func enemyStatus(_ status: StatusKind, _ index: Int) -> Int {
        if let all = enemyStatuses, index < all.count { return all[index][status.rawValue] ?? 0 }
        if status == .burn, let burn = enemyBurn, index < burn.count { return burn[index] }
        return 0
    }

    /// Stacks of `status` on the Cultivator.
    public func cultivatorStatus(_ status: StatusKind) -> Int {
        if let all = cultivatorStatuses { return all[status.rawValue] ?? 0 }
        return status == .burn ? cultivatorBurn ?? 0 : 0
    }
}

/// Statuses on one side of a battle (GDD 14p): the Cultivator, or one enemy.
struct Afflictions {
    /// Each source's stacks: the Item that applied it, or nil for an enemy.
    var burns: [(source: Int?, stacks: Int)] = []
    /// Poison stacks by source, with the hundredths of damage carried to the next second.
    var poisons: [(source: Int?, stacks: Int, carry: Int)] = []
    var chill = 0
    var weaken = 0
    /// The Item whose weaken has the most stacks on this enemy, credited with damage prevented.
    var weakenSource: Int?
    /// Ticks of stun left, and ticks it cannot be stunned again.
    var stunTicks = 0
    var stunImmuneTicks = 0

    var burnStacks: Int { burns.reduce(0) { $0 + $1.stacks } }
    var poisonStacks: Int { poisons.reduce(0) { $0 + $1.stacks } }

    /// Percent the cooldowns run slower.
    func slowPercent(_ rules: StatusBalance) -> Int { min(rules.chillMaxPercent, chill * rules.chillPercentPerStack) }
    /// Percent less damage dealt.
    func weakenPercent(_ rules: StatusBalance) -> Int { min(rules.weakenMaxPercent, weaken * rules.weakenPercentPerStack) }

    mutating func addPoison(_ stacks: Int, source: Int?) {
        if let i = poisons.firstIndex(where: { $0.source == source }) { poisons[i].stacks += stacks }
        else { poisons.append((source, stacks, 0)) }
    }

    /// Starts a stun unless already stunned or immune, so stuns never chain. Returns whether
    /// it took hold.
    mutating func stun(_ ticks: Int) -> Bool {
        guard stunTicks == 0, stunImmuneTicks == 0, ticks > 0 else { return false }
        stunTicks = ticks
        return true
    }

    /// One tick passes. Returns true while stunned.
    mutating func tickStun(immuneTicks: Int) -> Bool {
        if stunTicks > 0 {
            stunTicks -= 1
            if stunTicks == 0 { stunImmuneTicks = immuneTicks }
            return true
        }
        if stunImmuneTicks > 0 { stunImmuneTicks -= 1 }
        return false
    }

    func snapshot() -> [String: Int] {
        var all: [String: Int] = [:]
        if burnStacks > 0 { all[StatusKind.burn.rawValue] = burnStacks }
        if poisonStacks > 0 { all[StatusKind.poison.rawValue] = poisonStacks }
        if stunTicks > 0 { all[StatusKind.stun.rawValue] = stunTicks }
        if chill > 0 { all[StatusKind.chill.rawValue] = chill }
        if weaken > 0 { all[StatusKind.weaken.rawValue] = weaken }
        return all
    }
}

public struct EnemySnapshot: Codable, Hashable, Sendable {
    public var enemyID: String
    public var name: String
    public var maxHealth: Int
}

public struct BattleReport: Codable, Hashable, Sendable {
    public var outcome: BattleOutcome
    public var ticks: Int
    public var enemies: [EnemySnapshot]
    public var startHealth: Int
    public var maxHealth: Int
    public var endHealth: Int
    public var events: [BattleEvent]
    /// Keyed by Item instance id, or by an id in `sourceNames` for what is not an Item.
    public var contributions: [Int: Contribution]
    /// Item ids by instance id, so the debrief can name Items that were consumed.
    public var itemIDs: [Int: String]
    /// Names of the sources that are not Items: the Innate, Boons and Patterns. Their ids are never Item ids.
    public var sourceNames: [Int: String]?
    /// Consumable Items that fired and are removed after the battle.
    public var consumed: [Int]
    /// One sentence on what ended the fight.
    public var endNote: String
    public var damageTaken: Int
    /// How much of its cooldown each cooldown Item fills per tick (0 to 1), by instance id.
    /// Between events a cooldown fills at this rate, so playback can draw it smoothly.
    public var cooldownRates: [Int: Double]?
    /// Passive Items whose aura applies to at least one Item.
    public var activeAuras: [Int]?
    /// The Rival fought, with their Backpack, for the reveal after the battle (GDD 14z, M43).
    public var rival: RivalLoadout?

    public var seconds: Double { Double(ticks) * BattleSimulator.tickSeconds }

    /// What the debrief calls a source in `contributions`.
    public func sourceName(_ source: Int, content: ContentLibrary) -> String {
        itemIDs[source].flatMap(content.item)?.name ?? sourceNames?[source] ?? "Item"
    }
}

/// Deterministic, fixed-tick battle (GDD section 4). Same inputs always give the same report.
public enum BattleSimulator {
    public static let tickSeconds = 0.1
    /// The source of a burn a Rival put on the Cultivator: not an Item of the player's.
    static let rivalSource = -1
    /// The source of what the Cultivator's Innate does itself; no Item has this instance id.
    static let innateSource = 0
    /// The first source for a Boon's or Pattern's starting shield; later ones count down.
    static let firstShieldSource = -2
    static let ticksPerSecond = 10

    private struct EnemyState {
        var def: EnemyDefinition
        var maxHealth: Int
        var health: Int
        var shield = 0
        var damageScale: Double
        /// Each ability's progress in hundredths of a tick, so chill can slow it.
        var progress: [Int]
        var status = Afflictions()
        /// A Rival's Backpack, which acts in place of abilities (ADR 0012).
        var rival: RivalSide?
        var alive: Bool { health > 0 }
    }

    /// A Rival's Items as they stand in battle: the player's bookkeeping, for the other side.
    private struct RivalSide {
        var analysis: BuildAnalysis
        var modifiers: RunModifiers
        var items: [ResolvedItem]
        var progress: [Int]
        var firings: [Int]
        var usedCount: [String: Int] = [:]
        var lastEcho: [Int: Int] = [:]
    }


    public static func run(backpack: Backpack, content: ContentLibrary, pathID: String,
                           modifiers: RunModifiers, health: Int, enemyIDs: [String], round: Int,
                           strength: Double = 1, seed: UInt64 = 0, rival: RivalLoadout? = nil) -> BattleReport {
        let balance = content.balance
        let analysis = BuildAnalysis(backpack: backpack, content: content, pathID: pathID, modifiers: modifiers)
        let items = analysis.items
        let maxHealth = analysis.maxHealth
        var hp = min(max(1, health), maxHealth)
        let startHealth = hp
        var shields: [(source: Int?, amount: Int)] = []
        var contributions: [Int: Contribution] = [:]
        var sourceNames = [innateSource: modifiers.innateName ?? "Innate"]
        var events: [BattleEvent] = []
        // Mage Sect: cooldowns can start partly filled.
        var progress = items.map { item in Int(Double(item.cooldownTicks ?? 0) * item.headStartPercent) }
        /// How many times each limited effect has fired, by "instance:effect index" (GDD 14z, M40).
        var usedCount: [String: Int] = [:]
        var fired = Set<Int>()
        var damageTaken = 0
        var biggestEnemyHit = (name: "", amount: 0)
        var pressureDamageTaken = 0
        var reflectTaken = 0
        var poisonTaken = 0
        // Chance in a battle (Mirror Skin, enemy stuns, Innate chances on hit), seeded so the same battle always plays the
        // same way (GDD 14n, ADR 0004).
        var rng = SeededGenerator(seed: seed)
        let rules = balance.statusRules
        let stunImmuneTicks = Int((rules.stunImmuneSeconds / tickSeconds).rounded())
        /// Statuses on the Cultivator. Burns bounced by Mirror Skin keep the Item that applied
        /// them as their source; enemy Statuses have none. Stun is per Item, below.
        var cultivator = Afflictions()
        /// Stun on the Cultivator pauses one Item at a time (GDD 14p), by Item index.
        var itemStun = Array(repeating: Afflictions(), count: items.count)
        let pillChains = analysis.pillChains
        /// Tick of each Pill's last echo, so it echoes at most once per cooldown.
        var lastEcho: [Int: Int] = [:]
        /// How many times each Item has fired, for "every Nth firing" effects (GDD 14v).
        var firings = Array(repeating: 0, count: items.count)

        var enemies = enemyIDs.compactMap(content.enemy).map { def -> EnemyState in
            // `strength` scales a stronger than usual enemy, such as an Ancient Tomb's guardian.
            let scale = content.enemyScale(boss: def.boss ?? false, round: round)
            let maxHP = max(1, Int((def.health * scale.health * strength).rounded()))
            return EnemyState(def: def, maxHealth: maxHP, health: maxHP, damageScale: scale.damage * strength,
                              progress: Array(repeating: 0, count: def.abilities.count))
        }
        // A Rival fights alone after any enemies listed, at their own numbers (GDD 14z, M43).
        if let rival, let side = content.rivalSide(rival) {
            let items = side.analysis.items
            let health = side.analysis.maxHealth
            enemies.append(EnemyState(def: side.definition, maxHealth: health, health: health, damageScale: 1, progress: [],
                                      rival: RivalSide(analysis: side.analysis, modifiers: side.modifiers, items: items,
                                                       progress: items.map { Int(Double($0.cooldownTicks ?? 0) * $0.headStartPercent) },
                                                       firings: Array(repeating: 0, count: items.count))))
        }
        let snapshots = enemies.map { EnemySnapshot(enemyID: $0.def.id, name: $0.def.name, maxHealth: $0.maxHealth) }

        var tick = 0
        func shieldTotal() -> Int { shields.reduce(0) { $0 + $1.amount } }
        /// Numbers produced since the last event; the next event carries them.
        var pending: [BattleAmount] = []
        func note(_ enemy: Int?, _ kind: BattleAmount.Kind, _ amount: Int) {
            if amount > 0 { pending.append(BattleAmount(enemy: enemy, kind: kind, amount: amount)) }
        }
        func record(_ kind: BattleEvent.Kind) {
            var fill: [Int: Double] = [:]
            for (i, item) in items.enumerated() {
                if let ticks = item.cooldownTicks { fill[item.placed.id] = min(1, Double(progress[i]) / Double(ticks * 100)) }
            }
            var mine = cultivator.snapshot()
            let stunned = items.indices.filter { itemStun[$0].stunTicks > 0 }.map { items[$0].placed.id }
            if !stunned.isEmpty { mine[StatusKind.stun.rawValue] = stunned.count }
            events.append(BattleEvent(tick: tick, kind: kind, cultivatorHealth: hp, cultivatorShield: shieldTotal(),
                                      enemyHealth: enemies.map { max(0, $0.health) }, enemyShield: enemies.map(\.shield),
                                      enemyBurn: enemies.map(\.status.burnStacks),
                                      cultivatorBurn: cultivator.burnStacks == 0 ? nil : cultivator.burnStacks,
                                      amounts: pending, itemProgress: fill,
                                      enemyStatuses: enemies.map { $0.status.snapshot() },
                                      cultivatorStatuses: mine, stunnedItems: stunned.isEmpty ? nil : stunned))
            pending = []
        }
        func frontEnemy() -> Int? { enemies.firstIndex { $0.alive } }
        func allDead() -> Bool { !enemies.contains { $0.alive } }

        /// Damage from the Cultivator to an enemy, credited to `source`. Poison goes through
        /// shields as well as armor.
        func hitEnemy(_ index: Int, _ amount: Int, source: Int, ignoresArmor: Bool = false, kind: BattleAmount.Kind = .damage) {
            guard enemies[index].alive, amount > 0 else { return }
            var dmg = amount
            if !ignoresArmor, let armor = enemies[index].def.armor { dmg = max(1, dmg - armor) }
            let absorbed = kind == .poison ? 0 : min(enemies[index].shield, dmg)
            enemies[index].shield -= absorbed
            let dealt = min(enemies[index].health, dmg - absorbed)
            enemies[index].health -= dmg - absorbed
            contributions[source, default: .init()].damage += dealt + absorbed
            note(index, kind, dmg)
        }

        /// A burn from the Cultivator's Item. Against Mirror Skin it may bounce onto the
        /// Cultivator instead (GDD 14n).
        func burnEnemy(_ index: Int, _ stacks: Int, source: Int) {
            if let mirror = enemies[index].def.reflect, rng.int(below: 100) < mirror.burnPercent {
                cultivator.burns.append((source, stacks))
                // The bounce is its own event; the Item's firing stays separate.
                let held = pending
                pending = []
                note(nil, .reflect, stacks)
                record(.reflect(amount: stacks))
                pending = held
            } else {
                enemies[index].status.burns.append((source, stacks))
            }
        }

        /// Puts a Status from the Cultivator's Item on an enemy (GDD 14p).
        func afflictEnemy(_ index: Int, _ kind: EffectKind, _ amount: Int, source: Int) {
            guard enemies[index].alive, amount > 0 else { return }
            switch kind {
            case .poison: enemies[index].status.addPoison(amount, source: source)
            case .stun: _ = enemies[index].status.stun(amount)
            case .chill: enemies[index].status.chill += amount
            case .weaken:
                enemies[index].status.weaken += amount
                enemies[index].status.weakenSource = source
            default: break
            }
        }

        /// Puts any Status on an enemy, burn included.
        func applyStatus(_ index: Int, _ status: StatusKind, _ stacks: Int, source: Int) {
            guard enemies[index].alive, stacks > 0 else { return }
            if status == .burn { burnEnemy(index, stacks, source: source) }
            else if let kind = EffectKind(rawValue: status.rawValue) { afflictEnemy(index, kind, stacks, source: source) }
        }

        /// An Innate's chances on hit (GDD 14y), rolled on the battle's generator for each enemy
        /// an Item hits for damage. What they do is credited to the Item that hit.
        func rollHitStatuses(_ index: Int, _ item: ResolvedItem, source: Int) {
            for h in modifiers.hitStatuses where h.applies(to: item.definition) {
                guard enemies[index].alive else { return }
                if rng.int(below: 100) < h.chance { applyStatus(index, h.status, h.stacks, source: source) }
            }
        }

        /// Puts a Status from an enemy on the Cultivator. Stun pauses one seeded random Item
        /// that can be stunned, never the whole Backpack (GDD 14p).
        func afflictCultivator(_ kind: EnemyAbilityKind, _ amount: Int) {
            guard amount > 0 else { return }
            switch kind {
            case .poison: cultivator.addPoison(amount, source: nil)
            case .chill: cultivator.chill += amount
            case .weaken: cultivator.weaken += amount
            case .stun:
                // One Item at a time: a new stun waits until the last one wears off.
                guard !itemStun.contains(where: { $0.stunTicks > 0 }) else { return }
                let open = items.indices.filter {
                    items[$0].cooldownTicks != nil && itemStun[$0].stunTicks == 0 && itemStun[$0].stunImmuneTicks == 0
                }
                guard !open.isEmpty else { return }
                let pick = open[rng.int(below: open.count)]
                _ = itemStun[pick].stun(amount)
            default: break
            }
        }

        /// Damage after the attacker's weaken.
        func weakened(_ amount: Int, by status: Afflictions) -> Int {
            let percent = status.weakenPercent(rules)
            return percent == 0 ? amount : Int((Double(amount) * Double(100 - percent) / 100).rounded())
        }

        /// Damage to the Cultivator, absorbed by shields first.
        func hurtCultivator(_ amount: Int, bypassShield: Bool = false) {
            var remaining = amount
            if !bypassShield {
                while remaining > 0, !shields.isEmpty {
                    let take = min(shields[0].amount, remaining)
                    shields[0].amount -= take
                    remaining -= take
                    if let source = shields[0].source { contributions[source, default: .init()].prevented += take }
                    if shields[0].amount == 0 { shields.removeFirst() }
                }
            }
            hp -= remaining
            damageTaken += remaining
        }

        func healCultivator(_ amount: Int, source: Int) {
            let healed = min(amount, maxHealth - hp)
            note(nil, .heal, healed)
            hp += healed
            contributions[source, default: .init()].healing += healed
        }

        /// `scale` multiplies every effect amount (Alchemy chain echoes fire weaker).
        /// `credit` is the Item the debrief credits with what this firing does: an Item fired
        /// by another (Echo Scroll) credits the one that fired it.
        /// `startOnly` fires only the effects marked to fire at battle start (GDD 14z, M40); it
        /// does not count as one of the Item's firings. Every other firing skips those effects.
        func fire(_ index: Int, allowTrigger: Bool, scale: Double = 1, credit: Int? = nil, startOnly: Bool = false) {
            let item = items[index]
            let source = credit ?? item.placed.id
            fired.insert(item.placed.id)
            if !startOnly { firings[index] += 1 }
            /// Whether this firing's damage has hit an enemy yet, for "on hit" effects.
            var hit = false
            for (e, original) in item.effects.enumerated() {
                var effect = original
                if effect.atBattleStart != startOnly { continue }
                if let every = effect.every, firings[index] % every != 0 { continue }
                switch effect.condition {
                case .onHit?: if !hit { continue }
                case .belowHalf?: if hp * 2 >= maxHealth { continue }
                case nil: break
                }
                if scale != 1 { effect.amount = Int((Double(effect.amount) * scale).rounded()) }
                if let limit = effect.limit {
                    let key = "\(item.placed.id):\(e)"
                    if usedCount[key, default: 0] >= limit { continue }
                    usedCount[key, default: 0] += 1
                }
                switch effect.kind {
                case .damage:
                    if let target = frontEnemy(), effect.amount > 0 {
                        hitEnemy(target, weakened(effect.amount, by: cultivator), source: source)
                        rollHitStatuses(target, item, source: source)
                        hit = true
                    }
                case .damageAll:
                    for target in enemies.indices where enemies[target].alive && effect.amount > 0 {
                        hitEnemy(target, weakened(effect.amount, by: cultivator), source: source)
                        rollHitStatuses(target, item, source: source)
                        hit = true
                    }
                case .poison, .stun, .chill, .weaken:
                    if let target = frontEnemy() { afflictEnemy(target, effect.kind, effect.amount, source: source) }
                case .heal:
                    healCultivator(effect.amount, source: source)
                case .shield:
                    shields.append((source, effect.amount))
                    note(nil, .shield, effect.amount)
                case .burn:
                    if let target = frontEnemy(), effect.amount > 0 {
                        burnEnemy(target, effect.amount, source: source)
                    }
                case .triggerAdjacent:
                    guard allowTrigger, let tag = effect.tag else { continue }
                    for other in analysis.reach[item.placed.id] ?? [] {
                        guard let j = items.firstIndex(where: { $0.placed.id == other }),
                              items[j].trigger == .cooldown, items[j].definition.has(tag) else { continue }
                        progress[j] = 0
                        fire(j, allowTrigger: false, credit: source)
                    }
                }
            }
            record(.itemFired(instanceID: item.placed.id))
            // Alchemy chain reaction: every cooldown Pill connected to this one echoes at reduced
            // power, at most once per its own cooldown. An echo keeps the Pill's cooldown running
            // and starts no chain of its own.
            if allowTrigger, let chain = pillChains[index] {
                for j in chain {
                    guard hp > 0, !allDead() else { break }
                    guard let ticks = items[j].cooldownTicks else { continue }
                    let spacing = Double(ticks) * 100 / (100 + items[j].speedPercent)
                    if let last = lastEcho[j], Double(tick - last) < spacing { continue }
                    lastEcho[j] = tick
                    fire(j, allowTrigger: false, scale: balance.chainEchoPercent / 100)
                }
            }
        }

        /// A Rival's Item fires (ADR 0012): the player's `fire`, aimed the other way. Damage and
        /// Statuses land on the Cultivator; shields and heals on the Rival. Nothing is credited
        /// to the player's Items, except damage their weaken prevents.
        func rivalFire(_ e: Int, _ index: Int, allowTrigger: Bool, scale: Double = 1, startOnly: Bool = false) {
            guard var side = enemies[e].rival else { return }
            let item = side.items[index]
            if !startOnly { side.firings[index] += 1 }
            enemies[e].rival = side
            var hit = false
            var shown: (EnemyAbilityKind, Int)?
            for (n, original) in item.effects.enumerated() {
                guard enemies[e].alive, hp > 0 else { break }
                var effect = original
                if effect.atBattleStart != startOnly { continue }
                if let every = effect.every, side.firings[index] % every != 0 { continue }
                switch effect.condition {
                case .onHit?: if !hit { continue }
                case .belowHalf?: if enemies[e].health * 2 >= enemies[e].maxHealth { continue }
                case nil: break
                }
                if scale != 1 { effect.amount = Int((Double(effect.amount) * scale).rounded()) }
                if let limit = effect.limit {
                    let key = "\(item.placed.id):\(n)"
                    if (enemies[e].rival?.usedCount[key] ?? 0) >= limit { continue }
                    enemies[e].rival?.usedCount[key, default: 0] += 1
                }
                switch effect.kind {
                case .damage, .damageAll:
                    guard effect.amount > 0 else { continue }
                    let dmg = weakened(effect.amount, by: enemies[e].status)
                    if let source = enemies[e].status.weakenSource, effect.amount > dmg {
                        contributions[source, default: .init()].prevented += effect.amount - dmg
                    }
                    hurtCultivator(dmg)
                    note(nil, .damage, dmg)
                    if dmg > biggestEnemyHit.amount { biggestEnemyHit = (enemies[e].def.name, dmg) }
                    for h in side.modifiers.hitStatuses where h.applies(to: item.definition) {
                        if rng.int(below: 100) < h.chance { rivalAfflict(h.status, h.stacks) }
                    }
                    hit = true
                    if shown == nil { shown = (.attack, dmg) }
                case .heal:
                    let healed = min(effect.amount, enemies[e].maxHealth - enemies[e].health)
                    enemies[e].health += healed
                    note(e, .heal, healed)
                    if shown == nil { shown = (.heal, effect.amount) }
                case .shield:
                    enemies[e].shield += effect.amount
                    note(e, .shield, effect.amount)
                    if shown == nil { shown = (.shield, effect.amount) }
                case .burn, .poison, .stun, .chill, .weaken:
                    guard let status = StatusKind(rawValue: effect.kind.rawValue) else { continue }
                    rivalAfflict(status, effect.amount)
                    if shown == nil { shown = (status == .burn ? .attack : EnemyAbilityKind(rawValue: status.rawValue) ?? .attack, effect.amount) }
                case .triggerAdjacent:
                    guard allowTrigger, let tag = effect.tag else { continue }
                    for other in side.analysis.reach[item.placed.id] ?? [] {
                        guard let j = side.items.firstIndex(where: { $0.placed.id == other }),
                              side.items[j].trigger == .cooldown, side.items[j].definition.has(tag) else { continue }
                        enemies[e].rival?.progress[j] = 0
                        rivalFire(e, j, allowTrigger: false)
                    }
                }
            }
            if let (kind, amount) = shown { record(.enemyActed(index: e, ability: kind, amount: amount)) }
            // The Rival's Alchemy chain echoes, as the player's do.
            if allowTrigger, let chain = side.analysis.pillChains[index] {
                for j in chain {
                    guard hp > 0, enemies[e].alive, let ticks = side.items[j].cooldownTicks else { continue }
                    let spacing = Double(ticks) * 100 / (100 + side.items[j].speedPercent)
                    if let last = enemies[e].rival?.lastEcho[j], Double(tick - last) < spacing { continue }
                    enemies[e].rival?.lastEcho[j] = tick
                    rivalFire(e, j, allowTrigger: false, scale: balance.chainEchoPercent / 100)
                }
            }
        }

        /// A Status from a Rival's Item on the Cultivator.
        func rivalAfflict(_ status: StatusKind, _ stacks: Int) {
            guard stacks > 0 else { return }
            if status == .burn { cultivator.burns.append((Self.rivalSource, stacks)) }
            else if let kind = EnemyAbilityKind(rawValue: status.rawValue) { afflictCultivator(kind, stacks) }
        }

        // Battle start.
        var uncredited = analysis.startShield
        for (i, shield) in analysis.startShields.enumerated() {
            let amount = min(shield.amount, uncredited)
            guard amount > 0 else { continue }
            let source = shield.isInnate ? innateSource : firstShieldSource - i
            sourceNames[source] = shield.name
            shields.append((source, amount))
            uncredited -= amount
        }
        if uncredited > 0 { shields.append((nil, uncredited)) }
        // An Innate's opening Statuses (GDD 14y), credited to the Innate itself.
        if let front = frontEnemy() {
            for status in StatusKind.allCases {
                if let stacks = modifiers.openingStatuses[status] { applyStatus(front, status, stacks, source: innateSource) }
            }
        }
        for (i, item) in items.enumerated() {
            if item.trigger == .battleStart && !fired.contains(item.placed.id) {
                fire(i, allowTrigger: true)
            } else if item.trigger == .cooldown && item.effects.contains(where: \.atBattleStart) {
                // A cooldown Item's battle-start effects (GDD 14z, M40). Starts no chain.
                fire(i, allowTrigger: false, startOnly: true)
            }
        }
        // The Rival's battle start: their start shield, their Innate's opening Statuses on the
        // Cultivator, then their battle-start Items (ADR 0012).
        for e in enemies.indices {
            guard let side = enemies[e].rival else { continue }
            if side.analysis.startShield > 0 { enemies[e].shield += side.analysis.startShield }
            for status in StatusKind.allCases {
                if let stacks = side.modifiers.openingStatuses[status] { rivalAfflict(status, stacks) }
            }
            for (i, item) in side.items.enumerated() {
                if item.trigger == .battleStart { rivalFire(e, i, allowTrigger: true) }
                else if item.trigger == .cooldown && item.effects.contains(where: \.atBattleStart) {
                    rivalFire(e, i, allowTrigger: false, startOnly: true)
                }
            }
        }
        record(.burn) // initial snapshot

        let maxTicks = balance.maxBattleSeconds * ticksPerSecond
        var endNote = ""
        while hp > 0 && !allDead() && tick < maxTicks {
            tick += 1

            // Items fire in reading order. A stunned Item waits; chill slows them all.
            let slow = cultivator.slowPercent(rules)
            for i in items.indices {
                guard let ticks = items[i].cooldownTicks, hp > 0, !allDead() else { continue }
                if itemStun[i].tickStun(immuneTicks: stunImmuneTicks) { continue }
                progress[i] += (100 + Int(items[i].speedPercent.rounded())) * (100 - slow) / 100
                if progress[i] >= ticks * 100 {
                    progress[i] -= ticks * 100
                    fire(i, allowTrigger: true)
                }
            }

            // Enemies act in order.
            for e in enemies.indices where enemies[e].alive && hp > 0 {
                if enemies[e].status.tickStun(immuneTicks: stunImmuneTicks) { continue }
                let slow = enemies[e].status.slowPercent(rules)
                if let side = enemies[e].rival {
                    for i in side.items.indices {
                        guard hp > 0, enemies[e].alive, let ticks = side.items[i].cooldownTicks else { continue }
                        enemies[e].rival!.progress[i] += (100 + Int(side.items[i].speedPercent.rounded())) * (100 - slow) / 100
                        if enemies[e].rival!.progress[i] >= ticks * 100 {
                            enemies[e].rival!.progress[i] -= ticks * 100
                            rivalFire(e, i, allowTrigger: true)
                        }
                    }
                    continue
                }
                for a in enemies[e].def.abilities.indices {
                    let ability = enemies[e].def.abilities[a]
                    let ticks = max(1, Int((ability.cooldown / tickSeconds).rounded()))
                    enemies[e].progress[a] += 100 - slow
                    guard enemies[e].progress[a] >= ticks * 100 else { continue }
                    enemies[e].progress[a] -= ticks * 100
                    let seconds = Double(tick) * tickSeconds
                    let enrage = 1 + (enemies[e].def.enragePercentPerSecond ?? 0) * seconds / 100
                    switch ability.kind {
                    case .attack:
                        let full = Int((ability.amount * enemies[e].damageScale * enrage).rounded())
                        let dmg = weakened(full, by: enemies[e].status)
                        if let source = enemies[e].status.weakenSource, full > dmg {
                            contributions[source, default: .init()].prevented += full - dmg
                        }
                        hurtCultivator(dmg)
                        note(nil, .damage, dmg)
                        if dmg > biggestEnemyHit.amount { biggestEnemyHit = (enemies[e].def.name, dmg) }
                        if let selfDamage = ability.selfDamage {
                            enemies[e].health -= Int(selfDamage.rounded())
                            note(e, .damage, Int(selfDamage.rounded()))
                        }
                        record(.enemyActed(index: e, ability: .attack, amount: dmg))
                    case .heal:
                        let amount = Int((ability.amount * enemies[e].damageScale).rounded())
                        let healed = min(amount, enemies[e].maxHealth - enemies[e].health)
                        enemies[e].health += healed
                        note(e, .heal, healed)
                        record(.enemyActed(index: e, ability: .heal, amount: amount))
                    case .shield:
                        let amount = Int((ability.amount * enemies[e].damageScale).rounded())
                        enemies[e].shield += amount
                        note(e, .shield, amount)
                        record(.enemyActed(index: e, ability: .shield, amount: amount))
                    case .poison:
                        // Poison is damage, so it grows with the Round like an attack.
                        let stacks = max(1, Int((ability.amount * enemies[e].damageScale).rounded()))
                        afflictCultivator(.poison, stacks)
                        record(.enemyActed(index: e, ability: .poison, amount: stacks))
                    case .stun, .chill, .weaken:
                        let amount = Int(ability.amount.rounded())
                        afflictCultivator(ability.kind, amount)
                        record(.enemyActed(index: e, ability: ability.kind, amount: amount))
                    }
                    if hp <= 0 { break }
                }
            }

            // Once per second: burns, poison, fading chill and weaken, and Tribulation Pressure.
            if tick % ticksPerSecond == 0 {
                var burned = false
                for e in enemies.indices where enemies[e].alive {
                    for b in enemies[e].status.burns.indices {
                        let burn = enemies[e].status.burns[b]
                        hitEnemy(e, burn.stacks, source: burn.source ?? 0, ignoresArmor: true, kind: .burn)
                        enemies[e].status.burns[b].stacks -= 1
                        burned = true
                    }
                    enemies[e].status.burns.removeAll { $0.stacks <= 0 }
                    for p in enemies[e].status.poisons.indices {
                        let total = enemies[e].status.poisons[p].carry + enemies[e].status.poisons[p].stacks * rules.poisonPercent
                        enemies[e].status.poisons[p].carry = total % 100
                        hitEnemy(e, total / 100, source: enemies[e].status.poisons[p].source ?? 0, ignoresArmor: true, kind: .poison)
                        burned = true
                    }
                    if enemies[e].status.chill > 0 { enemies[e].status.chill -= 1; burned = true }
                    if enemies[e].status.weaken > 0 { enemies[e].status.weaken -= 1; burned = true }
                    if enemies[e].status.weaken == 0 { enemies[e].status.weakenSource = nil }
                }
                // A bounced burn works the same on the Cultivator: shields absorb it.
                for b in cultivator.burns.indices where hp > 0 {
                    hurtCultivator(cultivator.burns[b].stacks)
                    if cultivator.burns[b].source != Self.rivalSource { reflectTaken += cultivator.burns[b].stacks }
                    note(nil, .burn, cultivator.burns[b].stacks)
                    cultivator.burns[b].stacks -= 1
                    burned = true
                }
                cultivator.burns.removeAll { $0.stacks <= 0 }
                // Enemy poison on the Cultivator goes through shields, as the player's does.
                for p in cultivator.poisons.indices where hp > 0 {
                    let total = cultivator.poisons[p].carry + cultivator.poisons[p].stacks * rules.poisonPercent
                    cultivator.poisons[p].carry = total % 100
                    hurtCultivator(total / 100, bypassShield: true)
                    poisonTaken += total / 100
                    note(nil, .poison, total / 100)
                    burned = true
                }
                if cultivator.chill > 0 { cultivator.chill -= 1; burned = true }
                if cultivator.weaken > 0 { cultivator.weaken -= 1; burned = true }
                if burned { record(.burn) }

                let second = tick / ticksPerSecond
                if content.isUnderPressure(atSeconds: Double(second)) {
                    let amount = Int((Double(second - balance.pressureStartSeconds) * balance.pressureDamagePerSecond).rounded())
                    hurtCultivator(amount, bypassShield: true)
                    pressureDamageTaken += amount
                    note(nil, .pressure, amount)
                    for e in enemies.indices where enemies[e].alive {
                        enemies[e].health -= amount
                        note(e, .pressure, amount)
                    }
                    record(.pressure(amount: amount))
                }
            }
        }

        // Items fire before enemies each tick, so if both fall the Cultivator wins with 1 health.
        let outcome: BattleOutcome = allDead() ? .victory : .defeat
        if outcome == .victory && hp <= 0 { hp = 1 }

        let seconds = Format.fixed(Double(tick) * tickSeconds, digits: 1)
        if outcome == .victory {
            // Ties go to the lower instance id: Dictionary order is not stable between runs.
            let best = contributions.filter { $0.value.damage > 0 }.max { a, b in (a.value.damage, b.key) < (b.value.damage, a.key) }
            let bestName = best.flatMap { b in
                items.first { $0.placed.id == b.key }?.definition.name ?? sourceNames[b.key]
            } ?? "your Backpack"
            endNote = "Won in \(seconds)s. \(bestName) dealt the most damage."
        } else if tick >= maxTicks {
            endNote = "The fight ran out of time after \(seconds)s."
        } else if pressureDamageTaken > damageTaken / 2 {
            endNote = "Tribulation Pressure finished you after \(seconds)s. You need more damage to end fights sooner."
        } else if reflectTaken > damageTaken / 3 {
            endNote = "Your own burn, bounced back by Mirror Skin, finished you. Lean on direct damage, not burn."
        } else if poisonTaken > damageTaken / 3 {
            endNote = "Poison wore you down over \(seconds)s. Heal, or end fights sooner."
        } else {
            endNote = "Defeated after \(seconds)s. \(biggestEnemyHit.name) hit hardest (\(biggestEnemyHit.amount))."
        }

        let consumed = items.filter { ($0.definition.consumable ?? false) && fired.contains($0.placed.id) }.map(\.placed.id)
        return BattleReport(
            outcome: outcome, ticks: tick, enemies: snapshots, startHealth: startHealth, maxHealth: maxHealth,
            endHealth: max(0, hp), events: events, contributions: contributions,
            itemIDs: Dictionary(uniqueKeysWithValues: items.map { ($0.placed.id, $0.definition.id) }),
            sourceNames: sourceNames, consumed: consumed, endNote: endNote, damageTaken: damageTaken,
            cooldownRates: Dictionary(uniqueKeysWithValues: items.compactMap { item in
                item.cooldownTicks.map { (item.placed.id, (100 + Double(Int(item.speedPercent.rounded()))) / Double($0 * 100)) }
            }),
            activeAuras: items.filter { $0.trigger == .passive && !(analysis.auraTargets[$0.placed.id] ?? []).isEmpty }.map(\.placed.id),
            rival: rival)
    }
}
