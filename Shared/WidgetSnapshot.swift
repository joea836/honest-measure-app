import Foundation
import MeasureEngine
import ScreenModels
import WidgetKit

/// What the widgets show: the newest line on the tape, and how this person likes measures written.
/// The app writes it into the App Group that it shares with the widget each time the tape changes.
struct WidgetSnapshot: Codable, Equatable {
    var line: TapeLine?
    var system: UnitSystem
    var precision: FractionPrecision
    var decimalSeparator: String

    static let groupID = "group.uk.co.strawberryworks.honestmeasure"
    private static let key = "widgetSnapshot"

    private static var shared: UserDefaults {
        UserDefaults(suiteName: groupID) ?? .standard
    }

    var formatter: MeasureFormatter {
        MeasureFormatter(precision: precision, decimalSeparator: decimalSeparator)
    }

    /// The answer, in the person's own units.
    var answer: MeasureParts? {
        line.map { formatter.primary($0.result, system: system) }
    }

    /// The sum that gave the answer: 12′ 6 1/2″ + 3′ 4 3/4″ =
    var sum: String? {
        line.map { Wording.sum($0.items, system: system, formatter: formatter) + " =" }
    }

    static func load() -> WidgetSnapshot {
        if let data = shared.data(forKey: key),
           let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
            return snapshot
        }
        return WidgetSnapshot(line: nil, system: .imperial, precision: .sixteenth, decimalSeparator: ".")
    }

    /// Saves it for the widget, and asks the widget to redraw only when something it shows has changed.
    func save() {
        guard self != Self.load(), let data = try? JSONEncoder().encode(self) else { return }
        Self.shared.set(data, forKey: Self.key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// Where a tap on the widget leads. The app opens these links.
enum WidgetLink {
    static let scheme = "honestmeasure"

    static let calculator = URL(string: "\(scheme)://calculator")!

    static func job(_ kind: JobKind) -> URL {
        URL(string: "\(scheme)://job/\(kind.rawValue)")!
    }

    enum Target: Equatable {
        case calculator
        case job(JobKind)
    }

    static func target(of url: URL) -> Target? {
        guard url.scheme == scheme else { return nil }
        switch url.host {
        case "calculator":
            return .calculator
        case "job":
            let name = url.pathComponents.dropFirst().first ?? ""
            return JobKind(rawValue: name).map(Target.job)
        default:
            return nil
        }
    }
}
