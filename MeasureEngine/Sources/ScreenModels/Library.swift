import Foundation
import MeasureEngine

/// A job the user chose to keep.
public struct SavedJob: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var date: Date
    public var form: JobForm

    public init(id: UUID = UUID(), name: String, date: Date = Date(), form: JobForm) {
        self.id = id
        self.name = name
        self.date = date
        self.form = form
    }
}

/// Everything the app keeps on the phone: the tape of past sums and the saved jobs.
public struct Library: Codable, Equatable, Sendable {
    /// Newest first.
    public var tape: [TapeLine]
    /// Newest first.
    public var jobs: [SavedJob]

    /// The tape drops its oldest lines past this many.
    public static let tapeLimit = 300

    public init(tape: [TapeLine] = [], jobs: [SavedJob] = []) {
        self.tape = tape
        self.jobs = jobs
    }

    public mutating func record(_ line: TapeLine) {
        tape.insert(line, at: 0)
        if tape.count > Self.tapeLimit {
            tape.removeLast(tape.count - Self.tapeLimit)
        }
    }

    public mutating func removeLine(_ id: UUID) {
        tape.removeAll { $0.id == id }
    }

    public mutating func setNote(_ note: String, on id: UUID) {
        guard let index = tape.firstIndex(where: { $0.id == id }) else { return }
        tape[index].note = String(note.prefix(60))
    }

    /// Saves a job, or replaces the saved copy with the same id.
    public mutating func keep(_ job: SavedJob) {
        jobs.removeAll { $0.id == job.id }
        jobs.insert(job, at: 0)
    }

    public mutating func removeJob(_ id: UUID) {
        jobs.removeAll { $0.id == id }
    }

    // MARK: On disk

    public static func load(from file: URL) -> Library {
        guard let data = try? Data(contentsOf: file) else { return Library() }
        return (try? JSONDecoder().decode(Library.self, from: data)) ?? Library()
    }

    public func save(to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: file, options: .atomic)
    }
}

/// How sums and answers are written out as plain text.
public enum Wording {
    /// A sum on one line: 12′ 6″ + 3′ 4 1/2″
    public static func sum(_ items: [SumItem], system: UnitSystem, formatter: MeasureFormatter) -> String {
        items.map { item in
            switch item {
            case .value(let quantity): return formatter.primary(quantity, system: system).plain
            case .operation(let operation): return operation.symbol
            }
        }
        .joined(separator: " ")
    }

    /// Why a sum could not be done, in plain words. Translated.
    public static func message(for error: MathError) -> String {
        switch error {
        case .unitsDontMatch: return "A length only adds to a length, and an area to an area."
        case .notAMeasure: return "That calculation does not make a measurement."
        case .divideByZero: return "Nothing can be divided by zero."
        }
    }

    /// A job written out for sharing: what was typed, what it came to, and every pencil mark.
    /// - Parameter translate: turns the app's English words into the phone's language.
    public static func cutList(title: String, editor: JobEditor, outcome: JobOutcome, formatter: MeasureFormatter, translate: (String) -> String) -> String {
        var lines = [title, ""]
        for field in editor.fields {
            guard let shown = editor.shown(field, formatter: formatter) else { continue }
            lines.append("\(translate(field.label)): \(shown.plain)")
        }
        lines.append("")
        if let hero = outcome.hero {
            lines.append("\(translate(hero.label)): \(hero.value.plain)")
        }
        for row in outcome.rows {
            lines.append("\(translate(row.label)): \(row.value.plain)")
        }
        if let marksTitle = outcome.marksTitle, !outcome.marks.isEmpty {
            lines.append("")
            lines.append(translate(marksTitle))
            for (index, mark) in outcome.marks.enumerated() {
                lines.append("\(index + 1).  \(mark.plain)")
            }
        }
        if let footnote = outcome.footnote {
            lines.append("")
            lines.append(translate(footnote))
        }
        return lines.joined(separator: "\n")
    }
}
