import Foundation

public enum Operation: String, Codable, Sendable, CaseIterable {
    case add, subtract, multiply, divide

    public var symbol: String {
        switch self {
        case .add: return "+"
        case .subtract: return "−"
        case .multiply: return "×"
        case .divide: return "÷"
        }
    }

    func apply(_ left: Quantity, _ right: Quantity) throws -> Quantity {
        switch self {
        case .add: return try left.adding(right)
        case .subtract: return try left.subtracting(right)
        case .multiply: return try left.multiplied(by: right)
        case .divide: return try left.divided(by: right)
        }
    }
}

/// One step of a sum as the tape shows it.
public enum SumItem: Equatable, Sendable, Codable {
    case value(Quantity)
    case operation(Operation)
}

/// A finished sum: what was typed and what it came to.
public struct TapeLine: Equatable, Sendable, Codable, Identifiable {
    public var id: UUID
    public var date: Date
    public var items: [SumItem]
    public var result: Quantity
    /// A word or two the user adds: "kitchen wall".
    public var note: String

    public init(id: UUID = UUID(), date: Date = Date(), items: [SumItem], result: Quantity, note: String = "") {
        self.id = id
        self.date = date
        self.items = items
        self.result = result
        self.note = note
    }
}

/// The calculator behind the keypad. Works left to right, like a site calculator:
/// 12′ 6″ + 3′ 4″ × 2 = means (12′ 6″ + 3′ 4″) × 2.
public struct Calculator: Equatable, Sendable {
    public private(set) var entry = Entry()
    /// A value put in whole (from the tape, or a percentage) instead of being typed.
    public private(set) var loaded: Quantity?
    public private(set) var total: Quantity?
    public private(set) var pending: Operation?
    /// The answer on show after equals.
    public private(set) var result: Quantity?
    public private(set) var error: MathError?
    /// The sum so far, for the small line above the answer.
    public private(set) var items: [SumItem] = []

    public init() {}

    /// What the next operation would use: the typed entry or the loaded value.
    public var operand: Quantity? {
        loaded ?? entry.value
    }

    /// True when a number is part-typed but not usable yet, such as "3/".
    public var entryIsUnfinished: Bool {
        loaded == nil && !entry.isEmpty && entry.value == nil
    }

    /// What the big display shows.
    public enum Showing: Equatable, Sendable {
        case nothing
        case typing(Entry)
        case value(Quantity)
        case error(MathError)
    }

    public var showing: Showing {
        if let error { return .error(error) }
        if let loaded { return .value(loaded) }
        if !entry.isEmpty { return .typing(entry) }
        if let result { return .value(result) }
        if let total { return .value(total) }
        return .nothing
    }

    @discardableResult
    public mutating func press(_ key: EntryKey) -> Bool {
        startFreshIfFinished()
        loaded = nil
        return entry.press(key)
    }

    public mutating func backspace() {
        if error != nil {
            clearAll()
        } else if loaded != nil {
            loaded = nil
        } else {
            entry.backspace()
        }
    }

    /// Clears what is being typed; a second press clears the whole sum.
    public mutating func clear() {
        if error != nil || (entry.isEmpty && loaded == nil) {
            clearAll()
        } else {
            entry.clear()
            loaded = nil
        }
    }

    public mutating func clearAll() {
        self = Calculator()
    }

    /// Puts a whole value on the display, ready to use in a sum.
    public mutating func load(_ quantity: Quantity) {
        startFreshIfFinished()
        entry.clear()
        loaded = quantity
    }

    public mutating func negate() {
        guard error == nil else { return }
        if let value = operand {
            entry.clear()
            loaded = value.negated
        } else if let answer = result, pending == nil {
            result = nil
            items = []
            loaded = answer.negated
        }
    }

    /// Turns the number just typed into a percentage of the running total (for + and −),
    /// or into a fraction of one (for × and ÷): 80 + 10 % = 88.
    public mutating func percent() {
        guard error == nil, let value = operand, value.dimension == 0 else { return }
        entry.clear()
        if let total, pending == .add || pending == .subtract {
            loaded = total.scaled(by: value.amount / 100)
        } else {
            loaded = .number(value.amount / 100)
        }
    }

    public mutating func operation(_ next: Operation) {
        guard error == nil, !entryIsUnfinished else { return }
        if let value = operand {
            if let running = total, let pending {
                guard let combined = combine(running, pending, value) else { return }
                total = combined
            } else {
                total = value
                items = []
            }
            items.append(.value(value))
            entry.clear()
            loaded = nil
        } else if let answer = result {
            total = answer
            items = [.value(answer)]
        } else if total == nil {
            return
        } else if case .operation = items.last {
            items.removeLast()
        }
        result = nil
        pending = next
        items.append(.operation(next))
    }

    /// Finishes the sum. Returns the line for the tape when there was a real sum to record.
    @discardableResult
    public mutating func equals(now: Date = Date()) -> TapeLine? {
        guard error == nil, !entryIsUnfinished else { return nil }
        guard let value = operand else { return nil }
        guard let running = total, let pending else {
            // A lone value: show it as an answer, so it appears in every unit.
            result = value
            items = []
            entry.clear()
            loaded = nil
            return nil
        }
        guard let combined = combine(running, pending, value) else { return nil }
        var sum = items
        sum.append(.value(value))
        result = combined
        total = nil
        self.pending = nil
        entry.clear()
        loaded = nil
        items = sum
        return TapeLine(date: now, items: sum, result: combined)
    }

    private func combineResult(_ left: Quantity, _ operation: Operation, _ right: Quantity) -> Result<Quantity, MathError> {
        do {
            let value = try operation.apply(left, right)
            guard value.amount.isFinite else { return .failure(.divideByZero) }
            return .success(value)
        } catch let problem as MathError {
            return .failure(problem)
        } catch {
            return .failure(.notAMeasure)
        }
    }

    private mutating func combine(_ left: Quantity, _ operation: Operation, _ right: Quantity) -> Quantity? {
        switch combineResult(left, operation, right) {
        case .success(let value):
            return value
        case .failure(let problem):
            error = problem
            return nil
        }
    }

    /// After an answer or an error, the next number starts a new sum.
    private mutating func startFreshIfFinished() {
        if error != nil {
            clearAll()
        } else if result != nil, pending == nil {
            result = nil
            items = []
        }
    }
}
