import Foundation

/// The smallest fraction of an inch answers are rounded to.
public enum FractionPrecision: Int, Codable, Sendable, CaseIterable {
    case half = 2, quarter = 4, eighth = 8, sixteenth = 16, thirtySecond = 32, sixtyFourth = 64
}

/// One way of writing a measure.
public enum DisplayStyle: String, Codable, Sendable, CaseIterable {
    case feetInches, inches, decimalFeet, decimalInches, yards, metres, centimetres, millimetres
}

/// A measure broken into the bits a screen draws: numbers, unit marks and stacked fractions.
public struct MeasureParts: Equatable, Sendable {
    public enum Piece: Equatable, Sendable {
        case number(String)
        /// A mark that hugs the number before it: ′ ″ or a word such as "mm" or "sq ft".
        case unit(String)
        /// Top and bottom of a fraction. The bottom is empty while it is still being typed.
        case fraction(String, String)
    }

    public var negative: Bool
    public var pieces: [Piece]

    public init(negative: Bool = false, pieces: [Piece]) {
        self.negative = negative
        self.pieces = pieces
    }

    /// The measure on one line: 12′ 6 3/8″
    public var plain: String {
        var out = negative ? "−" : ""
        for (index, piece) in pieces.enumerated() {
            switch piece {
            case .number(let text):
                if index > 0 { out += " " }
                out += text
            case .fraction(let top, let bottom):
                if index > 0 { out += " " }
                out += "\(top)/\(bottom)"
            case .unit(let mark):
                let hugs = mark == "′" || mark == "″" || mark == "°" || mark == "%"
                out += hugs ? mark : " " + mark
            }
        }
        return out
    }

    public var isEmpty: Bool { pieces.isEmpty }
}

/// Turns quantities into what the screen shows.
public struct MeasureFormatter: Sendable, Equatable {
    public var precision: FractionPrecision
    /// "." or "," to suit the phone's region.
    public var decimalSeparator: String

    public init(precision: FractionPrecision = .sixteenth, decimalSeparator: String = ".") {
        self.precision = precision
        self.decimalSeparator = decimalSeparator
    }

    /// A number with up to `places` decimals and no trailing zeros.
    public func decimal(_ value: Double, places: Int) -> String {
        guard value.isFinite else { return "–" }
        var text = String(format: "%.\(places)f", abs(value))
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        let isZero = !text.contains { $0 != "0" && $0 != "." }
        text = text.replacingOccurrences(of: ".", with: decimalSeparator)
        return (value < 0 && !isZero ? "−" : "") + text
    }

    /// A length in feet, inches and the nearest fraction, the way it reads on a tape.
    public func feetInches(_ inches: Double, withFeet: Bool = true) -> MeasureParts {
        guard inches.isFinite else { return MeasureParts(pieces: [.number("–")]) }
        let denominator = precision.rawValue
        let units = Int((abs(inches) * Double(denominator)).rounded())
        let negative = inches < 0 && units != 0
        let perFoot = 12 * denominator
        let feet = withFeet ? units / perFoot : 0
        let rest = withFeet ? units % perFoot : units
        let whole = rest / denominator
        var top = rest % denominator
        var bottom = denominator
        while top != 0, top % 2 == 0 {
            top /= 2
            bottom /= 2
        }
        var pieces: [MeasureParts.Piece] = []
        if feet > 0 {
            pieces += [.number(String(feet)), .unit("′")]
        }
        if whole > 0 || top == 0 || feet > 0 {
            pieces.append(.number(String(whole)))
        }
        if top != 0 {
            pieces.append(.fraction(String(top), String(bottom)))
        }
        pieces.append(.unit("″"))
        return MeasureParts(negative: negative, pieces: pieces)
    }

