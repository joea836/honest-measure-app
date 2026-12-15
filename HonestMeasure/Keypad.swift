import MeasureEngine
import SwiftUI

/// Every key the app's keypads can show.
enum PadKey: Hashable {
    case entry(EntryKey)
    case operation(MeasureEngine.Operation)
    case backspace, clear, equals, negate, percent
    /// Swaps the unit keys between feet and inches, and metres and millimetres.
    case swapUnits(toMetric: Bool)
    /// Job forms only: on to the next size, or put the keypad away.
    case next, hide

    /// The rows of unit keys and digits both keypads share.
    static func unitRow(metric: Bool) -> [PadKey] {
        if metric {
            return [.entry(.unit(.metres)), .entry(.unit(.centimetres)), .entry(.unit(.millimetres)), .backspace]
        }
        return [.entry(.feet), .entry(.inch), .entry(.slash), .backspace]
    }

    private static func digits(_ row: [Int]) -> [PadKey] {
        row.map { .entry(.digit($0)) }
    }

    /// The calculator's keypad.
    static func calculatorRows(metric: Bool) -> [[PadKey]] {
        [
            unitRow(metric: metric),
            digits([7, 8, 9]) + [.operation(.divide)],
            digits([4, 5, 6]) + [.operation(.multiply)],
            digits([1, 2, 3]) + [.operation(.subtract)],
            [.entry(.digit(0)), .entry(.point), .swapUnits(toMetric: !metric), .operation(.add)],
            [.clear, .negate, .percent, .equals],
        ]
    }

    /// The keypad under a job form. The last row's NEXT key is two keys wide.
    static func fieldRows(metric: Bool) -> [[PadKey]] {
        [
            unitRow(metric: metric),
            digits([7, 8, 9]) + [.swapUnits(toMetric: !metric)],
            digits([4, 5, 6]) + [.clear],
            digits([1, 2, 3]) + [.hide],
            [.entry(.digit(0)), .entry(.point), .next],
        ]
    }

    /// The name tests and VoiceOver know the key by.
    var identifier: String {
        switch self {
        case .entry(.digit(let digit)): return "key-\(digit)"
        case .entry(.point): return "key-point"
        case .entry(.feet): return "key-feet"
        case .entry(.inch): return "key-inch"
        case .entry(.slash): return "key-slash"
        case .entry(.fraction(let top, let bottom)): return "key-frac-\(top)-\(bottom)"
        case .entry(.unit(let unit)): return "key-\(unit.rawValue)"
        case .operation(let operation): return "key-\(operation.rawValue)"
        case .backspace: return "key-backspace"
        case .clear: return "key-clear"
        case .equals: return "key-equals"
        case .negate: return "key-negate"
        case .percent: return "key-percent"
        case .swapUnits: return "key-swap"
        case .next: return "key-next"
        case .hide: return "key-hide"
        }
    }

    fileprivate var spoken: LocalizedStringKey {
        switch self {
        case .entry(.digit(let digit)): return LocalizedStringKey(String(digit))
        case .entry(.point): return "Decimal point"
        case .entry(.feet): return "Feet"
        case .entry(.inch): return "Inch"
        case .entry(.slash): return "Fraction bar"
        case .entry(.fraction(let top, let bottom)): return LocalizedStringKey(String(top) + "/" + String(bottom))
        case .entry(.unit(.metres)): return "Meters"
        case .entry(.unit(.centimetres)): return "Centimeters"
        case .entry(.unit(.millimetres)): return "Millimeters"
        case .entry(.unit(.yards)): return "Yards"
        case .entry(.unit(.feet)): return "Feet"
        case .entry(.unit(.inches)): return "Inch"
        case .operation(.add): return "Plus"
        case .operation(.subtract): return "Minus"
        case .operation(.multiply): return "Times"
        case .operation(.divide): return "Divided by"
        case .backspace: return "Delete"
        case .clear: return "Clear"
        case .equals: return "Equals"
        case .negate: return "Plus or minus"
        case .percent: return "Percent"
        case .swapUnits(let toMetric): return toMetric ? "Metric keys" : "Feet and inch keys"
        case .next: return "Next"
        case .hide: return "Hide keypad"
        }
    }
}

/// A grid of big keys. The screen that owns it decides what each key does.
struct Keypad: View {
    let rows: [[PadKey]]
    var keyHeight: CGFloat
    /// Keys that would do nothing right now are dimmed.
    var isOff: (PadKey) -> Bool = { _ in false }
    let press: (PadKey) -> Void

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(row, id: \.self) { key in
                        let off = isOff(key)
                        Button {
                            press(key)
                        } label: {
                            KeyFace(key: key, height: keyHeight)
                                .opacity(off ? 0.32 : 1)
                        }
                        .buttonStyle(KeyPressStyle())
                        .gridCellColumns(key == .next ? 2 : 1)
                        .accessibilityIdentifier(key.identifier)
                        .accessibilityLabel(Text(key.spoken))
                    }
                }
            }
        }
    }
}

/// How one key looks.
private struct KeyFace: View {
    let key: PadKey
    let height: CGFloat

