import Foundation

/// Where everyone stands in the battle arena (GDD 14ag): on the Scene's ground, the enemy in front
/// nearest the Cultivator, the rest further back and a little smaller, each with their name and
/// health bar above their head. When the enemy in front falls, those behind step forward. For
/// drawing only: it never changes a battle. Everything is in the arena's own points.
public struct ArenaLayout: Sendable {
    /// Someone to place: their sprite's measures (`sheets.json`), name and size.
    public struct Subject: Sendable {
        public var name: String
        /// The drawing standing and beaten, as [left, top, right, bottom] in its frame.
        public var body: [Int]
        public var fallen: [Int]
        public var frameSize: Int
        public var artSize: Int
        /// Next to the Cultivator, who is 1.
        public var size: Double
        public var hovers: Bool

        public init(name: String, body: [Int]? = nil, fallen: [Int]? = nil, frameSize: Int = 160, artSize: Int = 128,
                    size: Double = 1, hovers: Bool = false) {
            self.name = name
            let margin = (frameSize - artSize) / 2
            let whole = [margin, margin, frameSize - margin, frameSize - margin]
            self.body = body?.count == 4 ? body! : whole
            self.fallen = fallen?.count == 4 ? fallen! : self.body
            (self.frameSize, self.artSize, self.size, self.hovers) = (frameSize, artSize, size, hovers)
        }

        public init(name: String, sheet: SheetIndex.Character?, enemy: EnemyDefinition? = nil) {
            self.init(name: name, body: sheet?.body, fallen: sheet?.fallen, frameSize: sheet?.frameSize ?? 160,
                      artSize: sheet?.artSize ?? 128, size: enemy?.arenaSize ?? 1, hovers: enemy?.hovers ?? false)
        }
    }

    public struct Place: Equatable, Sendable {
        /// The middle of the sprite's frame, and the width its drawing (without the margin) is shown at.
        public var x = 0.0, y = 0.0, art = 0.0
        /// Where they touch the ground, or hover over it.
        public var footX = 0.0, footY = 0.0
        public var shadow = 0.0
        /// How far down the sprite goes once beaten, so that it lies on the ground.
        public var fall = 0.0
        /// How far a hovering sprite bobs up and down. 0 for those on the ground.
        public var bob = 0.0
        /// The middle of the body, where hits land.
        public var middleX = 0.0, middleY = 0.0
        public var bodyLeft = 0.0, bodyTop = 0.0, bodyRight = 0.0
        /// The name and health bar above the head.
        public var labelX = 0.0, labelBottom = 0.0, labelWidth = 0.0
        /// 1, then down to 0 once beaten.
        public var labelOpacity = 1.0

        fileprivate mutating func approach(_ to: Place, _ t: Double) {
            for key in Self.moving { self[keyPath: key] += (to[keyPath: key] - self[keyPath: key]) * t }
        }

        nonisolated(unsafe) private static let moving: [WritableKeyPath<Place, Double>] = [
            \.x, \.y, \.art, \.footX, \.footY, \.shadow, \.fall, \.bob, \.middleX, \.middleY,
            \.bodyLeft, \.bodyTop, \.bodyRight, \.labelX, \.labelBottom, \.labelWidth,
        ]
    }

    /// A name over a health bar.
    public static let labelHeight = 30.0
    /// Battle ticks a step forward takes, so it follows the battle's speed and stops with it.
    static let stepTicks = 6.0
    /// No one stands lower than this share of the arena: some Scenes have water below.
    static let lowest = 0.85

    /// Everyone at a moment.
    public struct Moment: Sendable {
        public var cultivator: Place
        public var enemies: [Place]
    }

    private let width: Double, height: Double
    private let cultivator: Subject
    private let enemies: [Subject]
    /// The falls so far, oldest first, with who still stands after each.
    private let falls: [(tick: Double, enemies: [Int])]
    private let stages: [Moment]

    /// `deaths` holds the tick each enemy fell at, or nil.
    public init(width: Double, height: Double, cultivator: Subject, enemies: [Subject], deaths: [Int?]) {
        (self.width, self.height, self.cultivator, self.enemies) = (width, height, cultivator, enemies)
        let ticks = Set(deaths.compactMap { $0 }).sorted()
        falls = ticks.map { tick in (Double(tick), deaths.indices.filter { deaths[$0] == tick }) }
        var standing = Array(enemies.indices)
        var stages = [Self.stage(width, height, cultivator, enemies, standing)]
        for fall in falls {
            standing.removeAll(where: fall.enemies.contains)
            stages.append(Self.stage(width, height, cultivator, enemies, standing))
        }
        self.stages = stages
    }

    /// The tick each enemy fell at.
    public static func deaths(in report: BattleReport) -> [Int?] {
        report.enemies.indices.map { i in
            report.events.first { $0.enemyHealth.indices.contains(i) && $0.enemyHealth[i] <= 0 }?.tick
        }
    }