    /// Any quantity in one style. Areas and volumes take the nearest sensible unit for the style.
    public func parts(_ quantity: Quantity, style: DisplayStyle) -> MeasureParts {
        let negative = quantity.amount < 0
        func plain(_ value: Double, _ places: Int, _ unit: String?) -> MeasureParts {
            let text = decimal(abs(value), places: places)
            let isZero = !text.contains { $0 != "0" && String($0) != decimalSeparator }
            var pieces: [MeasureParts.Piece] = [.number(text)]
            if let unit { pieces.append(.unit(unit)) }
            return MeasureParts(negative: negative && !isZero, pieces: pieces)
        }
        switch quantity.dimension {
        case 0:
            return plain(quantity.amount, 4, nil)
        case 1:
            switch style {
            case .feetInches: return feetInches(quantity.amount)
            case .inches: return feetInches(quantity.amount, withFeet: false)
            case .decimalFeet: return plain(quantity.value(in: .feet), 3, "ft")
            case .decimalInches: return plain(quantity.amount, 3, "in")
            case .yards: return plain(quantity.value(in: .yards), 3, "yd")
            case .metres: return plain(quantity.value(in: .metres), 3, "m")
            case .centimetres: return plain(quantity.value(in: .centimetres), 1, "cm")
            case .millimetres: return plain(quantity.value(in: .millimetres), 0, "mm")
            }
        case 2:
            switch style {
            case .feetInches, .decimalFeet: return plain(quantity.value(in: .feet), 2, "sq ft")
            case .inches, .decimalInches: return plain(quantity.amount, 1, "sq in")
            case .yards: return plain(quantity.value(in: .yards), 2, "sq yd")
            case .metres: return plain(quantity.value(in: .metres), 3, "m²")
            case .centimetres: return plain(quantity.value(in: .centimetres), 0, "cm²")
            case .millimetres: return plain(quantity.value(in: .millimetres), 0, "mm²")
            }
        default:
            switch style {
            case .feetInches, .decimalFeet: return plain(quantity.value(in: .feet), 2, "cu ft")
            case .inches, .decimalInches: return plain(quantity.amount, 0, "cu in")
            case .yards: return plain(quantity.value(in: .yards), 2, "cu yd")
            case .metres: return plain(quantity.value(in: .metres), 3, "m³")
            case .centimetres: return plain(quantity.value(in: .metres) * 1000, 1, "L")
            case .millimetres: return plain(quantity.value(in: .metres) * 1000, 1, "L")
            }
        }
    }

    /// The headline way to show a quantity in each unit system.
    public func primary(_ quantity: Quantity, system: UnitSystem) -> MeasureParts {
        parts(quantity, style: Self.primaryStyle(for: quantity, system: system))
    }

    public static func primaryStyle(for quantity: Quantity, system: UnitSystem) -> DisplayStyle {
        switch (system, quantity.dimension) {
        case (.imperial, _): return .feetInches
        case (.metric, 1): return .millimetres
        default: return .metres
        }
    }

    /// The same quantity in the other useful units, so nobody needs a convert key.
    /// Never repeats the headline, and a size under a foot is not shown as a sliver of a foot.
    public func alternates(_ quantity: Quantity, system: UnitSystem) -> [MeasureParts] {
        let styles: [DisplayStyle]
        switch (quantity.dimension, system) {
        case (1, .imperial):
            styles = abs(quantity.amount) < 12
                ? [.inches, .decimalInches, .millimetres, .metres]
                : [.inches, .decimalFeet, .millimetres, .metres]
        case (1, .metric): styles = [.metres, .feetInches, .decimalInches]
        case (2, .imperial): styles = [.yards, .inches, .metres]
        case (2, .metric): styles = [.feetInches, .yards]
        case (3, .imperial): styles = [.yards, .metres, .centimetres]
        case (3, .metric): styles = [.centimetres, .feetInches, .yards]
        default: styles = []
        }
        let headline = primary(quantity, system: system)
        return styles.map { parts(quantity, style: $0) }.filter { $0 != headline }
    }

    /// An angle in degrees to one decimal: 33.7°
    public func degrees(_ value: Double) -> MeasureParts {
        MeasureParts(negative: value < 0, pieces: [.number(decimal(abs(value), places: 1)), .unit("°")])
    }
}
