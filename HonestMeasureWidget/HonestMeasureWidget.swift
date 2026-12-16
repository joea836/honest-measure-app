import SwiftUI
import WidgetKit

@main
struct HonestMeasureWidgets: WidgetBundle {
    var body: some Widget {
        LastAnswerWidget()
    }
}

/// One widget: the last answer on the Home Screen and Lock Screen, with quick ways into the app.
struct LastAnswerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LastAnswerWidget", provider: TapeTimeline()) { entry in
            LastAnswerView(entry: entry)
        }
        .configurationDisplayName("Last answer")
        .description("Your last answer from the tape, with one tap into the calculator or a job.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

struct TapeEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct LastAnswerView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TapeEntry

    var body: some View {
        switch family {
        case .systemMedium:
            MediumFace(snapshot: entry.snapshot)
                .containerBackground(Face.ground, for: .widget)
        case .accessoryRectangular:
            RectangularFace(snapshot: entry.snapshot)
                .containerBackground(.clear, for: .widget)
                .widgetURL(WidgetLink.calculator)
        case .accessoryCircular:
            CircularFace()
                .containerBackground(.clear, for: .widget)
                .widgetURL(WidgetLink.calculator)
        default:
            SmallFace(snapshot: entry.snapshot)
                .containerBackground(Face.ground, for: .widget)
                .widgetURL(WidgetLink.calculator)
        }
    }
}

/// The tape only changes inside the app, and the app asks for a redraw when it does,
/// so the widget never needs to wake up by itself.
struct TapeTimeline: TimelineProvider {
    func placeholder(in context: Context) -> TapeEntry {
        TapeEntry(date: Date(), snapshot: .load())
    }

    func getSnapshot(in context: Context, completion: @escaping (TapeEntry) -> Void) {
        completion(TapeEntry(date: Date(), snapshot: .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TapeEntry>) -> Void) {
        completion(Timeline(entries: [TapeEntry(date: Date(), snapshot: .load())], policy: .never))
    }
}
