import Foundation
import MeasureEngine

/// Typing sizes into a job with the keypad, one field at a time.
public struct JobEditor: Equatable, Sendable {
    public var form: JobForm
    public var system: UnitSystem
    /// The field the keypad is typing into, if any.
    public private(set) var activeField: String?
    /// What has been typed into the active field since it was picked.
    public private(set) var entry = Entry()

    public init(form: JobForm, system: UnitSystem) {
        self.form = form
        self.system = system
    }

    public var fields: [JobField] { form.fields(system: system) }

    public var active: JobField? {
        fields.first { $0.id == activeField }
    }

    public mutating func activate(_ id: String?) {
        activeField = fields.contains { $0.id == id } ? id : nil
        entry.clear()
    }

    /// Whether a key means anything in the active field. Plain-number fields take digits only.
    public func allows(_ key: EntryKey) -> Bool {
        guard let field = active else { return false }
        if field.kind == .length { return true }
        switch key {
        case .digit, .point: return true
        default: return false
        }
    }

    @discardableResult
    public mutating func press(_ key: EntryKey) -> Bool {
        guard let field = active, allows(key), entry.press(key) else { return false }
        commit(field)
        return true
    }

    /// Rubs out the last key. With nothing typed, it empties the field.
    public mutating func backspace() {
        guard let field = active else { return }
        if entry.isEmpty {
            form.values[field.id] = nil
            return
        }
        entry.backspace()
        if entry.isEmpty {
            form.values[field.id] = nil
        } else {
            commit(field)
        }
    }

    public mutating func clearField() {
        guard let field = active else { return }
        entry.clear()
        form.values[field.id] = nil
    }

    /// Moves to the next field, or puts the keypad away after the last one.
    public mutating func advance() {
        let all = fields
        guard let index = all.firstIndex(where: { $0.id == activeField }) else { return }
        activate(index + 1 < all.count ? all[index + 1].id : nil)
    }

    public mutating func choose(_ option: String, for choice: String) {
        form.choices[choice] = option
        if active == nil { activate(nil) }
    }

    /// Stores what has been typed so far. A half-typed fraction leaves the last good value in place.
    private mutating func commit(_ field: JobField) {
        guard let typed = entry.value else { return }
        switch field.kind {
        case .length:
            if typed.dimension == 1 {
                form.values[field.id] = typed
            } else {
                // A bare number is inches, or millimetres in metric.
                form.values[field.id] = .length(typed.amount, system == .imperial ? .inches : .millimetres)
            }
        case .number, .percent, .money:
            guard typed.dimension == 0 else { return }
            form.values[field.id] = typed
        case .degrees:
            guard typed.dimension == 0 else { return }
            if typed.amount > 0, typed.amount < 90 {
                form.values[field.id] = .number(tan(typed.amount * .pi / 180) * 12)
            } else {
                form.values[field.id] = nil
            }
        }
    }

    /// What a field shows: the keys as typed while it is being typed, the stored size otherwise.
    public func shown(_ field: JobField, formatter: MeasureFormatter) -> MeasureParts? {
        if field.id == activeField, !entry.isEmpty {
            var parts = entry.parts(decimalSeparator: formatter.decimalSeparator)
            switch field.kind {
            case .percent: parts.pieces.append(.unit("%"))
            case .degrees: parts.pieces.append(.unit("°"))
            case .length:
                // Show which unit a bare number will be taken as.
                if entry.isPlainNumber { parts.pieces.append(.unit(system == .imperial ? "″" : "mm")) }
            case .number, .money: break
            }
            return parts
        }
        guard let value = form.values[field.id] else { return nil }
        switch field.kind {
        case .length:
            return formatter.primary(value, system: system)
        case .number:
            return MeasureParts(pieces: [.number(formatter.decimal(value.amount, places: 3))])
        case .percent:
            return MeasureParts(pieces: [.number(formatter.decimal(value.amount, places: 1)), .unit("%")])
        case .money:
            return MeasureParts(pieces: [.number(formatter.decimal(value.amount, places: 2))])
        case .degrees:
            return formatter.degrees(atan(value.amount / 12) * 180 / .pi)
        }
    }
}