    var body: some View {
        face
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
    }

    private var fill: Color {
        switch key {
        case .entry(.digit), .entry(.point): return Theme.surface
        case .equals, .next: return Theme.accent
        default: return Theme.track
        }
    }

    private var ink: Color {
        switch key {
        case .equals, .next: return Theme.onAccent
        case .operation: return Theme.accentInk
        default: return Theme.text
        }
    }

    @ViewBuilder
    private var face: some View {
        switch key {
        case .entry(.digit(let digit)):
            Text(verbatim: String(digit)).font(Theme.display(32)).foregroundStyle(ink)
        case .entry(.point):
            Text(verbatim: Locale.current.decimalSeparator ?? ".").font(Theme.display(32)).foregroundStyle(ink)
        case .entry(.feet):
            word("FEET")
        case .entry(.inch):
            word("INCH")
        case .entry(.slash):
            Text(verbatim: "/").font(Theme.display(30)).foregroundStyle(ink)
        case .entry(.unit(let unit)):
            Text(verbatim: Self.short(unit)).font(Theme.label(21)).tracking(1).foregroundStyle(ink)
        case .entry(.fraction(let top, let bottom)):
            MeasureText(parts: MeasureParts(pieces: [.fraction(String(top), String(bottom))]), size: 34, ink: ink)
        case .operation(let operation):
            Text(verbatim: operation.symbol).font(Theme.display(36)).foregroundStyle(ink)
        case .backspace:
            Image(systemName: "delete.left").font(.system(size: 22, weight: .semibold)).foregroundStyle(ink)
        case .clear:
            Text(verbatim: "C").font(Theme.display(30)).foregroundStyle(ink)
        case .equals:
            Text(verbatim: "=").font(Theme.display(40)).foregroundStyle(ink)
        case .negate:
            Text(verbatim: "±").font(Theme.display(30)).foregroundStyle(ink)
        case .percent:
            Text(verbatim: "%").font(Theme.display(28)).foregroundStyle(ink)
        case .swapUnits(let toMetric):
            Text(toMetric ? LocalizedStringKey("METRIC") : LocalizedStringKey("FT · IN"))
                .font(Theme.label(16)).tracking(0.5).foregroundStyle(ink)
        case .next:
            word("NEXT")
        case .hide:
            Image(systemName: "keyboard.chevron.compact.down").font(.system(size: 20, weight: .semibold)).foregroundStyle(ink)
        }
    }

    private func word(_ text: LocalizedStringKey) -> some View {
        Text(text).font(Theme.label(21)).tracking(1.5).foregroundStyle(ink)
    }

    private static func short(_ unit: LengthUnit) -> String {
        switch unit {
        case .feet: return "FT"
        case .inches: return "IN"
        case .yards: return "YD"
        case .metres: return "M"
        case .centimetres: return "CM"
        case .millimetres: return "MM"
        }
    }
}

/// One-tap fractions of an inch, so 3/8 is one press and not three.
struct FractionStrip: View {
    let precision: FractionPrecision
    var isOff: (PadKey) -> Bool = { _ in false }
    let press: (PadKey) -> Void

    private struct Choice: Hashable {
        var top: Int
        var bottom: Int
    }

    /// Eighths first, because they are used most; then the sixteenths between them.
    private var choices: [Choice] {
        switch min(precision.rawValue, 16) {
        case 2:
            return [Choice(top: 1, bottom: 2)]
        case 4:
            return [Choice(top: 1, bottom: 4), Choice(top: 1, bottom: 2), Choice(top: 3, bottom: 4)]
        case 8:
            return Self.eighths
        default:
            return Self.eighths + stride(from: 1, to: 16, by: 2).map { Choice(top: $0, bottom: 16) }
        }
    }

    private static let eighths = [
        Choice(top: 1, bottom: 8), Choice(top: 1, bottom: 4), Choice(top: 3, bottom: 8), Choice(top: 1, bottom: 2),
        Choice(top: 5, bottom: 8), Choice(top: 3, bottom: 4), Choice(top: 7, bottom: 8),
    ]

    var body: some View {
        let all = choices
        // Up to seven fit across. More than that and the strip scrolls, with half a key showing to say so.
        let fits = all.count <= 7
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(all, id: \.self) { choice in
                    let key = PadKey.entry(.fraction(choice.top, choice.bottom))
                    Button {
                        press(key)
                    } label: {
                        MeasureText(
                            parts: MeasureParts(pieces: [.fraction(String(choice.top), String(choice.bottom))]),
                            size: 34
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                        .opacity(isOff(key) ? 0.32 : 1)
                    }
                    .buttonStyle(KeyPressStyle())
                    .containerRelativeFrame(.horizontal, count: fits ? max(all.count, 4) : 15, span: fits ? 1 : 2, spacing: 6)
                    .accessibilityIdentifier(key.identifier)
                    .accessibilityLabel(Text(verbatim: "\(choice.top)/\(choice.bottom)"))
                }
            }
        }
        .scrollDisabled(fits)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
}
