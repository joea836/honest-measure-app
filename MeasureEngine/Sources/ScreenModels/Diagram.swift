import Foundation
import MeasureEngine

/// A line drawing of a job, worked out here so the screen only has to draw it.
/// Points use any scale, with y going up; the screen fits the whole drawing into the space it has.
public struct Diagram: Equatable, Sendable {
    public struct Point: Equatable, Sendable {
        public var x: Double
        public var y: Double

        public init(_ x: Double, _ y: Double) {
            self.x = x
            self.y = y
        }
    }

    public enum Weight: Equatable, Sendable {
        /// The outline of the thing itself.
        case main
        /// Helper lines: angle marks, sheet joints.
        case light
        /// A line that is measured but not a real edge, such as the slope of a stair.
        case dashed
    }

    public struct Stroke: Equatable, Sendable {
        public var points: [Point]
        public var isClosed: Bool
        public var weight: Weight
        /// Solid shapes, such as a baluster seen from the side.
        public var isFilled: Bool

        public init(_ points: [Point], closed: Bool = false, weight: Weight = .main, filled: Bool = false) {
            self.points = points
            self.isClosed = closed
            self.weight = weight
            self.isFilled = filled
        }
    }

    /// Which side of its point a label sits on.
    public enum Anchor: Equatable, Sendable {
        case above, below, left, right, centre, aboveLeft
    }

    public enum TagKind: Equatable, Sendable {
        /// A size the user typed.
        case given
        /// A size the app worked out.
        case solved
        /// The name of a size nobody has typed yet. These are words to translate.
        case name
    }

    public struct Tag: Equatable, Sendable {
        public var text: String
        public var at: Point
        public var anchor: Anchor
        public var kind: TagKind

        public init(_ text: String, at: Point, anchor: Anchor, kind: TagKind) {
            self.text = text
            self.at = at
            self.anchor = anchor
            self.kind = kind
        }
    }

    public var strokes: [Stroke]
    public var tags: [Tag]
    /// True while the drawing is only a guide, before there are enough sizes to draw the real thing.
    public var isGuide: Bool

    public init(strokes: [Stroke] = [], tags: [Tag] = [], isGuide: Bool = false) {
        self.strokes = strokes
        self.tags = tags
        self.isGuide = isGuide
    }

    /// The smallest box round every line: left, bottom, right, top.
    public var bounds: (minX: Double, minY: Double, maxX: Double, maxY: Double) {
        let points = strokes.flatMap(\.points)
        guard let first = points.first else { return (0, 0, 1, 1) }
        var box = (minX: first.x, minY: first.y, maxX: first.x, maxY: first.y)
        for point in points {
            box.minX = min(box.minX, point.x)
            box.minY = min(box.minY, point.y)
            box.maxX = max(box.maxX, point.x)
            box.maxY = max(box.maxY, point.y)
        }
        return box
    }
}

/// What a drawing needs to label a size: the size itself, or just its name while it is missing.
struct Dimension {
    var text: String
    var kind: Diagram.TagKind

    func tag(at point: Diagram.Point, _ anchor: Diagram.Anchor) -> Diagram.Tag {
        Diagram.Tag(text, at: point, anchor: anchor, kind: kind)
    }
}

extension Diagram {
    typealias P = Diagram.Point

    private static func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double {
        min(high, max(low, value))
    }

    private static func rectangle(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> [Point] {
        [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)]
    }

