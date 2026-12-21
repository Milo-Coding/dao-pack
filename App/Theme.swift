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
        // Mortal, Spirit, Earth, Heaven, Saint, Immortal (GDD 14k).
        switch tier {
        case 1: return .white.opacity(0.35)
        case 2: return Color(red: 0.45, green: 0.85, blue: 1.0)
        case 3: return Color(red: 1.0, green: 0.82, blue: 0.3)
        case 4: return Color(red: 0.72, green: 0.55, blue: 1.0)
        case 5: return Color(red: 1.0, green: 0.42, blue: 0.35)
        default: return Color(red: 1.0, green: 0.95, blue: 0.85)
        }
    }

    /// The selected cosmetic theme. Set by AppModel; RootView redraws everything when it changes.
    static var palette: CosmeticDefinition?

    static var background: Color { palette.map { Color(hex: $0.background) } ?? Color(red: 0.09, green: 0.08, blue: 0.13) }
    static var panel: Color { palette.map { Color(hex: $0.panel) } ?? Color(red: 0.16, green: 0.14, blue: 0.22) }
    static var openCell: Color { palette.map { Color(hex: $0.cell) } ?? Color.white.opacity(0.12) }
    static var accent: Color { palette.map { Color(hex: $0.accent) } ?? .orange }
    static let lockedCell = Color.black.opacity(0.45)
    static let stone = Color(red: 0.4, green: 0.9, blue: 0.75)
    /// Selection highlight: what the selected Item boosts, and what boosts it (GDD section 11).
    static let outgoing = Color(red: 1.0, green: 0.4, blue: 0.85)
    static let incoming = Color(red: 0.45, green: 0.95, blue: 0.45)
    static let insight = Color(red: 0.75, green: 0.6, blue: 1.0)
    /// Immortal Jade (GDD 14ad), with `jadeSymbol`.
    static let jade = Color(red: 0.45, green: 0.85, blue: 0.5)
    static let jadeSymbol = "seal.fill"
}

enum Haptics {
    /// Follows the Settings toggle.
    static var enabled = true
    static func light() { if enabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func medium() { if enabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() } }
    static func heavy() { if enabled { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() } }
    static func success() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    static func warning() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.warning) } }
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
                Capsule().fill(Color.black.opacity(0.45))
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

extension Color {
    /// From a 6-digit hex string such as "FF9F2E". Content validation guarantees the format.
    init(hex: String) {
        let value = UInt64(hex, radix: 16) ?? 0
        self.init(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.accent
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(.white)
    }
}
