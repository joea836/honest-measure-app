import MeasureEngine
import ScreenModels
import SwiftUI
import WidgetKit

// What the widgets look like. Kept apart from WidgetKit's plumbing, so the app can draw the same
// faces on a test screen and the cloud test run can photograph them.

/// The widget's own colours: always the night look, like the app icon.
enum Face {
    private static func shade(_ red: Double, _ green: Double, _ blue: Double) -> Color {
        Color(red: red / 255, green: green / 255, blue: blue / 255)
    }

    static let ground = shade(14, 15, 17)
    static let surface = shade(38, 40, 45)
    static let text = shade(244, 244, 240)
    static let muted = shade(185, 187, 180)
    static let accent = shade(232, 255, 58)
    static let onAccent = shade(14, 15, 17)
}

/// The jobs the wide widget jumps into. Stairs and rafters are the two worked out most on site.
private let quickJobs: [(JobKind, LocalizedStringKey)] = [
    (.stairs, "STAIRS"),
    (.rightAngle, "RAFTER"),
    (.concrete, "CONCRETE"),
]

/// A short yellow tick, like the inch marks on a tape, ahead of a small capital label.
private struct FaceLabel: View {
    let text: LocalizedStringKey

    var body: some View {
        HStack(spacing: 6) {
            Capsule()
                .fill(Face.accent)
                .frame(width: 3, height: 12)
            Text(text)
                .font(Theme.label(13))
                .tracking(0.6)
                .foregroundStyle(Face.muted)
                .lineLimit(1)
        }
    }
}

/// The newest answer on the tape: the measure big, then its note and the sum that made it.
private struct LastAnswer: View {
    let snapshot: WidgetSnapshot
    let largest: CGFloat

    var body: some View {
        if let answer = snapshot.answer, let line = snapshot.line {
            VStack(alignment: .leading, spacing: 4) {
                FaceLabel(text: "LAST ANSWER")
                Spacer(minLength: 0)
                ViewThatFits(in: .horizontal) {
                    ForEach([largest, largest * 0.82, largest * 0.68, largest * 0.56], id: \.self) { size in
                        MeasureText(parts: answer, size: size, ink: Face.accent, markInk: Face.accent)
                    }
                }
                .accessibilityIdentifier("widget-answer")
                if !line.note.isEmpty {
                    Text(verbatim: line.note)
                        .font(Theme.body(14, .semibold))
                        .foregroundStyle(Face.text)
                        .lineLimit(1)
                }
                if let sum = snapshot.sum {
                    Text(Theme.tightText(sum, size: 12))
                        .font(Theme.body(12))
                        .foregroundStyle(Face.muted)
                        .lineLimit(line.note.isEmpty ? 2 : 1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                FaceLabel(text: "HONEST CALC")
                Spacer(minLength: 0)
                Image(systemName: "plus.forwardslash.minus")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Face.accent)
                Text("Tap to measure")
                    .font(Theme.display(24))
                    .foregroundStyle(Face.text)
                    .lineLimit(1)
                Text("Answers you finish with = show here.")
                    .font(Theme.body(12))
                    .foregroundStyle(Face.muted)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityIdentifier("widget-empty")
        }
    }
}

/// Home Screen, small: the last answer. A tap opens the calculator.
struct SmallFace: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        LastAnswer(snapshot: snapshot, largest: 44)
            .environment(\.colorScheme, .dark)
    }
}

/// Home Screen, wide: the last answer, and buttons straight into three jobs.
struct MediumFace: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        HStack(spacing: 14) {
            Link(destination: WidgetLink.calculator) {
                LastAnswer(snapshot: snapshot, largest: 48)
            }
            VStack(spacing: 6) {
                ForEach(quickJobs, id: \.0) { kind, title in
                    Link(destination: WidgetLink.job(kind)) {
                        HStack(spacing: 0) {
                            Text(title)
                                .font(Theme.display(19))
                                .foregroundStyle(Face.text)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Face.accent)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Face.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .accessibilityIdentifier("widget-job-\(kind.rawValue)")
                }
            }
            .frame(width: 132)
        }
        .environment(\.colorScheme, .dark)
    }
}

/// Lock Screen, wide: the last answer in the system's own Lock Screen colour.
struct RectangularFace: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let answer = snapshot.answer, let line = snapshot.line {
                Group {
                    if line.note.isEmpty {
                        Text("LAST ANSWER")
                    } else {
                        Text(verbatim: line.note.uppercased())
                    }
                }
                .font(Theme.label(13))
                .lineLimit(1)
                .widgetAccentable()
                ViewThatFits(in: .horizontal) {
                    ForEach([CGFloat(30), 25, 21], id: \.self) { size in
                        MeasureText(parts: answer, size: size, ink: .primary, markInk: .primary)
                    }
                }
            } else {
                Text("HONEST CALC")
                    .font(Theme.label(13))
                    .widgetAccentable()
                Text("Tap to measure")
                    .font(Theme.display(24))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Lock Screen, round: one tap to the calculator.
struct CircularFace: View {
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -2) {
                Text(verbatim: "′ ″")
                    .font(Theme.display(26))
                Text(verbatim: "CALC")
                    .font(Theme.label(10))
            }
        }
        .accessibilityLabel(Text("Open the calculator"))
    }
}
