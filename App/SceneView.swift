import GameCore
import SwiftUI

/// A Scene's picture filling the space it is given (GDD 14af), cropped to keep the middle, with
/// hard pixel edges. `GameCore` picks which Scene; views only draw it.
struct SceneImage: View {
    let scene: SceneDefinition
    /// The menus' gate stands in the middle of its picture; elsewhere the path is a little right.
    var focus: CGFloat = 0.53
    /// Whether its Ambience drifts over it. Never when the player asks for reduced motion.
    var moving = true
    @EnvironmentObject private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            if let image = PixelArt.sceneImage(scene.file) {
                let scale = max(geo.size.width / CGFloat(image.width), geo.size.height / CGFloat(image.height))
                let ambience = moving && !reduceMotion ? model.content?.ambience(of: scene) : nil
                let width = CGFloat(image.width) * scale, height = CGFloat(image.height) * scale
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: width, height: height)
                    .offset(x: (geo.size.width - width) * focus, y: (geo.size.height - height) / 2)
                if let ambience {
                    AmbienceView(ambience: ambience, scale: scale,
                                 origin: CGPoint(x: (geo.size.width - width) * focus, y: (geo.size.height - height) / 2))
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// An Ambience drawn in the Scene's own pixels, over the part of the Scene in view.
private struct AmbienceView: View {
    let ambience: Ambience
    let scale: CGFloat
    let origin: CGPoint

    var body: some View {
        let colors = ambience.colors.map(Color.init(hex:)), rows = (0..<ambience.height).map(ambience.row)
        TimelineView(.periodic(from: .now, by: 1 / Ambience.framesPerSecond)) { timeline in
            Canvas { context, size in
                let view = CGRect(origin: .zero, size: size)
                for piece in ambience.pieces(at: timeline.date.timeIntervalSinceReferenceDate) where piece.opacity > 0.02 {
                    var path = Path()
                    for (i, row) in rows.enumerated() {
                        let rect = CGRect(x: origin.x + CGFloat(piece.x + row.shift + row.inset) * scale, y: origin.y + CGFloat(piece.y + i) * scale,
                                          width: CGFloat(ambience.width - 2 * row.inset) * scale, height: scale)
                        if rect.intersects(view) { path.addRect(rect) }
                    }
                    if !path.isEmpty { context.fill(path, with: .color(colors[piece.color].opacity(piece.opacity))) }
                }
            }
        }
    }
}

/// The Scene behind every screen: full where the place matters, dimmed behind screens of text,
/// and always tinted by the theme's background color.
struct SceneBackdrop: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            Theme.background
            if let scene = model.scene {
                SceneImage(scene: scene, focus: model.screen == .run ? 0.53 : 0.5, moving: model.showsSceneInFull)
                    .id(scene.id)
                    .transition(.opacity)
            }
            Theme.background.opacity(model.showsSceneInFull ? Self.tint : 0.74)
        }
        .animation(.easeInOut(duration: 0.6), value: model.scene?.id)
        .animation(.easeInOut(duration: 0.4), value: model.showsSceneInFull)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    static let tint = 0.08
}

extension View {
    /// A dark edge for text that sits straight on a Scene, so it reads on snow as well as at night.
    func sceneEdge() -> some View {
        let edge = Color(red: 0.05, green: 0.04, blue: 0.1)
        return shadow(color: edge, radius: 0.7).shadow(color: edge, radius: 0.7).shadow(color: edge.opacity(0.8), radius: 2.5)
    }

    /// A dark glass panel under text on a full-strength Scene.
    func scenePanel() -> some View {
        padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Theme.background.opacity(0.88), in: RoundedRectangle(cornerRadius: 12))
    }
}
