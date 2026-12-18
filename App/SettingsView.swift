import GameCore
import SwiftUI

/// Haptics, sound, music, the tutorial and resetting progress (GDD section 11).
struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmReset = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button { model.screen = .home } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Back")
                Text("Settings").font(.title2.bold())
            }
            VStack(spacing: 0) {
                toggle("Haptics", systemImage: "hand.tap.fill", value: model.settings.haptics) { $0.haptics = $1 }
                Divider()
                toggle("Sound effects", systemImage: "speaker.wave.2.fill", value: model.settings.soundEffects) { $0.soundEffects = $1 }
                Divider()
                toggle("Music", systemImage: "music.note", value: model.settings.music) { $0.music = $1 }
            }
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))

            Button {
                model.updateSettings { $0.replayTutorial() }
                model.toast = "The tutorial will play again"
            } label: {
                Label("Replay the tutorial", systemImage: "lightbulb.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: Theme.panel))

            Button(role: .destructive) {
                confirmReset = true
            } label: {
                Label("Reset all progress", systemImage: "trash.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: .red.opacity(0.7)))
            .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Erase everything", role: .destructive) { model.resetProgress() }
            } message: {
                Text("This erases your saved Run, Insight, unlocks, Collection Log and themes. It cannot be undone.")
            }
            Spacer()
        }
        .padding()
    }

    private func toggle(_ title: String, systemImage: String, value: Bool,
                        set: @escaping (inout Settings, Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { value }, set: { new in model.updateSettings { set(&$0, new) } })) {
            Label(title, systemImage: systemImage)
        }
        .tint(Theme.accent)
        .padding()
    }
}

/// The tutorial's banner (GDD 14ab): the guided Run's step, until the player does what it
/// says, or a first-time tip, until Got it.
struct TutorialBanner: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let step = model.guidedStep {
            banner(text: step.text, icon: Self.icon(step.doneWhen)) {
                if step.doneWhen == .gotIt {
                    Button("Got it") { model.tutorialDid([.gotIt]) }.font(.callout.bold())
                }
                Button("Skip tutorial") { model.skipTutorial() }.font(.caption).foregroundStyle(.secondary)
            }
        } else if let tip = model.firstTimeTip {
            banner(text: tip.text, icon: Self.icon(tip.topic)) {
                Button("Got it") { withAnimation { model.dismissTip(tip.topic) } }.font(.callout.bold())
            }
        }
    }

    private func banner(text: String, icon: String, @ViewBuilder buttons: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.title3).foregroundStyle(Theme.accent).accessibilityHidden(true)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 6) { buttons() }
        }
        .padding(12)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent.opacity(0.6), lineWidth: 1))
        .padding(.horizontal)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private static func icon(_ trigger: TutorialTrigger) -> String {
        switch trigger {
        case .gotIt: return "lightbulb.fill"
        case .buy: return "hand.draw.fill"
        case .rotate: return "arrow.clockwise"
        case .fight: return "figure.fencing"
        case .refine: return "sparkles"
        case .line: return "line.3.horizontal"
        case .store: return "circle.circle"
        case .sell: return "dollarsign.circle"
        case .seal: return "seal"
        }
    }

    private static func icon(_ topic: TipTopic) -> String {
        switch topic {
        case .sect: return "book.fill"
        case .cells: return "plus.square.dashed"
        case .breakthrough: return "arrow.up.circle.fill"
        case .encounter: return "questionmark.diamond.fill"
        case .boss: return "crown.fill"
        case .pavilion: return "building.columns.fill"
        case .statuses: return "flame.fill"
        }
    }
}
