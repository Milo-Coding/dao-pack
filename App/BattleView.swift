import GameCore
import SwiftUI

/// Plays back a finished BattleReport at 1x, 2x or 4x, then shows the debrief (GDD section 4).
struct BattleView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let report: BattleReport
    let backpack: Backpack

    @Environment(\.scenePhase) private var scenePhase
    @State private var tick: Double
    /// The fight stops while the app is in the background and waits for Resume (GDD 14o).
    @State private var paused: Bool
    @State private var speed: Double = 1
    @State private var lastEventIndex = -1
    /// The final Poses (slain, victory) stay up a moment before the debrief.
    @State private var showDebrief = false

    init(run: Run, report: BattleReport, backpack: Backpack, startTick: Double = 0) {
        self.run = run
        self.report = report
        self.backpack = backpack
        _tick = State(initialValue: startTick)
        // A fight resumed after the app was closed starts paused.
        _paused = State(initialValue: startTick > 0)
    }

    private var finished: Bool { tick >= Double(report.ticks) }

    var body: some View {
        VStack(spacing: 12) {
            if finished && showDebrief {
                DebriefView(run: run, report: report)
            } else {
                // The arena takes most of the screen; the Backpack shrinks to a strip that still
                // shows which Item fired (GDD 14p, M21).
                arena
                    .frame(maxHeight: .infinity)
                    .layoutPriority(1)
                BackpackView(backpack: backpack, content: run.content, effects: itemEffects,
                             cooldownFill: cooldownFill, glowing: Set(report.activeAuras ?? []))
                    .frame(height: 140)
                    .padding(.horizontal, 70)
                controls
            }
        }
        .padding()
        .overlay { if paused && !finished { pausedOverlay } }
        .task(id: report.ticks) { await play() }
        .onChange(of: scenePhase) { _, phase in
            guard phase != .active, !finished else { return }
            paused = true
            model.pauseBattle(at: tick)
        }
    }

    private var pausedOverlay: some View {
        VStack(spacing: 14) {
            Text("Paused").font(.largeTitle.bold())
            Text("The fight stopped at \(String(format: "%.1fs", tick * BattleSimulator.tickSeconds)).")
                .foregroundStyle(.secondary)
            Button("Resume") { paused = false; Haptics.light() }
                .buttonStyle(PrimaryButtonStyle())
                .frame(width: 200)
        }
        .padding(28)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.55).ignoresSafeArea())
    }

    // MARK: Playback

    private var currentIndex: Int {
        report.events.lastIndex { Double($0.tick) <= tick } ?? 0
    }

    private var snapshot: BattleEvent? { report.events.isEmpty ? nil : report.events[currentIndex] }

    /// Ticks a floating number or effect sprite stays up. Game ticks, so it follows the speed.
    private let numberLife = 8.0
    private let effectLife = 3.0

    private func events(within life: Double) -> [(index: Int, event: BattleEvent)] {
        report.events.enumerated().filter { Double($0.element.tick) <= tick && Double($0.element.tick) > tick - life }
            .map { ($0.offset, $0.element) }
    }

    /// The effect sprite to play over each Item that just fired, from its first effect.
    private var itemEffects: [Int: String] {
        var out: [Int: String] = [:]
        for (_, e) in events(within: effectLife) {
            if case .itemFired(let id) = e.kind, let kind = report.itemIDs[id].flatMap(run.content.item)?.effects.first?.kind {
                out[id] = SpriteSheet.effectSpriteID(kind)
            }
        }
        // A stunned Item shows stars until it recovers (GDD 14p).
        for id in snapshot?.stunnedItems ?? [] { out[id] = SpriteSheet.effectSpriteID(.stun) }
        return out
    }

    /// Each cooldown fills at a steady rate between events, so it is drawn from the last one.
    private var cooldownFill: [Int: Double] {
        guard let s = snapshot, let progress = s.itemProgress, let rates = report.cooldownRates else { return [:] }
        let since = tick - Double(s.tick)
        return Dictionary(uniqueKeysWithValues: progress.map { id, fill in (id, min(1, fill + since * (rates[id] ?? 0))) })
    }

    /// Recent numbers for one target (nil is the Cultivator), newest last.
    private func floatingNumbers(enemy: Int?) -> [FloatingNumber] {
        var out: [FloatingNumber] = []
        for (i, e) in events(within: numberLife) {
            for (j, amount) in (e.amounts ?? []).enumerated() where amount.enemy == enemy {
                out.append(FloatingNumber(id: "\(i)-\(j)", amount: amount, age: (tick - Double(e.tick)) / numberLife,
                                          big: amount.kind == .damage && amount.amount >= bigHit))
            }
        }
        return Array(out.suffix(4))
    }

    /// About twice the battle's median hit (tune): bigger hits get bigger numbers.
    private var bigHit: Int {
        let hits = report.events.flatMap { $0.amounts ?? [] }.filter { $0.kind == .damage }.map(\.amount).sorted()
        guard !hits.isEmpty else { return .max }
        return max(2, hits[hits.count / 2] * 2)
    }

    /// The effect sprite over a target for an enemy's action: its attack lands on the
    /// Cultivator, its heal or shield on itself.
    private func actionEffect(onEnemy target: Int?) -> String? {
        for (_, e) in events(within: effectLife).reversed() {
            guard case .enemyActed(let i, let ability, _) = e.kind else { continue }
            switch ability {
            case .attack where target == nil: return SpriteSheet.effectSpriteID(.damage)
            case .heal where target == i: return SpriteSheet.effectSpriteID(.heal)
            case .shield where target == i: return SpriteSheet.effectSpriteID(.shield)
            case .poison where target == nil: return SpriteSheet.effectSpriteID(.poison)
            case .stun where target == nil: return SpriteSheet.effectSpriteID(.stun)
            case .chill where target == nil: return SpriteSheet.effectSpriteID(.chill)
            case .weaken where target == nil: return SpriteSheet.effectSpriteID(.weaken)
            default: continue
            }
        }
        return nil
    }

    private func play() async {
        let frame = 1.0 / 30
        while !finished {
            try? await Task.sleep(nanoseconds: UInt64(frame * 1_000_000_000))
            if paused { continue }
            let before = snapshot?.cultivatorHealth ?? 0
            let from = tick
            tick = min(Double(report.ticks), tick + speed * frame / BattleSimulator.tickSeconds)
            if let s = snapshot, before - s.cultivatorHealth >= 12 { Haptics.heavy() }
            playSounds(from: from, to: tick)
        }
        Haptics.success()
        model.battleEnded()
        Sound.shared.play(report.outcome == .victory ? .victory : .defeat)
        if !showDebrief {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            showDebrief = true
        }
    }

    /// Hit and hurt sounds for the events just played. A Skip jumps too far to bother.
    private func playSounds(from: Double, to: Double) {
        guard to - from < 30 else { return }
        for event in report.events where Double(event.tick) > from && Double(event.tick) <= to {
            switch event.kind {
            case .itemFired: Sound.shared.play(.hit, minimumGap: 0.07)
            case .enemyActed(_, .attack, _), .pressure, .reflect: Sound.shared.play(.hurt, minimumGap: 0.1)
            default: break
            }
        }
    }

    // MARK: Views

    private var arena: some View {
        let s = snapshot
        return VStack(spacing: 6) {
            HStack {
                Text(String(format: "%.1fs", tick * BattleSimulator.tickSeconds)).font(.caption.monospacedDigit())
                Spacer()
                if run.content.isUnderPressure(atSeconds: tick * BattleSimulator.tickSeconds) {
                    Text("Tribulation Pressure!").font(.caption.bold()).foregroundStyle(.purple)
                }
            }
            GeometryReader { geo in
                let layout = layout(geo.size), now = layout.moment(at: tick)
                let pixel = max(geo.size.width / CGFloat(SceneDefinition.width), geo.size.height / CGFloat(SceneDefinition.height))
                ZStack {
                    if let scene = model.scene {
                        SceneImage(scene: scene)
                            .overlay(Theme.background.opacity(SceneBackdrop.tint))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        RoundedRectangle(cornerRadius: 14).fill(Theme.panel.opacity(0.5))
                    }
                    GroundShadows(places: [now.cultivator] + now.enemies, pixel: pixel)
                    // Nearer ones cover those behind, and everyone covers the fallen.
                    cultivator(s, now.cultivator).zIndex(now.cultivator.footY)
                    ForEach(report.enemies.indices, id: \.self) { i in
                        enemy(i, s, now.enemies[i])
                            .zIndex(isAlive(i, s) ? now.enemies[i].footY : now.enemies[i].footY / 1000)
                    }
                    Group {
                        cultivatorLabel(s, now.cultivator)
                        ForEach(report.enemies.indices, id: \.self) { i in enemyLabel(i, s, now.enemies[i]) }
                    }
                    .zIndex(10_000)
                    ForEach(motionShots(now)) { MotionView(shot: $0, size: max(30, now.cultivator.art * 0.42)) }.zIndex(20_000)
                    Group {
                        numbers(nil, now.cultivator)
                        ForEach(report.enemies.indices, id: \.self) { i in numbers(i, now.enemies[i]) }
                    }
                    .zIndex(30_000)
                }
            }
            Text(logLine).font(.caption).foregroundStyle(.secondary).frame(height: 16)
        }
    }

    /// GameCore places everyone; this view only draws them there (GDD 14ag).
    private func layout(_ size: CGSize) -> ArenaLayout {
        let sheets = PixelArt.sheets?.characters ?? [:]
        return ArenaLayout(
            width: size.width, height: size.height,
            cultivator: .init(name: run.cultivator?.name ?? "Cultivator", sheet: sheets[model.cultivatorSprite(run: run)]),
            enemies: report.enemies.map { .init(name: $0.name, sheet: sheets[enemySprite($0.enemyID)], enemy: run.content.enemy($0.enemyID)) },
            deaths: ArenaLayout.deaths(in: report))
    }

    private func isAlive(_ i: Int, _ s: BattleEvent?) -> Bool { (s?.enemyHealth[safe: i] ?? 1) > 0 }

    private func numbers(_ enemy: Int?, _ place: ArenaLayout.Place) -> some View {
        FloatingNumbersView(numbers: floatingNumbers(enemy: enemy)).position(x: place.middleX, y: place.middleY)
    }

    /// Game ticks a Motion takes to play out, so it follows the speed.
    private let motionLife = 7.0

    /// The Motions playing right now: one for each Item that fired in the last few ticks, the
    /// newest few, each landing on the enemy in front, or on the Cultivator for an Item that
    /// only heals or shields (GDD 14p).
    private func motionShots(_ now: ArenaLayout.Moment) -> [MotionShot] {
        let offensive: Set<EffectKind> = [.damage, .damageAll, .burn, .poison, .stun, .chill, .weaken]
        var shots: [MotionShot] = []
        for (index, e) in report.events.enumerated() where Double(e.tick) <= tick && Double(e.tick) > tick - motionLife {
            guard case .itemFired(let id) = e.kind, let def = report.itemIDs[id].flatMap(run.content.item) else { continue }
            let hits = def.effects.first { offensive.contains($0.kind) }
            let target: CGPoint
            if hits != nil {
                let before = index > 0 ? report.events[index - 1] : e
                let front = report.enemies.indices.first { (before.enemyHealth[safe: $0] ?? 1) > 0 } ?? 0
                target = now.enemies[safe: front]?.middle ?? now.cultivator.middle
            } else {
                target = now.cultivator.middle
            }
            let impact = SpriteSheet.effectSpriteID((hits ?? def.effects.first)?.kind ?? .damage)
            shots.append(MotionShot(id: "\(index)", itemID: def.id, motion: def.resolvedMotion, element: def.element,
                                    impact: impact, progress: min(1, (tick - Double(e.tick)) / motionLife),
                                    origin: now.cultivator.middle, target: target))
        }
        return Array(shots.suffix(4))
    }

    /// Events in the last few ticks, for hit and attack animations.
    private var recent: [BattleEvent] {
        report.events.filter { Double($0.tick) <= tick && Double($0.tick) > tick - 2 }
    }

    private var cultivatorHit: Bool {
        recent.contains {
            if case .enemyActed(_, .attack, _) = $0.kind { return true }
            if case .pressure = $0.kind { return true }
            if case .reflect = $0.kind { return true }
            return false
        }
    }

    /// Items that fired in the last few ticks.
    private var recentlyFired: [ItemDefinition] {
        recent.compactMap { e in
            if case .itemFired(let id) = e.kind { return report.itemIDs[id].flatMap(run.content.item) } else { return nil }
        }
    }

    private var cultivatorStruck: Bool {
        recentlyFired.contains { $0.effects.contains { [.damage, .damageAll, .burn, .poison, .stun, .chill, .weaken].contains($0.kind) } }
    }

    /// The Cultivator's Pose: attack when an Item fires a damaging effect, cast for any other.
    private var cultivatorAction: Pose? {
        if cultivatorStruck { return .attack }
        return recentlyFired.isEmpty ? nil : .cast
    }

    private var enemiesBeaten: Bool {
        guard let s = snapshot else { return false }
        return s.enemyHealth.allSatisfy { $0 <= 0 }
    }

    /// Enemies can put Statuses on the Cultivator from M20 (GDD 14p), and Mirror Skin bounces burn
    /// back (GDD 14n).
    private func afflictions(_ s: BattleEvent?) -> [(StatusKind, Int)] {
        StatusKind.allCases.map { ($0, s?.cultivatorStatus($0) ?? 0) }.filter { $0.1 > 0 }
    }

    private func statuses(_ i: Int, _ s: BattleEvent?) -> [(StatusKind, Int)] {
        StatusKind.allCases.map { ($0, s?.enemyStatus($0, i) ?? 0) }.filter { $0.1 > 0 }
    }

    private func cultivator(_ s: BattleEvent?, _ place: ArenaLayout.Place) -> some View {
        let hp = s?.cultivatorHealth ?? report.startHealth
        let spriteID = model.cultivatorSprite(run: run)
        let hasPoses = PixelArt.hasCharacter(spriteID)
        let afflictions = afflictions(s)
        let pose = Pose.showing(slain: hp <= 0, victory: enemiesBeaten, hit: cultivatorHit,
                                acting: cultivatorAction, afflicted: !afflictions.isEmpty)
        return Group {
            if hasPoses {
                PixelSprite(character: spriteID, pose: pose)
            } else {
                Image(systemName: "figure.martial.arts").resizable().scaledToFit().foregroundStyle(.orange)
            }
        }
        .frame(width: place.art, height: place.art)
        .overlay { if pose == .afflicted, let top = afflictions.first { PixelSprite(id: "status_\(top.0.rawValue)") } }
        .colorMultiply(!hasPoses && cultivatorHit ? Color(red: 1, green: 0.5, blue: 0.5) : .white)
        .offset(x: pose == .attack ? 6 : 0, y: pose == .slain ? place.fall : 0)
        .rotationEffect(.degrees(!hasPoses && hp <= 0 ? -80 : 0))
        .animation(.easeOut(duration: 0.08), value: pose)
        .overlay { if let fx = actionEffect(onEnemy: nil) { PixelSprite(id: fx).frame(width: 48, height: 48).opacity(0.9) } }
        .position(x: place.x, y: place.y)
    }

    @ViewBuilder
    private func cultivatorLabel(_ s: BattleEvent?, _ place: ArenaLayout.Place) -> some View {
        let hp = max(0, s?.cultivatorHealth ?? report.startHealth)
        ArenaLabel(name: run.cultivator?.name ?? "Cultivator", value: hp, text: "\(hp)/\(report.maxHealth)", max: report.maxHealth,
                   shield: s?.cultivatorShield ?? 0, color: .red, place: place)
        let shield = s?.cultivatorShield ?? 0
        badges(afflictions(s).map { ($0.0.rawValue, $0.1) } + (shield > 0 ? [("shield", shield)] : []), place)
    }

    private func enemySprite(_ id: String) -> String {
        // An Ascendant Boss borrows the sprite of the Boss it grew from (GDD 14p); a Rival is
        // drawn as their Cultivator, and a Sect Disciple in their Sect's look (GDD 14z).
        run.content.opponentSprite(id)
    }

    private func enemy(_ i: Int, _ s: BattleEvent?, _ place: ArenaLayout.Place) -> some View {
        let alive = isAlive(i, s)
        let front = report.enemies.indices.first { isAlive($0, s) } == i
        let hit = front && cultivatorStruck
        let action: Pose? = recent.reversed().lazy.compactMap { e -> Pose? in
            if case .enemyActed(i, let ability, _) = e.kind { return ability == .attack ? .attack : .cast }
            return nil
        }.first
        let spriteID = enemySprite(report.enemies[i].enemyID)
        let hasPoses = PixelArt.hasCharacter(spriteID)
        let cultivatorBeaten = (s?.cultivatorHealth ?? 1) <= 0
        let statuses = statuses(i, s)
        let pose = Pose.showing(slain: !alive, victory: cultivatorBeaten && alive, hit: hit, acting: action, afflicted: !statuses.isEmpty)
        return Group {
            if hasPoses {
                PixelSprite(character: spriteID, pose: pose, flipped: true)
            } else {
                Image(systemName: "flame.circle.fill").resizable().scaledToFit().foregroundStyle(.red)
            }
        }
        .frame(width: place.art, height: place.art)
        .colorMultiply(!hasPoses && hit ? Color(red: 1, green: 0.6, blue: 0.6) : .white)
        .offset(x: pose == .hit ? 4 : (pose == .attack ? -6 : 0), y: alive ? 0 : place.fall)
        .overlay {
            // A Status overlay sits on the afflicted Pose (SPRITES.md section 3).
            if pose == .afflicted, let top = statuses.first { PixelSprite(id: "status_\(top.0.rawValue)") }
        }
        // A body fades with its name, so whoever steps in front of it stands out.
        .opacity(alive ? 1 : 0.45 + 0.15 * place.labelOpacity)
        .rotationEffect(.degrees(!hasPoses && !alive ? 80 : 0))
        .animation(.easeOut(duration: 0.08), value: pose)
        .overlay { if let fx = actionEffect(onEnemy: i) { PixelSprite(id: fx).frame(width: place.art * 0.6, height: place.art * 0.6).opacity(0.9) } }
        .modifier(Hover(height: alive ? place.bob : 0))
        .position(x: place.x, y: place.y)
    }

    @ViewBuilder
    private func enemyLabel(_ i: Int, _ s: BattleEvent?, _ place: ArenaLayout.Place) -> some View {
        let info = report.enemies[i]
        let hp = max(0, s?.enemyHealth[safe: i] ?? info.maxHealth)
        ArenaLabel(name: info.name, value: hp, text: "\(hp)", max: info.maxHealth, shield: s?.enemyShield[safe: i] ?? 0, color: .orange, place: place)
        if hp > 0 {
            let armor = run.content.enemy(info.enemyID)?.armor ?? 0
            // Stun counts tenths of a second; the badge shows seconds rounded up.
            badges(statuses(i, s).map { ($0.0.rawValue, $0.0 == .stun ? ($0.1 + 9) / 10 : $0.1) } + (armor > 0 ? [("armor", armor)] : []), place)
        }
    }

    /// Statuses, shield and armor, at the feet.
    private func badges(_ badges: [(String, Int)], _ place: ArenaLayout.Place) -> some View {
        HStack(spacing: 6) { ForEach(badges, id: \.0) { StatusBadge(status: $0.0, count: $0.1) } }
            .fixedSize()
            .sceneEdge()
            .position(x: place.footX, y: place.footY + 12)
    }

    private var logLine: String {
        guard let e = snapshot else { return "" }
        switch e.kind {
        case .itemFired(let id):
            return (report.itemIDs[id].flatMap(run.content.item)?.name ?? "Item") + " fires"
        case .enemyActed(let i, let ability, let amount):
            let name = report.enemies[safe: i]?.name ?? "Enemy"
            switch ability {
            case .attack: return "\(name) hits for \(amount)"
            case .heal: return "\(name) heals \(amount)"
            case .shield: return "\(name) gains \(amount) shield"
            case .poison: return "\(name) poisons you (\(amount))"
            case .stun: return "\(name) stuns one of your Items"
            case .chill: return "\(name) chills you (\(amount))"
            case .weaken: return "\(name) weakens you (\(amount))"
            }
        case .burn:
            // The once-a-second Status event: name what dealt damage, if anything did.
            let kinds = Set((e.amounts ?? []).map(\.kind))
            if kinds.contains(.burn) && kinds.contains(.poison) { return "Burn and poison" }
            if kinds.contains(.burn) { return "Burn" }
            if kinds.contains(.poison) { return "Poison" }
            return ""
        case .pressure(let amount): return "Tribulation Pressure strikes everyone for \(amount)"
        case .reflect(let amount): return "Mirror Skin bounces \(amount) burn onto you"
        }
    }

    private var controls: some View {
        HStack {
            Picker("Speed", selection: $speed) {
                Text("1x").tag(1.0)
                Text("2x").tag(2.0)
                Text("4x").tag(4.0)
            }
            .pickerStyle(.segmented)
            Button("Skip") { tick = Double(report.ticks); showDebrief = true }
                .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                .frame(width: 90)
        }
    }
}

