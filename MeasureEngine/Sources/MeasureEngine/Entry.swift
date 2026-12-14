import Foundation

/// One press on the number side of the keypad.
public enum EntryKey: Equatable, Sendable, Codable {
    case digit(Int)
    case point
    /// Marks the number just typed as feet.
    case feet
    /// Marks the number just typed as whole inches.
    case inch
    /// The fraction bar: the number before it is the top, the number after it the bottom.
    case slash
    /// A ready-made fraction of an inch, such as 1/2 or 3/8.
    case fraction(Int, Int)
    /// Marks the number just typed as yards, metres, centimetres or millimetres.
    case unit(LengthUnit)
}

/// A measure as it is being typed, one key at a time: 12 Feet 6 Inch 3 / 8.
/// Keys that make no sense where they are pressed are refused, so the display is always readable.
public struct Entry: Equatable, Sendable {
    public private(set) var keys: [EntryKey] = []

    public init() {}

    public var isEmpty: Bool { keys.isEmpty }

    /// Adds a key. Returns false, and changes nothing, when the key does not fit.
    @discardableResult
    public mutating func press(_ key: EntryKey) -> Bool {
        var state = State(keys)
        guard state.take(key) else { return false }
        keys.append(key)
        return true
    }

    public mutating func backspace() {
        if !keys.isEmpty { keys.removeLast() }
    }

    public mutating func clear() {
        keys.removeAll()
    }

    /// What has been typed, or nil when it is empty or unfinished (a fraction with no bottom).
    public var value: Quantity? {
        State(keys).value
    }

    /// True for a plain number with no unit, such as the 2 in "× 2".
    public var isPlainNumber: Bool {
        value?.dimension == 0
    }

    /// What has been typed, for the display.
    public func parts(decimalSeparator: String = ".") -> MeasureParts {
        State(keys).parts(decimalSeparator: decimalSeparator)
    }

    /// The typing rules, replayed from the keys.
    private struct State {
        enum Stage { case start, afterFeet, afterInch, done }

        var stage = Stage.start
        var feet: String?
        var inches: String?
        var top: String?
        var slashed = false
        var quick: (Int, Int)?
        var unit: LengthUnit?
        /// The number being typed right now.
        var current = ""

        init(_ keys: [EntryKey]) {
            for key in keys { _ = take(key) }
        }

        mutating func take(_ key: EntryKey) -> Bool {
            switch key {
            case .digit(let digit):
                guard stage != .done, (0...9).contains(digit) else { return false }
                if slashed {
                    guard current.count < 3 else { return false }
                    if current.isEmpty && digit == 0 { return false }
                } else {
                    guard current.filter(\.isNumber).count < 9 else { return false }
                    if current == "0" { current = "" }
                }
                current.append(String(digit))
                return true
            case .point:
                guard stage != .done, stage != .afterInch, !slashed, !current.contains(".") else { return false }
                current = current.isEmpty ? "0." : current + "."
                return true
            case .feet:
                guard stage == .start, !slashed, hasNumber else { return false }
                feet = current
                current = ""
                stage = .afterFeet
                return true
            case .inch:
                guard stage == .start || stage == .afterFeet, !slashed, hasNumber else { return false }
                inches = current
                current = ""
                stage = .afterInch
                return true
            case .slash:
                guard stage != .done, !slashed, hasNumber, !current.contains("."), Int(current) != 0 else { return false }
                top = current
                current = ""
                slashed = true
                return true
            case .fraction(let numerator, let denominator):
                guard stage != .done, !slashed, numerator > 0, denominator > numerator else { return false }
                if !current.isEmpty {
                    guard stage != .afterInch, !current.contains(".") else { return false }
                    inches = current
                    current = ""
                }
                quick = (numerator, denominator)
                stage = .done
                return true
            case .unit(let chosen):
                guard stage == .start, !slashed, hasNumber, chosen != .feet, chosen != .inches else { return false }
                unit = chosen
                stage = .done
                return true
            }
        }

        private var hasNumber: Bool {
            !current.isEmpty && current != "0." && Double(current) != nil
        }

        var value: Quantity? {
            var total = 0.0
            if slashed {
                guard let top, let numerator = Double(top), let denominator = Double(current), denominator > 0 else { return nil }
                total += numerator / denominator
            } else if !current.isEmpty {
                guard let number = Double(current) else { return nil }
                switch stage {
                case .start:
                    if let unit { return .length(number, unit) }
                    return .number(number)
                case .afterFeet:
                    total += number
                case .afterInch:
                    // "6 Inch 3" is waiting for its fraction bar.
                    return nil
                case .done:
                    if let unit { return .length(number, unit) }
                }
            } else if stage == .start {
                return nil
            }
            if let feet {
                guard let number = Double(feet) else { return nil }
                total += number * 12
            }
            if let inches {
                guard let number = Double(inches) else { return nil }
                total += number
            }
            if let quick {
                total += Double(quick.0) / Double(quick.1)
            }
            return Quantity(amount: total, dimension: 1)
        }

        func parts(decimalSeparator: String) -> MeasureParts {
            func shown(_ text: String) -> String {
                text.replacingOccurrences(of: ".", with: decimalSeparator)
            }
            var pieces: [MeasureParts.Piece] = []
            if let feet {
                pieces += [.number(shown(feet)), .unit("′")]
            }
            if let inches {
                pieces.append(.number(shown(inches)))
            }
            if slashed {
                pieces.append(.fraction(top ?? "", current))
            } else if !current.isEmpty {
                pieces.append(.number(shown(current)))
            }
            if let quick {
                pieces.append(.fraction(String(quick.0), String(quick.1)))
            }
            if let unit {
                pieces.append(.unit(Self.mark(unit)))
            } else if inches != nil || slashed || quick != nil || (stage == .afterFeet && !current.isEmpty) {
                pieces.append(.unit("″"))
            }
            return MeasureParts(pieces: pieces)
        }

        static func mark(_ unit: LengthUnit) -> String {
            switch unit {
            case .feet: return "′"
            case .inches: return "″"
            case .yards: return "yd"
            case .metres: return "m"
            case .centimetres: return "cm"
            case .millimetres: return "mm"
            }
        }
    }
}
