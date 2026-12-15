import Foundation
import MeasureEngine

// The words in this file ("Rise", "Steps", ...) are in English and double as the keys
// the app looks up to show them in the phone's language.

/// The guided jobs.
public enum JobKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case rightAngle, stairs, concrete, spacing, area

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .rightAngle: return "Right angle and rafter"
        case .stairs: return "Stairs"
        case .concrete: return "Concrete"
        case .spacing: return "Spacing marks"
        case .area: return "Area and sheets"
        }
    }

    public var summary: String {
        switch self {
        case .rightAngle: return "Rise, run, diagonal, pitch and saw angles from any two."
        case .stairs: return "Even steps from floor to floor, with the stringer length."
        case .concrete: return "Slabs, footings and post holes, in volume and in bags."
        case .spacing: return "Balusters, pickets and studs, with every pencil mark."
        case .area: return "Floors and walls: area, sheets, edging and cost."
        }
    }

    /// Free jobs work in full without paying. The rest open with sample sizes until the app is bought.
    public var isFree: Bool { self == .rightAngle }
}

/// One size the user can type into a job.
public struct JobField: Identifiable, Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case length
        /// A plain number, such as inches of rise in 12.
        case number
        case percent
        case degrees
        case money
    }

    public var id: String
    public var label: String
    /// A few words under the label: what to measure, or what the number means.
    public var hint: String
    public var kind: Kind
    public var isOptional: Bool

    public init(id: String, label: String, hint: String = "", kind: Kind = .length, isOptional: Bool = false) {
        self.id = id
        self.label = label
        self.hint = hint
        self.kind = kind
        self.isOptional = isOptional
    }
}

/// A pick between two or three ways of doing a job.
public struct JobChoice: Identifiable, Equatable, Sendable {
    public struct Option: Identifiable, Equatable, Sendable {
        public var id: String
        public var label: String
        /// False for labels that are sizes ("4 × 8 ft") and read the same in every language.
        public var isWord: Bool
    }

    public var id: String
    public var label: String
    public var options: [Option]
}

/// The ids of every field and choice.
public enum JobKey {
    public static let rise = "rise", run = "run", diagonal = "diagonal", pitch = "pitch"
    public static let totalRise = "totalRise", maxRiser = "maxRiser", tread = "tread"
    public static let shape = "shape", slab = "slab", column = "column"
    public static let length = "length", width = "width", thickness = "thickness"
    public static let diameter = "diameter", height = "height", waste = "waste"
    public static let mode = "mode", gaps = "gaps", centres = "centres"
    public static let pieceWidth = "pieceWidth", maxGap = "maxGap", spacing = "spacing"
    public static let depth = "depth", sheet = "sheet", price = "price"
}

/// What has been typed into a job. This is what gets saved.
public struct JobForm: Codable, Equatable, Sendable {
    public var kind: JobKind
    /// Lengths are held in inches. Pitch is held as inches of rise in 12, however it was typed.
    public var values: [String: Quantity]
    public var choices: [String: String]

    public init(kind: JobKind, values: [String: Quantity] = [:], choices: [String: String] = [:]) {
        self.kind = kind
        self.values = values
        self.choices = choices
    }

    /// A new job with the usual starting figures for the unit system.
    public static func blank(_ kind: JobKind, system: UnitSystem) -> JobForm {
        let imperial = system == .imperial
        var form = JobForm(kind: kind)
        switch kind {
        case .rightAngle:
            break
        case .stairs:
            form.values[JobKey.maxRiser] = imperial ? .length(7.75, .inches) : .length(220, .millimetres)
            form.values[JobKey.tread] = imperial ? .length(10, .inches) : .length(250, .millimetres)
        case .concrete:
            form.choices[JobKey.shape] = JobKey.slab
            form.values[JobKey.waste] = .number(10)
        case .spacing:
            form.choices[JobKey.mode] = JobKey.gaps
            form.values[JobKey.maxGap] = imperial ? .length(4, .inches) : .length(99, .millimetres)
            form.values[JobKey.spacing] = imperial ? .length(16, .inches) : .length(400, .millimetres)
        case .area:
            form.values[JobKey.waste] = .number(10)
            form.choices[JobKey.sheet] = SheetSize.standard(for: system)[0].id
        }
        return form
    }

    /// A filled-in example, so a job can be tried before the app is bought.
    public static func sample(_ kind: JobKind, system: UnitSystem) -> JobForm {
        let imperial = system == .imperial
        var form = blank(kind, system: system)
        func set(_ key: String, feet: Double, inches: Double = 0, millimetres: Double) {
            form.values[key] = imperial ? .feet(feet, inches: inches) : .length(millimetres, .millimetres)
        }
        switch kind {
        case .rightAngle:
            set(JobKey.run, feet: 12, millimetres: 3600)
            form.values[JobKey.pitch] = .number(6)
        case .stairs:
            set(JobKey.totalRise, feet: 9, inches: 1.25, millimetres: 2700)
        case .concrete:
            set(JobKey.length, feet: 12, millimetres: 3600)
            set(JobKey.width, feet: 10, millimetres: 3000)
            set(JobKey.thickness, feet: 0, inches: 4, millimetres: 100)
        case .spacing:
            set(JobKey.length, feet: 6, inches: 4.5, millimetres: 1950)
            set(JobKey.pieceWidth, feet: 0, inches: 1.5, millimetres: 41)
        case .area:
            set(JobKey.length, feet: 14, inches: 6, millimetres: 4400)
            set(JobKey.width, feet: 11, inches: 3, millimetres: 3400)
        }
        return form
    }

