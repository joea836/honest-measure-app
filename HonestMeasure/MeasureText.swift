import MeasureEngine
import SwiftUI

/// A measure the way it reads on a tape: big numbers, small marks and fractions stacked one over the other.
struct MeasureText: View {
    let parts: MeasureParts
    var size: CGFloat
    var ink: Color = Theme.text
    /// The colour of unit marks and words. They are quieter than the numbers.
    var markInk: Color = Theme.muted

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if parts.negative {
                Text(verbatim: "−")
                    .font(Theme.display(size))
                    .foregroundStyle(ink)
                    .padding(.trailing, size * 0.06)
            }
            ForEach(Array(parts.pieces.enumerated()), id: \.offset) { index, piece in
                switch piece {
                case .number(let text):
                    Text(verbatim: text)
                        .font(Theme.display(size))
                        .foregroundStyle(ink)
                        .padding(.leading, index > 0 ? size * 0.11 : 0)
                case .fraction(let top, let bottom):
                    StackedFraction(top: top, bottom: bottom, size: size, ink: ink)
                        .padding(.leading, index > 0 ? size * 0.1 : 0)
                case .unit(let mark):
                    if Self.hugs(mark) {
                        Text(verbatim: mark)
                            .font(Theme.display(size))
                            .foregroundStyle(markInk)
                            .padding(.leading, size * 0.02)
                    } else {
                        Text(verbatim: mark)
                            .font(Theme.label(max(13, size * 0.42)))
                            .foregroundStyle(markInk)
                            .padding(.leading, size * 0.14)
                    }
                }
            }
        }
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: parts.plain))
    }

    /// Marks that sit tight against their number: feet, inches, degrees.
    private static func hugs(_ mark: String) -> Bool {
        mark == "′" || mark == "″" || mark == "°" || mark == "%"
    }
}

/// A fraction with its top over its bottom. The bottom is blank while it is still being typed.
private struct StackedFraction: View {
    let top: String
    let bottom: String
    let size: CGFloat
    let ink: Color

    var body: some View {
        let small = size * 0.4
        let bar = max(1.5, size * 0.045)
        VStack(spacing: bar + size * 0.06) {
            Text(verbatim: top.isEmpty ? " " : top)
                .font(Theme.display(small))
                .frame(height: small * 0.86)
            Text(verbatim: bottom.isEmpty ? " " : bottom)
                .font(Theme.display(small))
                .frame(height: small * 0.86)
        }
        .frame(minWidth: small * 0.7)
        // The bar is as wide as the wider of the two numbers.
        .overlay {
            Capsule().frame(height: bar)
        }
        .foregroundStyle(ink)
        .fixedSize()
        // Sits on the same line as the numbers beside it.
        .alignmentGuide(.firstTextBaseline) { $0[.bottom] - size * 0.02 }
    }
}

/// A measure at the biggest of four sizes that fits the width it is given.
struct FittedMeasure: View {
    let parts: MeasureParts
    var largest: CGFloat
    var smallest: CGFloat
    var ink: Color = Theme.text

    var body: some View {
        let step = (largest - smallest) / 3
        ViewThatFits(in: .horizontal) {
            MeasureText(parts: parts, size: largest, ink: ink)
            MeasureText(parts: parts, size: largest - step, ink: ink)
            MeasureText(parts: parts, size: largest - step * 2, ink: ink)
            MeasureText(parts: parts, size: smallest, ink: ink)
        }
    }
}