/// One number rising off a character in battle (GDD 14i).
struct FloatingNumber: Identifiable {
    let id: String
    let amount: BattleAmount
    /// 0 when it appears, 1 when it is gone.
    let age: Double
    let big: Bool
}

struct FloatingNumbersView: View {
    let numbers: [FloatingNumber]

    var body: some View {
        ZStack {
            ForEach(Array(numbers.enumerated()), id: \.element.id) { index, number in
                label(number)
                    // Side by side, so numbers from the same moment never sit on each other.
                    .offset(x: (CGFloat(index) - CGFloat(numbers.count - 1) / 2) * 30, y: -12 - CGFloat(number.age) * 30)
                    .opacity(1 - number.age * number.age)
            }
        }
        .allowsHitTesting(false)
    }

    private func label(_ n: FloatingNumber) -> some View {
        let size: CGFloat = n.big ? 22 : 15
        return HStack(spacing: 1) {
            switch n.amount.kind {
            case .burn: PixelSprite(id: "badge_burn").frame(width: size * 0.8, height: size * 0.8)
            case .poison: PixelSprite(id: "badge_poison").frame(width: size * 0.8, height: size * 0.8)
            case .shield: PixelSprite(id: "badge_shield").frame(width: size * 0.8, height: size * 0.8)
            default: EmptyView()
            }
            Text(text(n.amount)).font(.system(size: size, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(color(n.amount.kind))
        }
        .shadow(color: .black, radius: 1.5)
    }

    private func text(_ a: BattleAmount) -> String {
        switch a.kind {
        case .heal: return "+\(a.amount)"
        case .reflect: return "↩\(a.amount)"
        default: return "\(a.amount)"
        }
    }

    /// Colors follow GDD 14i; the glyph or prefix keeps each kind readable without color.
    private func color(_ kind: BattleAmount.Kind) -> Color {
        switch kind {
        case .damage: return .white
        case .burn: return .orange
        case .heal: return .green
        case .shield: return .cyan
        case .reflect: return .purple
        case .pressure: return .red
        case .poison: return Color(red: 0.6, green: 0.9, blue: 0.3)
        }
    }
}

extension ArenaLayout.Place {
    var middle: CGPoint { CGPoint(x: middleX, y: middleY) }
}

/// Everyone's shadow on the ground: a flat ellipse in the Scene's own pixels, fainter under those
/// who hover.
struct GroundShadows: View {
    let places: [ArenaLayout.Place]
    let pixel: CGFloat

    var body: some View {
        Canvas { context, _ in
            for place in places {
                let rows = max(3, Int(place.shadow * 0.2 / pixel))
                var path = Path()
                for row in 0..<rows {
                    let t = Double(2 * row + 1 - rows) / Double(rows)
                    let half = (place.shadow / 2 * (1 - t * t).squareRoot() / pixel).rounded() * pixel
                    path.addRect(CGRect(x: place.footX - half, y: place.footY + (CGFloat(row) - CGFloat(rows) / 2) * pixel, width: half * 2, height: pixel))
                }
                context.fill(path, with: .color(Color(red: 0.04, green: 0.03, blue: 0.09).opacity(place.bob > 0 ? 0.27 : 0.41)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Bobs a hovering sprite gently, unless the player asked for reduced motion.
private struct Hover: ViewModifier {
    let height: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if height > 0 && !reduceMotion {
            TimelineView(.periodic(from: .now, by: 1.0 / 15)) { context in
                content.offset(y: height * sin(context.date.timeIntervalSinceReferenceDate * 2.2))
            }
        } else {
            content
        }
    }
}

/// A name over a health bar, above its owner's head.
private struct ArenaLabel: View {
    let name: String
    let value: Int
    let text: String
    let max: Int
    let shield: Int
    let color: Color
    let place: ArenaLayout.Place

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7).sceneEdge().frame(height: 15)
            HealthBar(value: value, max: max, shield: shield, color: color, height: 13)
                .overlay { Text(text).font(.system(size: 10, weight: .bold).monospacedDigit()).sceneEdge() }
        }
        .frame(width: place.labelWidth, height: ArenaLayout.labelHeight)
        .position(x: place.labelX, y: place.labelBottom - ArenaLayout.labelHeight / 2)
        .opacity(place.labelOpacity)
    }
}

/// A Status badge at the feet: its sprite and stack count.
struct StatusBadge: View {
    let status: String
    let count: Int

    var body: some View {
        HStack(spacing: 2) {
            PixelSprite(id: "badge_\(status)").frame(width: 13, height: 13)
            Text("\(count)").font(.caption2.bold().monospacedDigit())
        }
        .accessibilityElement()
        .accessibilityLabel("\(status) \(count)")
    }
}

/// Damage breakdown with one bar per Item, plus what ended the fight.
struct DebriefView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let report: BattleReport
    @State private var revealing = false

    var body: some View {
        if revealing, let rival = report.rival {
            RivalRevealView(run: run, rival: rival, won: report.outcome == .victory)
        } else {
            debrief
        }
    }

    @ViewBuilder
    private var debrief: some View {
        let rows = report.contributions
            .map { (id: $0.key, c: $0.value) }
            .filter { $0.c.total > 0 }
            .sorted { $0.c.total > $1.c.total }
        let maxTotal = max(1, rows.first?.c.total ?? 1)
        VStack(alignment: .leading, spacing: 12) {
            Text(report.outcome == .victory ? "Victory" : "Defeat")
                .font(.largeTitle.bold())
                .foregroundStyle(report.outcome == .victory ? .orange : .red)
            Text(report.endNote)
            HStack(spacing: 12) {
                Label("damage", systemImage: "square.fill").foregroundStyle(.orange)
                Label("healing", systemImage: "square.fill").foregroundStyle(.green)
                Label("prevented", systemImage: "square.fill").foregroundStyle(.cyan)
            }
            .font(.caption)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(rows, id: \.id) { row in
                        let name = report.sourceName(row.id, content: run.content, innate: run.cultivator?.innate)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(name).font(.subheadline)
                                Spacer()
                                Text("\(row.c.total)").font(.caption.monospacedDigit())
                            }
                            GeometryReader { geo in
                                HStack(spacing: 0) {
                                    Rectangle().fill(.orange).frame(width: geo.size.width * CGFloat(row.c.damage) / CGFloat(maxTotal))
                                    Rectangle().fill(.green).frame(width: geo.size.width * CGFloat(row.c.healing) / CGFloat(maxTotal))
                                    Rectangle().fill(.cyan).frame(width: geo.size.width * CGFloat(row.c.prevented) / CGFloat(maxTotal))
                                }
                                .clipShape(Capsule())
                            }
                            .frame(height: 10)
                        }
                    }
                    if rows.isEmpty { Text("Nothing in your Backpack did anything. Buy some Items!").foregroundStyle(.secondary) }
                }
            }
            Text("Health \(report.startHealth) → \(report.endHealth)  ·  took \(report.damageTaken) damage")
                .font(.caption).foregroundStyle(.secondary)
            if let rival = report.rival {
                // The reveal comes next, win or lose (GDD 14z, M43).
                if model.rivalInsight > 0 {
                    Label("+\(model.rivalInsight) Insight: your first win against \(run.content.cultivator(rival.cultivatorID)?.name ?? "this Rival")",
                          systemImage: "sparkles")
                        .font(.subheadline.bold()).foregroundStyle(.yellow)
                }
                Button("See \(run.content.cultivator(rival.cultivatorID)?.name ?? "your Rival")'s Backpack") { revealing = true }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                Button("Continue") { model.finishBattle() }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
    }
}

struct BreakthroughView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let offers: [String]

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "sparkles").font(.system(size: 50)).foregroundStyle(.yellow).accessibilityHidden(true)
            Text(run.isEndless ? "Boss Defeated!" : "Breakthrough!").font(.largeTitle.bold())
            Text(run.isEndless ? "You are fully healed. Choose one Boon."
                               : "Your Backpack grows and you are fully healed. Choose one Boon.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            TutorialBanner()
            ForEach(offers.compactMap(run.content.boon)) { boon in
                Button {
                    model.chooseBoon(boon.id)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(boon.name).font(.headline)
                            Spacer()
                            if let path = boon.path { Text(path.capitalized).font(.caption).foregroundStyle(.orange) }
                        }
                        Text(boon.text).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
            if run.canCashOut {
                Button("Cash Out instead") { model.cashOut() }.font(.subheadline)
            }
            Spacer()
        }
        .padding()
    }
}

