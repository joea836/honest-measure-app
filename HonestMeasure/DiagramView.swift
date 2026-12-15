import ScreenModels
import SwiftUI

/// Draws a job's line drawing, fitted to whatever space it is given, with its sizes written on.
struct DiagramView: View {
    let diagram: Diagram
    /// Small drawings in lists leave the sizes off.
    var showsTags = true
    /// What sits behind each size, so a line passing under it does not cut through. Matches whatever the drawing is on.
    var plate: Color = Theme.surface

    var body: some View {
        Canvas { context, size in
            let box = diagram.bounds
            let boxWidth = max(box.maxX - box.minX, 0.0001)
            let boxHeight = max(box.maxY - box.minY, 0.0001)
            // Room round the edge for the sizes.
            let insetX: CGFloat = showsTags ? 70 : 3
            let insetY: CGFloat = showsTags ? 32 : 3
            let scale = min((size.width - insetX * 2) / boxWidth, (size.height - insetY * 2) / boxHeight)
            guard scale > 0, scale.isFinite else { return }
            let left = (size.width - boxWidth * scale) / 2
            let top = (size.height - boxHeight * scale) / 2
            func place(_ point: Diagram.Point) -> CGPoint {
                CGPoint(x: left + (point.x - box.minX) * scale, y: top + (box.maxY - point.y) * scale)
            }

            let outline = diagram.isGuide ? Theme.muted : Theme.text
            for stroke in diagram.strokes {
                guard let first = stroke.points.first else { continue }
                var path = Path()
                path.move(to: place(first))
                for point in stroke.points.dropFirst() {
                    path.addLine(to: place(point))
                }
                if stroke.isClosed { path.closeSubpath() }
                if stroke.isFilled {
                    context.fill(path, with: .color(outline.opacity(0.85)))
                    continue
                }
                switch stroke.weight {
                case .main:
                    let width: CGFloat = showsTags ? 2.5 : 1.75
                    let style = StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: diagram.isGuide && showsTags ? [7, 6] : [])
                    context.stroke(path, with: .color(outline), style: style)
                case .light:
                    context.stroke(path, with: .color(Theme.muted), style: StrokeStyle(lineWidth: 1.25, lineCap: .round, lineJoin: .round))
                case .dashed:
                    context.stroke(path, with: .color(Theme.muted), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [5, 5]))
                }
            }

            guard showsTags else { return }
            for tag in diagram.tags {
                let text: Text
                switch tag.kind {
                case .name:
                    text = Text(LocalizedStringKey(tag.text)).font(Theme.label(15)).foregroundColor(Theme.muted)
                case .given:
                    text = Text(verbatim: Theme.tight(tag.text)).font(Theme.label(16)).foregroundColor(Theme.text)
                case .solved:
                    text = Text(verbatim: Theme.tight(tag.text)).font(Theme.label(18)).foregroundColor(Theme.accentInk)
                }
                let resolved = context.resolve(text)
                let measured = resolved.measure(in: CGSize(width: 200, height: 60))
                let anchor = place(tag.at)
                let gap: CGFloat = 8
                var centre = anchor
                switch tag.anchor {
                case .above: centre.y -= measured.height / 2 + gap
                case .below: centre.y += measured.height / 2 + gap
                case .left: centre.x -= measured.width / 2 + gap
                case .right: centre.x += measured.width / 2 + gap
                case .centre: break
                case .aboveLeft:
                    centre.x -= measured.width / 2 + gap
                    centre.y -= measured.height / 2 + 2
                }
                // Never let a size run off the edge of the drawing.
                centre.x = min(max(centre.x, measured.width / 2 + 2), size.width - measured.width / 2 - 2)
                centre.y = min(max(centre.y, measured.height / 2 + 2), size.height - measured.height / 2 - 2)
                let behind = CGRect(
                    x: centre.x - measured.width / 2 - 4,
                    y: centre.y - measured.height / 2 - 1,
                    width: measured.width + 8,
                    height: measured.height + 2
                )
                context.fill(Path(roundedRect: behind, cornerRadius: 4), with: .color(plate))
                context.draw(resolved, at: centre, anchor: .center)
            }
        }
        .accessibilityHidden(true)
    }
}
