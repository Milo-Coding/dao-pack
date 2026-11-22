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

    private var finished: Bool { tick >= Double(report.ticks) }

    var body: some View {
        VStack(spacing: 12) {
            if finished {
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
            tick = min(Double(report.ticks), tick + speed * frame / BattleSimulator.tickSeconds)
            if let s = snapshot, before - s.cultivatorHealth >= 12 { Haptics.heavy() }
        }
        Haptics.success()
    }

    // MARK: Views

    private var arena: some View {
        let s = snapshot
        return VStack(spacing: 14) {
            HStack {
                Text(String(format: "%.1fs", tick * BattleSimulator.tickSeconds)).font(.caption.monospacedDigit())
                Spacer()
                if tick * BattleSimulator.tickSeconds > Double(run.content.balance.pressureStartSeconds) {
                    Text("Tribulation Pressure!").font(.caption.bold()).foregroundStyle(.purple)
                }
            }
            ForEach(report.enemies.indices, id: \.self) { i in
                let hp = s?.enemyHealth[safe: i] ?? report.enemies[i].maxHealth
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: hp > 0 ? "flame.circle.fill" : "xmark.circle")
                            .foregroundStyle(hp > 0 ? .red : .secondary)
                        Text(report.enemies[i].name).font(.headline).strikethrough(hp <= 0)
                        Spacer()
                        Text("\(hp)").font(.caption.monospacedDigit())
                    }
                    HealthBar(value: hp, max: report.enemies[i].maxHealth, shield: s?.enemyShield[safe: i] ?? 0, color: .orange)
                }
            }
            Image(systemName: "figure.martial.arts")
                .font(.system(size: 44))
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Cultivator").font(.headline)
                    Spacer()
                    if let shield = s?.cultivatorShield, shield > 0 {
                        Label("\(shield)", systemImage: "shield.fill").font(.caption).foregroundStyle(.cyan)
                    }
                    Text("\(s?.cultivatorHealth ?? report.startHealth)/\(report.maxHealth)").font(.caption.monospacedDigit())
                }
                HealthBar(value: s?.cultivatorHealth ?? report.startHealth, max: report.maxHealth,
                          shield: s?.cultivatorShield ?? 0, color: .red)
            }
            Text(logLine).font(.caption).foregroundStyle(.secondary).frame(height: 16)
        }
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
            Button("Skip") { tick = Double(report.ticks) }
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
            Text("Breakthrough!").font(.largeTitle.bold())
            Text("Your Backpack grows and you are fully healed. Choose one Boon.")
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
            Spacer()
        }
        .padding()
    }
}

struct SummaryView: View {
    @EnvironmentObject var model: AppModel
    let run: Run

    var body: some View {
        let won = run.state.phase == .victory
        VStack(spacing: 14) {
            Text(won ? "Ascended!" : "Run Over").font(.largeTitle.bold()).foregroundStyle(won ? .yellow : .red)
            Text(won ? "You beat all \(run.content.balance.rounds) Rounds." : "You fell in Round \(run.state.round).")
            if let note = run.state.lastBattle?.endNote { Text(note).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center) }
            BackpackView(backpack: run.state.backpack, content: run.content).padding(.horizontal, 30)
            if !run.boons.isEmpty {
                Text("Boons: " + run.boons.map(\.name).joined(separator: ", ")).font(.caption)
            }
            if let rewards = model.lastRewards {
                VStack(spacing: 4) {
                    Label("+\(rewards.total) Insight", systemImage: "sparkles").font(.title3.bold()).foregroundStyle(Theme.insight)
                    Text("\(rewards.roundsCleared) Rounds cleared (+\(rewards.fromRounds)) · \(rewards.bossesDefeated) Bosses (+\(rewards.fromBosses))"
                         + (rewards.fromVictory > 0 ? " · victory (+\(rewards.fromVictory))" : ""))
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            Text("Run seed \(String(run.state.seed))").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            Spacer()
            Button("Home") { model.leaveRun() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding()
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
