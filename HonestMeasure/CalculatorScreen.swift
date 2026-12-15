import MeasureEngine
import ScreenModels
import SwiftUI

/// The calculator: the answer up top, as big as it will go, and glove-sized keys underneath.
struct CalculatorScreen: View {
    @Environment(AppModel.self) private var model
    @AppStorage("haptics") private var haptics = true
    var prefs = Prefs()

    @State private var showsSettings = false
    /// Set once the user swaps the unit keys by hand. Until then they follow the units in Settings.
    @State private var metricKeys: Bool?
    @State private var taps = 0
    @State private var refusals = 0

    private var usesMetricKeys: Bool {
        metricKeys ?? (prefs.system == .metric)
    }

    var body: some View {
        GeometryReader { space in
            let stripHeight: CGFloat = usesMetricKeys ? 0 : 54
            let keyHeight = min(68, max(44, (space.size.height - 188 - stripHeight - 50) / 6))
            VStack(spacing: 0) {
                header
                display
                    .frame(maxHeight: .infinity)
                    .padding(.bottom, 12)
                if !usesMetricKeys {
                    FractionStrip(precision: prefs.precision, isOff: isOff, press: press)
                        .padding(.bottom, 8)
                }
                Keypad(rows: PadKey.calculatorRows(metric: usesMetricKeys), keyHeight: keyHeight, isOff: isOff, press: press)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .background(Theme.ground.ignoresSafeArea())
        .sensoryFeedback(trigger: taps) { _, _ in haptics ? .impact(weight: .light) : nil }
        .sensoryFeedback(trigger: refusals) { _, _ in haptics ? .warning : nil }
        .sheet(isPresented: $showsSettings) {
            SettingsScreen()
                .appAppearance()
        }
        .onChange(of: prefs.system) { _, _ in
            metricKeys = nil
        }
    }

    private var header: some View {
        HStack {
            Spacer()
            Button {
                showsSettings = true
            } label: {
                RoundIcon(systemName: "gearshape.fill", size: 17)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(Text("Settings"))
            .accessibilityIdentifier("settingsButton")
        }
        .padding(.top, 6)
    }

    // MARK: Display

    private var display: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Spacer(minLength: 0)
            Text(verbatim: sumLine)
                .font(Theme.body(18))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .truncationMode(.head)
                .frame(minHeight: 24)
                .accessibilityIdentifier("sumLine")
            answer
            footer
                .frame(minHeight: 22, alignment: .top)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .contentShape(Rectangle())
        .contextMenu {
            if let shown {
                Button {
                    UIPasteboard.general.string = prefs.formatter.primary(shown, system: prefs.system).plain
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
            }
        }
    }

    /// The sum so far, on one line above the answer.
    private var sumLine: String {
        let text = Wording.sum(model.calculator.items, system: prefs.system, formatter: prefs.formatter)
        // After equals the line reads as a finished sum.
        if model.calculator.result != nil, !text.isEmpty {
            return text + " ="
        }
        return text
    }

    /// The measure on the display, if it is one.
    private var shown: Quantity? {
        switch model.calculator.showing {
        case .value(let quantity): return quantity
        case .typing(let entry): return entry.value
        case .nothing, .error: return nil
        }
    }

    @ViewBuilder
    private var answer: some View {
        let sizes: [CGFloat] = [88, 72, 58, 46, 36]
        switch model.calculator.showing {
        case .nothing:
            MeasureText(parts: MeasureParts(pieces: [.number("0")]), size: 88, ink: Theme.muted)
                .accessibilityIdentifier("display")
        case .typing(let entry):
            FittedMeasure(parts: entry.parts(decimalSeparator: prefs.formatter.decimalSeparator), sizes: sizes)
                .accessibilityIdentifier("display")
        case .value(let quantity):
            FittedMeasure(parts: prefs.formatter.primary(quantity, system: prefs.system), sizes: sizes)
                .accessibilityIdentifier("display")
        case .error(let problem):
            Text(LocalizedStringKey(Wording.message(for: problem)))
                .font(Theme.body(24, .semibold))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("display")
        }
    }

    /// Under the answer: the same measure in other units, or what to do next.
    @ViewBuilder
    private var footer: some View {
        switch model.calculator.showing {
        case .nothing:
            Text(usesMetricKeys ? LocalizedStringKey("Type a size, then its unit.") : LocalizedStringKey("Type a size, then FEET or INCH."))
                .font(Theme.body(16))
                .foregroundStyle(Theme.muted)
        case .error:
            Text("Press C to start again.")
                .font(Theme.body(16))
                .foregroundStyle(Theme.muted)
        case .typing, .value:
            if let shown, shown.dimension > 0 {
                Text(verbatim: prefs.formatter.alternates(shown, system: prefs.system).map(\.plain).joined(separator: "   ·   "))
                    .font(Theme.body(16, .medium))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityIdentifier("alternates")
            } else {
                Text(verbatim: " ").font(Theme.body(16))
            }
        }
    }

    // MARK: Keys

    /// True for keys that would be refused right now.
    private func isOff(_ key: PadKey) -> Bool {
        guard case .entry(let entryKey) = key else { return false }
        var trial = model.calculator
        return !trial.press(entryKey)
    }

    private func press(_ key: PadKey) {
        var next = model.calculator
        switch key {
        case .entry(let entryKey):
            guard next.press(entryKey) else {
                refusals += 1
                return
            }
        case .operation(let operation):
            next.operation(operation)
        case .backspace:
            next.backspace()
        case .clear:
            next.clear()
        case .negate:
            next.negate()
        case .percent:
            next.percent()
        case .equals:
            model.equals()
            taps += 1
            return
        case .swapUnits(let toMetric):
            metricKeys = toMetric
            taps += 1
            return
        case .next, .hide:
            return
        }
        model.calculator = next
        taps += 1
    }
}
