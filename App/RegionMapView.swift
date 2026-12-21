import GameCore
import SwiftUI

/// The Region Map (GDD 14p, M23): the current Region's Rounds as a winding path of nodes,
/// with the Cultivator walking to the next one between Rounds. A tap anywhere skips the walk.
struct RegionMapView: View {
    @EnvironmentObject var model: AppModel
    let run: Run
    /// Walk in from the previous node (or from the edge, entering a new Region).
    var walking = false
    var onDone: () -> Void

    @State private var progress: Double = 0
    /// Set once the map has moved on, so a tap and the walk's end cannot both move it on.
    @State private var done = false

    private var map: RegionMap { run.regionMap }
    private var current: Int { map.currentIndex ?? 0 }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(map.regionName).font(.title2.bold())
                Text(run.isEndless ? "Endless · Round \(run.state.round)" : "Round \(run.state.round) / \(run.content.balance.rounds)")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.9))
            }
            .sceneEdge()
            GeometryReader { geo in
                let points = nodePoints(in: geo.size)
                ZStack {
                    // The path between nodes.
                    Path { path in
                        guard let first = points.first else { return }
                        path.move(to: first)
                        for point in points.dropFirst() { path.addLine(to: point) }
                    }
                    .stroke(Theme.panel, style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [2, 10]))
                    ForEach(Array(map.nodes.enumerated()), id: \.element.id) { index, node in
                        nodeView(node).position(points[index])
                    }
                    if map.breakthroughAfterBoss, let last = points.last {
                        Label("Breakthrough", systemImage: "arrow.up.circle.fill")
                            .font(.caption2.bold()).foregroundStyle(.yellow)
                            .position(x: min(last.x, geo.size.width - 50), y: last.y - 44)
                    }
                    cultivator(points: points)
                }
            }
            .frame(height: 260)
            .background(Theme.background.opacity(0.62), in: RoundedRectangle(cornerRadius: 14))
            if let next = map.nodes[safe: current] {
                Text(caption(next)).font(.callout).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center).sceneEdge()
            }
            if walking {
                Text("Tap anywhere to continue").font(.footnote).foregroundStyle(.white.opacity(0.9)).sceneEdge()
            } else {
                Button("Close") { finish() }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.panel))
                    .frame(width: 180)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .task {
            guard walking else { progress = 1; return }
            withAnimation(.easeInOut(duration: 1.5)) { progress = 1 }
            try? await Task.sleep(nanoseconds: 2_100_000_000)
            finish()
        }
    }

    private func finish() {
        guard !done else { return }
        done = true
        onDone()
    }

    /// Nodes left to right on a gentle wave, so the path reads as a road.
    private func nodePoints(in size: CGSize) -> [CGPoint] {
        let n = max(1, map.nodes.count)
        let margin: CGFloat = 32
        let step = (size.width - margin * 2) / CGFloat(max(1, n - 1))
        return (0..<n).map { i in
            CGPoint(x: margin + step * CGFloat(i), y: size.height * 0.55 + (i % 2 == 0 ? 34 : -34))
        }
    }

    private func nodeView(_ node: RegionMap.Node) -> some View {
        let symbol: String
        let color: Color
        switch node.kind {
        case .fight: symbol = "figure.fencing"; color = Theme.accent
        case .encounter: symbol = "sparkles"; color = .purple
        case .boss: symbol = "crown.fill"; color = .red
        case .rival: symbol = "person.2.fill"; color = .orange
        }
        let size: CGFloat = node.kind == .boss ? 50 : 40
        return ZStack {
            Circle().fill(node.cleared ? Theme.panel : color.opacity(node.current ? 0.9 : 0.55))
            Image(systemName: symbol).font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(node.cleared ? .secondary : Color.white)
            if node.cleared {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    .background(Circle().fill(Theme.background))
                    .offset(x: size * 0.36, y: -size * 0.36)
            }
        }
        .frame(width: size, height: size)
        .overlay { if node.current { Circle().stroke(Color.white, lineWidth: 3) } }
        .accessibilityElement()
        .accessibilityLabel("\(node.kind.rawValue), Round \(node.round)\(node.cleared ? ", cleared" : "")")
    }

    /// The Cultivator on the path, walking from the last node with a little hop.
    private func cultivator(points: [CGPoint]) -> some View {
        let to = points[safe: current] ?? .zero
        let from = current > 0 ? points[current - 1] : CGPoint(x: -20, y: to.y)
        let start = walking ? from : to
        let t = CGFloat(progress)
        let hop = sin(t * .pi * 4) * 6
        let point = CGPoint(x: start.x + (to.x - start.x) * t, y: start.y + (to.y - start.y) * t - 44 - abs(hop))
        return PixelSprite(character: model.cultivatorSprite(run: run), pose: .idle)
            .frame(width: 52, height: 52)
            .modifier(MapWalk(point: point))
    }

    private func caption(_ node: RegionMap.Node) -> String {
        switch node.kind {
        case .fight: return "Next: a fight."
        case .encounter: return "Next: a Fortuitous Encounter."
        case .boss: return "Next: the Region's Boss."
        case .rival: return "Next: your Rival, another Cultivator of your Sect."
        }
    }
}

/// Positions the walking Cultivator, animated along with `progress`.
private struct MapWalk: ViewModifier, Animatable {
    var point: CGPoint
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(point.x, point.y) }
        set { point = CGPoint(x: newValue.first, y: newValue.second) }
    }
    func body(content: Content) -> some View { content.position(point) }
}