    public func choice(_ key: String, default fallback: String) -> String {
        choices[key] ?? fallback
    }

    public func choiceGroups(system: UnitSystem) -> [JobChoice] {
        func word(_ id: String, _ label: String) -> JobChoice.Option {
            JobChoice.Option(id: id, label: label, isWord: true)
        }
        switch kind {
        case .rightAngle, .stairs:
            return []
        case .concrete:
            return [JobChoice(id: JobKey.shape, label: "Shape", options: [word(JobKey.slab, "Slab or footing"), word(JobKey.column, "Round column")])]
        case .spacing:
            return [JobChoice(id: JobKey.mode, label: "Lay out by", options: [word(JobKey.gaps, "Equal gaps"), word(JobKey.centres, "On center")])]
        case .area:
            let sheets = SheetSize.standard(for: system).map { JobChoice.Option(id: $0.id, label: $0.id, isWord: false) }
            return [JobChoice(id: JobKey.sheet, label: "Sheet size", options: sheets)]
        }
    }

    /// The fields on show, which depend on the choices made.
    public func fields(system: UnitSystem) -> [JobField] {
        let imperial = system == .imperial
        switch kind {
        case .rightAngle:
            return [
                JobField(id: JobKey.rise, label: "Rise", hint: "Straight up"),
                JobField(id: JobKey.run, label: "Run", hint: "Along the level"),
                JobField(id: JobKey.diagonal, label: "Diagonal", hint: "The rafter or brace"),
                imperial
                    ? JobField(id: JobKey.pitch, label: "Pitch", hint: "Inches of rise in 12", kind: .number)
                    : JobField(id: JobKey.pitch, label: "Pitch", hint: "Degrees from level", kind: .degrees),
            ]
        case .stairs:
            return [
                JobField(id: JobKey.totalRise, label: "Total rise", hint: "Finished floor to finished floor"),
                JobField(id: JobKey.maxRiser, label: "Tallest step allowed", hint: "From your building rules"),
                JobField(id: JobKey.tread, label: "Tread depth", hint: "Front to back of one step"),
            ]
        case .concrete:
            let waste = JobField(id: JobKey.waste, label: "Extra for waste", kind: .percent, isOptional: true)
            if choice(JobKey.shape, default: JobKey.slab) == JobKey.column {
                return [
                    JobField(id: JobKey.diameter, label: "Diameter", hint: "Across the hole or form"),
                    JobField(id: JobKey.height, label: "Depth", hint: "Top to bottom"),
                    waste,
                ]
            }
            return [
                JobField(id: JobKey.length, label: "Length"),
                JobField(id: JobKey.width, label: "Width"),
                JobField(id: JobKey.thickness, label: "Thickness"),
                waste,
            ]
        case .spacing:
            if choice(JobKey.mode, default: JobKey.gaps) == JobKey.centres {
                return [
                    JobField(id: JobKey.length, label: "Length", hint: "End to end"),
                    JobField(id: JobKey.spacing, label: "Spacing", hint: "Center to center"),
                ]
            }
            return [
                JobField(id: JobKey.length, label: "Opening", hint: "Post to post"),
                JobField(id: JobKey.pieceWidth, label: "Width of one piece", hint: "A baluster or picket"),
                JobField(id: JobKey.maxGap, label: "Widest gap allowed", hint: "From your building rules"),
            ]
        case .area:
            return [
                JobField(id: JobKey.length, label: "Length"),
                JobField(id: JobKey.width, label: "Width"),
                JobField(id: JobKey.depth, label: "Depth", hint: "For fill, gravel or a topping", isOptional: true),
                JobField(id: JobKey.waste, label: "Extra for waste", kind: .percent, isOptional: true),
                JobField(id: JobKey.price, label: "Price", hint: imperial ? "For one square foot" : "For one square meter", kind: .money, isOptional: true),
            ]
        }
    }

    /// A length that has been typed, in inches. Zero and below count as not typed.
    func length(_ key: String) -> Double? {
        guard let value = values[key], value.dimension == 1, value.amount > 0, value.amount.isFinite else { return nil }
        return value.amount
    }

    func number(_ key: String) -> Double? {
        guard let value = values[key], value.dimension == 0, value.amount > 0, value.amount.isFinite else { return nil }
        return value.amount
    }
}