    public func moment(at tick: Double) -> Moment {
        var now = stages[0]
        var down = Set<Int>()
        for (index, fall) in falls.enumerated() where tick >= fall.tick {
            let t = min(1, (tick - fall.tick) / Self.stepTicks), eased = t * t * (3 - 2 * t)
            down.formUnion(fall.enemies)
            let next = stages[index + 1]
            now.cultivator.approach(next.cultivator, eased)
            for i in now.enemies.indices {
                // The fallen stay where they fell, and their names fade.
                if fall.enemies.contains(i) { now.enemies[i].labelOpacity = 1 - eased }
                if !down.contains(i) { now.enemies[i].approach(next.enemies[i], eased) }
            }
        }
        return now
    }

    // MARK: Placing

    /// Feet as shares of the arena, front first, with how large they are drawn at that depth.
    private static func spots(_ count: Int, big: Bool) -> [(x: Double, y: Double, depth: Double)] {
        switch count {
        case ...1: return [(big ? 0.67 : 0.72, big ? lowest : 0.82, 1)]
        case 2: return [(0.61, lowest, 1), (0.83, 0.69, 0.88)]
        default:
            // Beyond three, which no fight has, they stand with the third.
            return [(0.57, lowest, 1), (0.83, 0.755, 0.9)] + Array(repeating: (0.65, 0.655, 0.8), count: count - 2)
        }
    }

    /// Everyone's place while `standing` still stand: the first of them in front.
    private static func stage(_ width: Double, _ height: Double, _ cultivator: Subject, _ enemies: [Subject], _ standing: [Int]) -> Moment {
        let big = enemies.count == 1 && enemies[0].size >= 1.4
        let unit = big ? min(height * 0.36, width * 0.32)
            : min(height * 0.42, width * (enemies.count <= 1 ? 0.36 : enemies.count == 2 ? 0.33 : 0.3))
        let spots = spots(enemies.count, big: big)

        func place(_ s: Subject, _ x: Double, _ y: Double, _ depth: Double, mirrored: Bool) -> Place {
            let art = unit * s.size * depth, pixel = art / Double(s.artSize), frame = Double(s.frameSize)
            let left = mirrored ? frame - Double(s.body[2]) : Double(s.body[0])
            let right = mirrored ? frame - Double(s.body[0]) : Double(s.body[2])
            let body = (right - left) * pixel
            var p = Place()
            p.art = art
            // The body's middle over its feet, kept inside the arena.
            p.footX = max(4 + body / 2, min(width - 4 - body / 2, x * width))
            p.footY = y * height
            let lift = s.hovers ? unit * 0.14 : 0
            p.bob = s.hovers ? unit * 0.03 : 0
            p.x = p.footX + (frame / 2 - (left + right) / 2) * pixel
            p.y = p.footY - lift - (Double(s.body[3]) - frame / 2) * pixel
            p.fall = lift + Double(s.body[3] - s.fallen[3]) * pixel
            p.shadow = body * (s.hovers ? 0.6 : 0.8)
            (p.bodyLeft, p.bodyRight) = (p.footX - body / 2, p.footX + body / 2)
            p.bodyTop = p.y + (Double(s.body[1]) - frame / 2) * pixel
            p.middleX = p.footX
            p.middleY = p.y + (Double(s.body[1] + s.body[3]) / 2 - frame / 2) * pixel
            // Room for the name in the bold 12-point type both apps use.
            p.labelWidth = max(84, min(width * 0.44, max(Double(s.name.count) * 7 + 6, min(130, art * 0.8))))
            p.labelX = max(6 + p.labelWidth / 2, min(width - 6 - p.labelWidth / 2, p.footX))
            p.labelBottom = max(labelHeight + 4, p.bodyTop - 5)
            return p
        }

        let alone = enemies.count <= 1 && !big
        var hero = place(cultivator, alone ? 0.25 : 0.21, 0.81, 1, mirrored: false)
        var foes = enemies.indices.map { i -> Place in
            let spot = spots[standing.firstIndex(of: i) ?? 0]
            return place(enemies[i], spot.x, spot.y, spot.depth, mirrored: true)
        }

        // Names and bars: the lowest first, each going up until it clears those already there.
        var taken: [Place] = []
        func settle(_ p: inout Place) {
            var blocked = true
            while blocked {
                blocked = false
                for q in taken where abs(p.labelX - q.labelX) < (p.labelWidth + q.labelWidth) / 2 + 4
                    && p.labelBottom > q.labelBottom - labelHeight - 2 && p.labelBottom - labelHeight < q.labelBottom + 2 {
                    p.labelBottom = q.labelBottom - labelHeight - 3
                    blocked = true
                }
            }
            taken.append(p)
        }
        let order = ([-1] + standing).sorted { a, b in
            let (y, z) = (a < 0 ? hero.labelBottom : foes[a].labelBottom, b < 0 ? hero.labelBottom : foes[b].labelBottom)
            return y != z ? y > z : a < b
        }
        for i in order { if i < 0 { settle(&hero) } else { settle(&foes[i]) } }
        return Moment(cultivator: hero, enemies: foes)
    }
}
