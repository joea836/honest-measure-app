import MeasureEngine
import Observation
import ScreenModels
import SwiftUI

/// What the app was started with. Tests start it with switches so every run begins the same way.
enum AppLaunch {
    static let isUITesting = UserDefaults.standard.bool(forKey: "uiTesting")
    /// "-demo YES" fills the tape and saves a job, for screenshots.
    static let wantsDemo = UserDefaults.standard.bool(forKey: "demo")
    /// "-proUnlocked YES" opens every job, as if the app had been bought.
    static let startsUnlocked = UserDefaults.standard.bool(forKey: "proUnlocked")
    /// "-previewWidget YES" shows the widgets on a test page instead of the app.
    static let previewsWidget = UserDefaults.standard.bool(forKey: "previewWidget")
}

enum AppTab: Hashable {
    case calculator, jobs, tape
}

/// The settings every screen reads: which units, and how fine to round fractions.
struct Prefs: DynamicProperty {
    @AppStorage("unitSystem") private var systemRaw = Prefs.regionSystem.rawValue
    @AppStorage("precision") private var precisionRaw = FractionPrecision.sixteenth.rawValue
    @Environment(\.locale) private var locale

    /// Feet and inches where the phone's region measures that way, metric everywhere else.
    static var regionSystem: UnitSystem {
        Locale.current.measurementSystem == .us ? .imperial : .metric
    }

    var system: UnitSystem {
        UnitSystem(rawValue: systemRaw) ?? .imperial
    }

    var precision: FractionPrecision {
        FractionPrecision(rawValue: precisionRaw) ?? .sixteenth
    }

    var formatter: MeasureFormatter {
        MeasureFormatter(precision: precision, decimalSeparator: locale.decimalSeparator ?? ".")
    }
}

/// The one copy of everything the screens share: the sum in progress, the tape and the saved jobs.
@MainActor
@Observable
final class AppModel {
    var calculator = Calculator()
    var tab = AppTab.calculator
    /// The screens open on the Jobs tab, so a widget link can go straight to a job.
    var jobsPath: [JobRoute] = []
    private(set) var library: Library
    /// Nil in tests, which keep nothing between runs.
    private let file: URL?

    init() {
        if AppLaunch.isUITesting {
            file = nil
            library = AppLaunch.wantsDemo ? AppModel.demoLibrary() : Library()
        } else {
            let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            file = folder?.appendingPathComponent("library.json")
            library = file.map { Library.load(from: $0) } ?? Library()
        }
    }

    private func changeLibrary(_ change: (inout Library) -> Void) {
        change(&library)
        if let file {
            try? library.save(to: file)
        }
        updateWidget()
    }

    // MARK: Widget

    /// The newest tape line, written the way this person has chosen to see measures.
    func widgetSnapshot() -> WidgetSnapshot {
        let defaults = UserDefaults.standard
        let system = defaults.string(forKey: "unitSystem").flatMap(UnitSystem.init(rawValue:)) ?? Prefs.regionSystem
        let precision = FractionPrecision(rawValue: defaults.integer(forKey: "precision")) ?? .sixteenth
        return WidgetSnapshot(
            line: library.tape.first,
            system: system,
            precision: precision,
            decimalSeparator: Locale.current.decimalSeparator ?? "."
        )
    }

    /// Hands the widget what it shows. Tests keep the real widget out of it.
    func updateWidget() {
        guard !AppLaunch.isUITesting else { return }
        widgetSnapshot().save()
    }

    /// Follows a link from the widget: to the calculator, or straight into a job.
    func open(_ url: URL) {
        switch WidgetLink.target(of: url) {
        case .calculator:
            tab = .calculator
        case .job(let kind):
            jobsPath = [.new(kind)]
            tab = .jobs
        case nil:
            break
        }
    }

    // MARK: Calculator

    /// Finishes the sum and keeps it on the tape.
    func equals() {
        if let line = calculator.equals() {
            changeLibrary { $0.record(line) }
        }
    }

    /// Puts a measure on the calculator's display and goes there.
    func use(_ quantity: Quantity) {
        calculator.load(quantity)
        tab = .calculator
    }

    // MARK: Tape and saved jobs

    func removeLine(_ id: UUID) {
        changeLibrary { $0.removeLine(id) }
    }

    func setNote(_ note: String, on id: UUID) {
        changeLibrary { $0.setNote(note.trimmingCharacters(in: .whitespacesAndNewlines), on: id) }
    }

    func clearTape() {
        changeLibrary { $0.tape = [] }
    }

    func keep(_ job: SavedJob) {
        changeLibrary { $0.keep(job) }
    }

    func removeJob(_ id: UUID) {
        changeLibrary { $0.removeJob(id) }
    }

    // MARK: Example data for screenshots

    private static func demoLibrary() -> Library {
        let now = Date()
        func line(_ minutesAgo: Double, _ items: [SumItem], _ result: Quantity, _ note: String = "") -> TapeLine {
            TapeLine(date: now.addingTimeInterval(-minutesAgo * 60), items: items, result: result, note: note)
        }
        return Library(
            tape: [
                line(4, [.value(.feet(12, inches: 6.5)), .operation(.add), .value(.feet(3, inches: 4.75))], .feet(15, inches: 11.25), "Kitchen wall"),
                line(21, [.value(.feet(14, inches: 6)), .operation(.multiply), .value(.feet(11, inches: 3))], Quantity(amount: 174 * 135, dimension: 2), "Living room floor"),
                line(58, [.value(.feet(8)), .operation(.divide), .value(.number(5))], .feet(1, inches: 7.2)),
                line(190, [.value(.feet(20)), .operation(.subtract), .value(.feet(0, inches: 3.5))], .feet(19, inches: 8.5), "Fascia"),
            ],
            jobs: [
                SavedJob(name: "Back door steps", date: now.addingTimeInterval(-3600), form: .sample(.stairs, system: .imperial)),
                SavedJob(name: "Deck rail, long side", date: now.addingTimeInterval(-86_400), form: .sample(.spacing, system: .imperial)),
                SavedJob(name: "Garage slab", date: now.addingTimeInterval(-172_800), form: .sample(.concrete, system: .imperial)),
                SavedJob(name: "Shed roof", date: now.addingTimeInterval(-259_200), form: .sample(.rightAngle, system: .imperial)),
            ]
        )
    }
}