/// After Boss 3: Cash Out with every reward, or risk part of Endless's Insight for more (GDD section 2).
struct VictoryView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "crown.fill").font(.system(size: 50)).foregroundStyle(.yellow).accessibilityHidden(true)
            Text("Ascended!").font(.largeTitle.bold()).foregroundStyle(.yellow)
            Text("You beat all \(run.content.balance.rounds) Rounds.").foregroundStyle(.secondary)
            BackpackView(backpack: run.state.backpack, content: run.content).padding(.horizontal, 30)
            Button { model.cashOut() } label: { Label("Cash Out", systemImage: "flag.checkered") }
                .buttonStyle(PrimaryButtonStyle())
            Button { model.continueEndless() } label: { Label("Enter Endless", systemImage: "infinity") }
                .buttonStyle(PrimaryButtonStyle(color: .purple))
            Text(Describe.endlessOffer(run.content))
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Spacer()
        }
        .padding()
    }
}

struct SummaryView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    var body: some View {
        let won = run.hasWon
        VStack(spacing: 14) {
            Text(won ? "Ascended!" : "Run Over").font(.largeTitle.bold()).foregroundStyle(won ? .yellow : .red)
            Text(subtitle)
            if let cultivator = run.cultivator, let path = run.path {
                Text("\(cultivator.name) · \(path.name) Sect").font(.subheadline.bold()).foregroundStyle(Theme.accent)
            }
            if let note = run.state.lastBattle?.endNote { Text(note).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center) }
            BackpackView(backpack: run.state.backpack, content: run.content).padding(.horizontal, 30)
            if !run.boons.isEmpty {
                Text("Boons: " + run.boons.map(\.name).joined(separator: ", ")).font(.caption)
            }
            if let rewards = model.lastRewards {
                VStack(spacing: 4) {
                    Label("+\(rewards.total) Insight", systemImage: "sparkles").font(.title3.bold()).foregroundStyle(Theme.insight)
                    Text("\(rewards.roundsCleared - rewards.endlessRounds) Rounds cleared (+\(rewards.fromRounds)) · \(rewards.bossesDefeated - rewards.endlessBosses) Bosses (+\(rewards.fromBosses))"
                         + (rewards.fromVictory > 0 ? " · victory (+\(rewards.fromVictory))" : ""))
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    if rewards.endlessRounds > 0 {
                        Text("Endless: \(rewards.endlessRounds) Rounds, \(rewards.endlessBosses) Bosses (+\(rewards.fromEndless))"
                             + (rewards.endlessLost > 0 ? " · \(rewards.endlessLost) lost in the fall" : ""))
                            .font(.caption).foregroundStyle(.purple).multilineTextAlignment(.center)
                    }
                }
            }
            Text("Run seed \(String(run.state.seed))").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            Spacer()
            Button("Home") { model.leaveRun() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding()
    }

    private var subtitle: String {
        let rounds = run.content.balance.rounds
        switch (run.state.phase, run.isEndless) {
        case (.cashedOut, false): return "You beat all \(rounds) Rounds and Cashed Out."
        case (.cashedOut, true): return "You Cashed Out after Endless Round \(run.roundsCleared)."
        case (_, true): return "You fell in Endless Round \(run.state.round)."
        default: return "You fell in Round \(run.state.round)."
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
