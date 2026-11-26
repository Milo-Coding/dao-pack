import GameCore
import SwiftUI

/// One Item's Motion playing in the arena (GDD 14p, M21): the Item's own sprite, moved the way
/// its Motion says, then an impact effect tinted by its Element.
struct MotionShot: Identifiable {
    let id: String
    let itemID: String
    let motion: Motion
    let element: Element
    /// The effect sprite played where it lands.
    let impact: String
    /// 0 when the Item fires, 1 when the Motion is over.
    let progress: Double
    /// Where the Cultivator stands, and where the Motion lands (an enemy, or the Cultivator).
    let origin: CGPoint
    let target: CGPoint
}

struct MotionView: View {
    let shot: MotionShot
    /// The size an Item is drawn at in the arena.
    let size: CGFloat

    /// The share of the Motion after which the impact shows.
    private var impactAt: Double {
        switch shot.motion {
        case .swing: return 0.45
        case .thrust: return 0.4
        case .throw: return 0.6
        case .pounce: return 0.55
        case .quaff: return 0.65
        case .unfurl, .wave, .ring, .glow: return 0.75
        }
    }

    var body: some View {
        let p = shot.progress
        ZStack {
            // Motions that act beside the Cultivator send a bolt of their effect to the target.
            if !shot.motion.travels && shot.target != shot.origin && p > 0.35 && p < impactAt {
                let t = (p - 0.35) / (impactAt - 0.35)
                PixelSprite(id: shot.impact)
                    .frame(width: size * 0.6, height: size * 0.6)
                    .colorMultiply(Theme.color(shot.element))
                    .position(lerp(above, shot.target, t))
            }
            if shot.motion == .ring {
                ForEach(0..<2, id: \.self) { i in
                    let r = max(0, p - Double(i) * 0.2)
                    Circle().stroke(Theme.color(shot.element).opacity(max(0, 0.8 - r)), lineWidth: 3)
                        .frame(width: size * (0.6 + r * 2.2), height: size * (0.6 + r * 2.2))
                        .position(above)
                }
            }
            if shot.motion == .glow {
                Circle().fill(Theme.color(shot.element).opacity(0.35 * sin(p * .pi)))
                    .frame(width: size * 1.6, height: size * 1.6)
                    .blur(radius: 8)
                    .position(above)
            }
            PixelSprite(id: shot.itemID)
                .frame(width: size, height: size)
                .scaleEffect(x: scale.width, y: scale.height, anchor: shot.motion == .swing ? .bottom : .center)
                .rotationEffect(.degrees(rotation), anchor: shot.motion == .swing ? .bottom : .center)
                .opacity(opacity)
                .position(position)
            if p >= impactAt {
                let t = (p - impactAt) / (1 - impactAt)
                PixelSprite(id: shot.impact)
                    .frame(width: size * 1.1, height: size * 1.1)
                    .scaleEffect(0.7 + t * 0.6)
                    .colorMultiply(Theme.color(shot.element))
                    .opacity(1 - t)
                    .position(shot.target)
            }
        }
        .allowsHitTesting(false)
    }

    /// Above the Cultivator's head, where Items that do not travel play out.
    private var above: CGPoint { CGPoint(x: shot.origin.x, y: shot.origin.y - size * 1.4) }

    /// Just in front of the target, from the Cultivator's side. An Item is drawn at a bit
    /// under half a character's size, so 1.4 Item sizes clears the target's sprite.
    private var front: CGPoint {
        let dx = shot.target.x > shot.origin.x ? -size * 1.4 : size * 1.4
        return CGPoint(x: shot.target.x + dx, y: shot.target.y)
    }

    private var position: CGPoint {
        let p = shot.progress
        switch shot.motion {
        case .swing:
            return CGPoint(x: front.x, y: front.y - size * 0.3)
        case .thrust:
            let out = min(1, p / 0.4), back = max(0, (p - 0.6) / 0.4)
            return lerp(lerp(shot.origin, front, out), shot.origin, back)
        case .throw, .pounce:
            let end = shot.motion == .throw ? 0.6 : 0.55
            let t = min(1, p / end)
            let height = shot.motion == .throw ? size * 0.8 : size * 1.6
            var point = lerp(shot.origin, shot.motion == .throw ? shot.target : front, t)
            point.y -= sin(t * .pi) * height
            return point
        case .quaff:
            return CGPoint(x: shot.origin.x, y: above.y + CGFloat(min(1, p / 0.65)) * size * 1.1)
        case .unfurl, .wave, .ring, .glow:
            return above
        }
    }

    private var rotation: Double {
        let p = shot.progress
        switch shot.motion {
        case .swing: return -110 + 160 * easeOut(min(1, p / 0.5))
        case .throw: return 900 * min(1, p / 0.6)
        case .pounce: return -20 + 40 * min(1, p / 0.55)
        case .wave: return sin(p * .pi * 4) * 25
        case .thrust: return 0
        case .quaff, .unfurl, .ring, .glow: return 0
        }
    }

    private var scale: CGSize {
        let p = shot.progress
        switch shot.motion {
        case .quaff: return CGSize(width: 1 - 0.7 * min(1, p / 0.65), height: 1 - 0.7 * min(1, p / 0.65))
        case .unfurl: return CGSize(width: 1, height: min(1, 0.1 + p * 3))
        case .ring: return CGSize(width: 1 + 0.15 * sin(p * .pi * 6), height: 1 + 0.15 * sin(p * .pi * 6))
        default: return CGSize(width: 1, height: 1)
        }
    }

    private var opacity: Double {
        let p = shot.progress
        switch shot.motion {
        case .throw: return p < 0.6 ? 1 : 0
        case .pounce: return p < 0.75 ? 1 : max(0, 1 - (p - 0.75) / 0.25)
        case .quaff: return p < 0.65 ? 1 : 0
        default: return p < 0.1 ? p / 0.1 : (p > 0.8 ? max(0, 1 - (p - 0.8) / 0.2) : 1)
        }
    }

    private func easeOut(_ t: Double) -> Double { 1 - (1 - t) * (1 - t) }
}

func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
    CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
}
