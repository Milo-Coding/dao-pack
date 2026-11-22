import GameCore
import SwiftUI
import UIKit

/// Placeholder art (GDD section 12): colored tiles with SF Symbols. Element icons use
/// shape as well as color so they stay readable for color-blind players.
enum Theme {
    static func color(_ element: Element) -> Color {
        switch element {
        case .fire: return Color(red: 0.86, green: 0.30, blue: 0.24)
        case .water: return Color(red: 0.22, green: 0.50, blue: 0.86)
        case .wood: return Color(red: 0.27, green: 0.66, blue: 0.35)
        case .metal: return Color(red: 0.55, green: 0.58, blue: 0.64)
        case .earth: return Color(red: 0.70, green: 0.53, blue: 0.30)
        case .lightning: return Color(red: 0.58, green: 0.38, blue: 0.86)
        }
    }

    static func symbol(_ element: Element) -> String {
        switch element {
        case .fire: return "flame.fill"
        case .water: return "drop.fill"
        case .wood: return "leaf.fill"
        case .metal: return "hexagon.fill"
        case .earth: return "mountain.2.fill"
        case .lightning: return "bolt.fill"
        }
    }

    static func symbol(_ type: ItemType) -> String {
        switch type {
        case .weapon: return "bolt.horizontal.fill"
        case .charm: return "seal.fill"
        case .pill: return "pills.fill"
        case .beast: return "pawprint.fill"
        case .flag: return "flag.fill"
        case .scroll: return "scroll.fill"
        }
    }

    static func stars(_ tier: Int) -> String { String(repeating: "★", count: tier) }

    static func frame(_ tier: Int) -> Color {
        switch tier {
        case 1: return .white.opacity(0.35)
        case 2: return Color(red: 0.45, green: 0.85, blue: 1.0)
        default: return Color(red: 1.0, green: 0.82, blue: 0.3)
        }
    }

    static let background = Color(red: 0.09, green: 0.08, blue: 0.13)
    static let panel = Color(red: 0.16, green: 0.14, blue: 0.22)
    static let lockedCell = Color.white.opacity(0.04)
    static let openCell = Color.white.opacity(0.12)
    static let stone = Color(red: 0.4, green: 0.9, blue: 0.75)
}

enum Haptics {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func heavy() { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

struct HealthBar: View {
    var value: Int
    var max: Int
    var shield: Int = 0
    var color: Color = .green
    var height: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            let fraction = Swift.max(0, Swift.min(1, Double(value) / Double(Swift.max(1, max))))
            let shieldFraction = Swift.min(1, Double(shield) / Double(Swift.max(1, max)))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1))
                Capsule().fill(color).frame(width: geo.size.width * fraction)
                if shield > 0 {
                    Capsule().fill(Color.cyan.opacity(0.55)).frame(width: geo.size.width * shieldFraction)
                }
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.15), value: value)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .orange
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(.white)
    }
}