    /// A right-angled triangle, run along the bottom and rise up the right.
    static func triangle(rise: Double?, run: Double?, riseTag: Dimension, runTag: Dimension, diagonalTag: Dimension, angleTag: Dimension?) -> Diagram {
        let isGuide = rise == nil || run == nil
        // Very flat or very steep triangles are squeezed so the labels still have room.
        let height = clamp((rise ?? 3) / (run ?? 4), 0.3, 2.2)
        let corner = 0.09 * min(1, height)
        let angle = atan2(height, 1)
        let arc = (0...12).map { step -> Point in
            let turn = angle * Double(step) / 12
            return P(0.22 * cos(turn), 0.22 * sin(turn))
        }
        var tags = [
            runTag.tag(at: P(0.5, 0), .below),
            riseTag.tag(at: P(1, height / 2), .right),
            diagonalTag.tag(at: P(0.5, height / 2), .aboveLeft),
        ]
        if let angleTag {
            tags.append(angleTag.tag(at: P(0, 0), .left))
        }
        return Diagram(
            strokes: [
                Stroke([P(0, 0), P(1, 0), P(1, height)], closed: true),
                Stroke([P(1 - corner, 0), P(1 - corner, corner), P(1, corner)], weight: .light),
                Stroke(arc, weight: .light),
            ],
            tags: tags,
            isGuide: isGuide
        )
    }

    /// The side view of a flight of stairs.
    static func stairs(_ stairs: Stairs?, riseTag: Dimension, runTag: Dimension, stringerTag: Dimension) -> Diagram {
        let risers = min(stairs?.risers ?? 6, 60)
        let riser = stairs.map { $0.totalRise / Double($0.risers) } ?? 7.5
        let tread = stairs?.treadDepth ?? 10
        let run = Double(risers - 1) * tread
        let rise = Double(risers) * riser
        let width = run + tread * 1.5
        // Keep the flight a sensible shape on screen however tall or shallow the real one is.
        let shape = clamp(rise / width, 0.45, 1.6)
        let sx = 1 / width
        let sy = shape / rise
        var profile = [P(-tread * 0.5 * sx, 0), P(0, 0)]
        for step in 1...risers {
            let x = Double(step - 1) * tread * sx
            let y = Double(step) * riser * sy
            profile.append(P(x, y))
            profile.append(P(x + tread * sx, y))
        }
        let top = shape
        let end = run * sx
        let side = (run + tread * 1.25) * sx
        return Diagram(
            strokes: [
                Stroke(profile),
                Stroke([P(0, 0), P(end, top)], weight: .dashed),
                Stroke([P(side, 0), P(side, top)], weight: .light),
                Stroke([P(side - 0.02, 0), P(side + 0.02, 0)], weight: .light),
                Stroke([P(side - 0.02, top), P(side + 0.02, top)], weight: .light),
            ],
            tags: [
                runTag.tag(at: P(end / 2, 0), .below),
                riseTag.tag(at: P(side, top / 2), .right),
                stringerTag.tag(at: P(end / 2, top / 2), .aboveLeft),
            ],
            isGuide: stairs == nil
        )
    }

    /// A slab seen from above and to one side.
    static func slab(length: Double?, width: Double?, thickness: Double?, lengthTag: Dimension, widthTag: Dimension, thicknessTag: Dimension) -> Diagram {
        let isGuide = length == nil || width == nil || thickness == nil
        let long = length ?? 10
        let depth = clamp((width ?? 6) / long, 0.35, 1.3)
        let thick = clamp((thickness ?? 0.6) / long, 0.07, 0.24)
        let dx = 0.42 * depth
        let dy = 0.26 * depth
        return Diagram(
            strokes: [
                Stroke(rectangle(0, 0, 1, thick), closed: true),
                Stroke([P(0, thick), P(dx, thick + dy), P(1 + dx, thick + dy), P(1, thick)]),
                Stroke([P(1, 0), P(1 + dx, dy), P(1 + dx, thick + dy)]),
            ],
            tags: [
                lengthTag.tag(at: P(0.5, 0), .below),
                widthTag.tag(at: P(1 + dx / 2, dy / 2), .right),
                thicknessTag.tag(at: P(0, thick / 2), .left),
            ],
            isGuide: isGuide
        )
    }

