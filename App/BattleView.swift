import GameCore
import SwiftUI

/// Plays back a finished BattleReport at 1x, 2x or 4x, then shows the debrief (GDD section 4).
struct BattleView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let report: BattleReport
    let backpack: Backpack

    @State private var tick: Double = 0
    @State private var speed: Double = 1
    @State private var lastEventIndex = -1
    /// The final Poses (slain, victory) stay up a moment before the debrief.
    @State private var showDebrief = false

    private var finished: Bool { tick >= Double(report.ticks) }

    var body: some View {
        VStack(spacing: 12) {
            if finished && showDebrief {
                DebriefView(run: run, report: report)
            } else {
                arena
                BackpackView(backpack: backpack, content: run.content, flashing: flashing)
                    .padding(.horizontal, 30)
                controls
            }
        }
        .padding()
        .task(id: report.ticks) { await play() }
    }

    // MARK: Playback

    private var currentIndex: Int {
        report.events.lastIndex { Double($0.tick) <= tick } ?? 0
    }

    private var snapshot: BattleEvent? { report.events.isEmpty ? nil : report.events[currentIndex] }

    private var flashing: Set<Int> {
        Set(report.events.filter { Double($0.tick) <= tick && Double($0.tick) > tick - 3 }.compactMap { e in
            if case .itemFired(let id) = e.kind { return id } else { return nil }
        })
    }

    private func play() async {
        let frame = 1.0 / 30
        while !finished {
            try? await Task.sleep(nanoseconds: UInt64(frame * 1_000_000_000))
            let before = snapshot?.cultivatorHealth ?? 0
            let from = tick
            tick = min(Double(report.ticks), tick + speed * frame / BattleSimulator.tickSeconds)
            if let s = snapshot, before - s.cultivatorHealth >= 12 { Haptics.heavy() }
            playSounds(from: from, to: tick)
        }
        Haptics.success()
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
        return VStack(spacing: 10) {
            HStack {
                Text(String(format: "%.1fs", tick * BattleSimulator.tickSeconds)).font(.caption.monospacedDigit())
                Spacer()
                if tick * BattleSimulator.tickSeconds > Double(run.content.balance.pressureStartSeconds) {
                    Text("Tribulation Pressure!").font(.caption.bold()).foregroundStyle(.purple)
                }
            }
            HStack(alignment: .center, spacing: 12) {
                cultivator(s)
                Text("VS").font(.caption.bold()).foregroundStyle(.secondary)
                VStack(spacing: 8) {
                    ForEach(report.enemies.indices, id: \.self) { i in enemy(i, s) }
                }
            }
            Text(logLine).font(.caption).foregroundStyle(.secondary).frame(height: 16)
        }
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
        recentlyFired.contains { $0.effects.contains { [.damage, .damageAll, .burn].contains($0.kind) } }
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

    private func cultivator(_ s: BattleEvent?) -> some View {
        let hp = s?.cultivatorHealth ?? report.startHealth
        let spriteID = SpriteSheet.cultivatorID(path: run.state.pathID)
        let hasPoses = PixelArt.hasCharacter(spriteID)
        // The Cultivator has no Statuses yet, so it is never afflicted (GDD 14i).
        let pose = Pose.showing(slain: hp <= 0, victory: enemiesBeaten, hit: cultivatorHit,
                                acting: cultivatorAction, afflicted: false)
        return VStack(spacing: 4) {
            Group {
                if hasPoses {
                    PixelSprite(character: spriteID, pose: pose)
                } else {
                    Image(systemName: "figure.martial.arts").resizable().scaledToFit().foregroundStyle(.orange)
                }
            }
            .frame(width: 84, height: 84)
            .colorMultiply(!hasPoses && cultivatorHit ? Color(red: 1, green: 0.5, blue: 0.5) : .white)
            .offset(x: pose == .attack ? 6 : 0, y: !hasPoses && hp <= 0 ? 10 : 0)
            .rotationEffect(.degrees(!hasPoses && hp <= 0 ? -80 : 0))
            .animation(.easeOut(duration: 0.08), value: pose)
            HStack {
                Text("Cultivator").font(.caption.bold())
                Spacer()
                if let shield = s?.cultivatorShield, shield > 0 {
                    Label("\(shield)", systemImage: "shield.fill").font(.caption2).foregroundStyle(.cyan)
                }
            }
            HealthBar(value: hp, max: report.maxHealth, shield: s?.cultivatorShield ?? 0, color: .red)
            Text("\(hp)/\(report.maxHealth)").font(.caption2.monospacedDigit())
        }
        .frame(maxWidth: .infinity)
    }

    private func enemy(_ i: Int, _ s: BattleEvent?) -> some View {
        let info = report.enemies[i]
        let hp = s?.enemyHealth[safe: i] ?? info.maxHealth
        let alive = hp > 0
        let front = report.enemies.indices.first { (s?.enemyHealth[safe: $0] ?? 1) > 0 } == i
        let hit = front && cultivatorStruck
        let action: Pose? = recent.reversed().lazy.compactMap { e -> Pose? in
            if case .enemyActed(i, let ability, _) = e.kind { return ability == .attack ? .attack : .cast }
            return nil
        }.first
        let hasPoses = PixelArt.hasCharacter(info.enemyID)
        let cultivatorBeaten = (s?.cultivatorHealth ?? 1) <= 0
        // Burn on enemies becomes the afflicted Pose once battle events carry Status stacks (M10 step 4).
        let pose = Pose.showing(slain: !alive, victory: cultivatorBeaten && alive, hit: hit, acting: action, afflicted: false)
        let size: CGFloat = report.enemies.count > 1 ? 52 : 84
        return HStack(spacing: 6) {
            Group {
                if hasPoses {
                    PixelSprite(character: info.enemyID, pose: pose, flipped: true)
                } else {
                    Image(systemName: "flame.circle.fill").resizable().scaledToFit().foregroundStyle(.red)
                }
            }
            .frame(width: size, height: size)
            .colorMultiply(!hasPoses && hit ? Color(red: 1, green: 0.6, blue: 0.6) : .white)
            .offset(x: pose == .hit ? 4 : (pose == .attack ? -6 : 0))
            .opacity(alive ? 1 : 0.6)
            .rotationEffect(.degrees(!hasPoses && !alive ? 80 : 0))
            .animation(.easeOut(duration: 0.08), value: pose)
            VStack(alignment: .leading, spacing: 3) {
                Text(info.name).font(.caption.bold()).lineLimit(2).minimumScaleFactor(0.7).strikethrough(!alive)
                HealthBar(value: hp, max: info.maxHealth, shield: s?.enemyShield[safe: i] ?? 0, color: .orange, height: 10)
                Text("\(hp)").font(.caption2.monospacedDigit())
            }
        }
        .frame(maxWidth: .infinity)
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
            }
        case .burn: return "Burn"
        case .pressure(let amount): return "Tribulation Pressure strikes everyone for \(amount)"
        case .reflect(let amount): return "Mirror Skin reflects \(amount)"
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

/// Damage breakdown with one bar per Item, plus what ended the fight.
struct DebriefView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    let report: BattleReport

    var body: some View {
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
                        let name = report.itemIDs[row.id].flatMap(run.content.item)?.name ?? "Item"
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
            Button("Continue") { model.finishBattle() }
                .buttonStyle(PrimaryButtonStyle())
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
            Image(systemName: "sparkles").font(.system(size: 50)).foregroundStyle(.yellow)
            Text(run.isEndless ? "Boss Defeated!" : "Breakthrough!").font(.largeTitle.bold())
            Text(run.isEndless ? "You are fully healed. Choose one Boon."
                               : "Your Backpack grows and you are fully healed. Choose one Boon.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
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
        let keeps = run.content.balance.endless.defeatKeepsPercent
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "crown.fill").font(.system(size: 50)).foregroundStyle(.yellow)
            Text("Ascended!").font(.largeTitle.bold()).foregroundStyle(.yellow)
            Text("You beat all \(run.content.balance.rounds) Rounds.").foregroundStyle(.secondary)
            BackpackView(backpack: run.state.backpack, content: run.content).padding(.horizontal, 30)
            Button { model.cashOut() } label: { Label("Cash Out", systemImage: "flag.checkered") }
                .buttonStyle(PrimaryButtonStyle())
            Button { model.continueEndless() } label: { Label("Enter Endless", systemImage: "infinity") }
                .buttonStyle(PrimaryButtonStyle(color: .purple))
            Text("Endless never stops getting harder, with a Boss every \(run.content.roundsPerRegion) Rounds. "
                 + "Your victory is safe, and you may Cash Out after any Round. "
                 + "Fall, and you keep only \(keeps)% of the Insight earned in Endless.")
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
