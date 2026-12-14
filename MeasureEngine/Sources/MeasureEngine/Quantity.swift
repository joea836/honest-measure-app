import Foundation

/// A unit of length the keypad can enter or the screen can show.
public enum LengthUnit: String, Codable, Sendable, CaseIterable {
    case feet, inches, yards, metres, centimetres, millimetres

    /// How many inches one of these is.
    public var inches: Double {
        switch self {
        case .feet: return 12
        case .inches: return 1
        case .yards: return 36
        case .metres: return 1000 / 25.4
        case .centimetres: return 10 / 25.4
        case .millimetres: return 1 / 25.4
        }
    }
}

/// Feet and inches, or metres and millimetres.
public enum UnitSystem: String, Codable, Sendable, CaseIterable {
    case imperial, metric
}

public enum MathError: Error, Equatable, Sendable {
    /// Adding a length to an area, or a plain number to a length.
    case unitsDontMatch
    /// Length × length × length × length, or a number ÷ a length.
    case notAMeasure
    case divideByZero
}

/// A number with a kind: a plain number, a length, an area or a volume.
/// Held in inches (or square inches, or cubic inches) whatever it was typed in.
public struct Quantity: Equatable, Sendable, Codable {
    /// The amount in inches raised to `dimension`.
    public var amount: Double
    /// 0 plain number, 1 length, 2 area, 3 volume.
    public var dimension: Int

    public init(amount: Double, dimension: Int) {
        self.amount = amount
        self.dimension = dimension
    }

    public static func number(_ value: Double) -> Quantity {
        Quantity(amount: value, dimension: 0)
    }

    public static func length(_ value: Double, _ unit: LengthUnit) -> Quantity {
        Quantity(amount: value * unit.inches, dimension: 1)
    }

    public static func feet(_ feet: Double, inches: Double = 0) -> Quantity {
        Quantity(amount: feet * 12 + inches, dimension: 1)
    }

    public static func area(_ value: Double, _ unit: LengthUnit) -> Quantity {
        Quantity(amount: value * unit.inches * unit.inches, dimension: 2)
    }

    public static func volume(_ value: Double, _ unit: LengthUnit) -> Quantity {
        Quantity(amount: value * unit.inches * unit.inches * unit.inches, dimension: 3)
    }

    /// The amount counted in `unit` (or square or cubic `unit`, to match the dimension).
    public func value(in unit: LengthUnit) -> Double {
        amount / pow(unit.inches, Double(dimension))
    }

    public var isLength: Bool { dimension == 1 }
    public var negated: Quantity { Quantity(amount: -amount, dimension: dimension) }

    public func adding(_ other: Quantity) throws -> Quantity {
        guard dimension == other.dimension else { throw MathError.unitsDontMatch }
        return Quantity(amount: amount + other.amount, dimension: dimension)
    }

    public func subtracting(_ other: Quantity) throws -> Quantity {
        guard dimension == other.dimension else { throw MathError.unitsDontMatch }
        return Quantity(amount: amount - other.amount, dimension: dimension)
    }

    public func multiplied(by other: Quantity) throws -> Quantity {
        guard dimension + other.dimension <= 3 else { throw MathError.notAMeasure }
        return Quantity(amount: amount * other.amount, dimension: dimension + other.dimension)
    }

    public func divided(by other: Quantity) throws -> Quantity {
        guard other.amount != 0 else { throw MathError.divideByZero }
        guard dimension - other.dimension >= 0 else { throw MathError.notAMeasure }
        return Quantity(amount: amount / other.amount, dimension: dimension - other.dimension)
    }

    /// The plain number times this (a length stays a length).
    public func scaled(by factor: Double) -> Quantity {
        Quantity(amount: amount * factor, dimension: dimension)
    }
}