    /// A round column or post hole.
    static func column(diameter: Double?, height: Double?, diameterTag: Dimension, heightTag: Dimension) -> Diagram {
        let isGuide = diameter == nil || height == nil
        let tall = clamp((height ?? 3) / (diameter ?? 1), 0.6, 2.4)
        let squash = 0.16
        func ellipse(at y: Double, from start: Double, to end: Double) -> [Point] {
            (0...32).map { step in
                let turn = start + (end - start) * Double(step) / 32
                return P(0.5 + 0.5 * cos(turn), y + squash * sin(turn))
            }
        }
        return Diagram(
            strokes: [
                Stroke(ellipse(at: tall, from: 0, to: 2 * .pi), closed: true),
                Stroke(ellipse(at: 0, from: .pi, to: 2 * .pi)),
                Stroke([P(0, 0), P(0, tall)]),
                Stroke([P(1, 0), P(1, tall)]),
            ],
            tags: [
                diameterTag.tag(at: P(0.5, tall + squash), .above),
                heightTag.tag(at: P(1, tall / 2), .right),
            ],
            isGuide: isGuide
        )
    }

    /// Pieces set out along a length, seen from the side.
    /// - Parameters:
    ///   - pieces: where each piece starts and ends along the length.
    ///   - firstTag: the label over the first gap or the first spacing.
    static func setOut(length: Double?, pieces: [(start: Double, end: Double)], hasPosts: Bool, firstTag: Dimension, firstTagAt: Double, lengthTag: Dimension) -> Diagram {
        let long = length ?? 1
        let height = 0.3
        var strokes = [
            Stroke([P(0, 0), P(1, 0)]),
            Stroke([P(0, height), P(1, height)]),
        ]
        if hasPosts {
            strokes.append(Stroke([P(0, -0.04), P(0, height + 0.07)]))
            strokes.append(Stroke([P(1, -0.04), P(1, height + 0.07)]))
        }
        // Past this many the pieces would merge into a solid bar, so the drawing shows the rails alone.
        if pieces.count <= 90 {
            for piece in pieces {
                let x0 = clamp(piece.start / long, 0, 1)
                let x1 = clamp(max(piece.end / long, x0 + 0.004), 0, 1)
                strokes.append(Stroke(rectangle(x0, 0, x1, height), closed: true, weight: .light, filled: true))
            }
        }
        return Diagram(
            strokes: strokes,
            tags: [
                firstTag.tag(at: P(clamp(firstTagAt / long, 0, 1), height + 0.07), .above),
                lengthTag.tag(at: P(0.5, -0.04), .below),
            ],
            isGuide: length == nil || pieces.isEmpty
        )
    }

    /// A floor or wall from straight on, with the sheet joints drawn in.
    static func floor(length: Double?, width: Double?, sheet: SheetSize, lengthTag: Dimension, widthTag: Dimension, areaTag: Dimension?) -> Diagram {
        let isGuide = length == nil || width == nil
        let long = length ?? 12
        let wide = width ?? 9
        let height = clamp(wide / long, 0.35, 1.5)
        var strokes: [Stroke] = []
        if !isGuide {
            let across = Int((long / sheet.length).rounded(.up))
            let up = Int((wide / sheet.width).rounded(.up))
            if across <= 40, up <= 40 {
                for column in 1..<max(1, across) {
                    let x = Double(column) * sheet.length / long
                    if x < 1 { strokes.append(Stroke([P(x, 0), P(x, height)], weight: .light)) }
                }
                for row in 1..<max(1, up) {
                    let y = Double(row) * sheet.width / wide * height
                    if y < height { strokes.append(Stroke([P(0, y), P(1, y)], weight: .light)) }
                }
            }
        }
        strokes.append(Stroke(rectangle(0, 0, 1, height), closed: true))
        var tags = [
            lengthTag.tag(at: P(0.5, 0), .below),
            widthTag.tag(at: P(0, height / 2), .left),
        ]
        if let areaTag {
            tags.append(areaTag.tag(at: P(0.5, height / 2), .centre))
        }
        return Diagram(strokes: strokes, tags: tags, isGuide: isGuide)
    }
}
