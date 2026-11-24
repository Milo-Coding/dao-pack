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
                model.updateSettings { $0.tutorialStep = 0 }
                model.toast = "Tutorial tips will show again"
            } label: {
                Label("Replay tutorial tips", systemImage: "lightbulb.fill")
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

/// A first-Run tip (GDD section 11, Tutorial), shown above the Backpack until the player
/// does what it says or taps Got it.
struct TutorialBanner: View {
    @EnvironmentObject var model: AppModel
    let tip: TutorialTip

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.title3).foregroundStyle(Theme.accent)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Got it") { model.advanceTutorial(past: tip) }
                .font(.callout.bold())
        }
        .padding(12)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent.opacity(0.6), lineWidth: 1))
        .padding(.horizontal)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var icon: String {
        switch tip {
        case .move: return "hand.draw.fill"
        case .rotate: return "arrow.clockwise"
        case .fight: return "figure.fencing"
        case .refine: return "sparkles"
        }
    }

    private var text: String {
        switch tip {
        case .move: return "Drag an Item from the shop onto your Backpack to buy it. Where it sits matters: Items boost their neighbors. Tap an Item to see which."
        case .rotate: return "Double-tap an Item to rotate it, in the Backpack or in the shop before you buy, so longer Items fit where you want them."
        case .fight: return "Ready? Press Fight. The battle plays out on its own, so your arrangement is your whole strategy."
        case .refine: return "Some pairs of Items Refine into a stronger Evolved Item when placed side by side. A \u{201C}?\u{201D} marks a pair you own. Tap any Item for its details."
        }
    }
}
