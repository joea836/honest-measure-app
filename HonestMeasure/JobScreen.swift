import MeasureEngine
import ScreenModels
import SwiftUI

/// One guided job: a drawing that follows the sizes as they are typed, the sizes, and the answers.
struct JobScreen: View {
    let kind: JobKind

    @Environment(AppModel.self) private var model
    @Environment(Shop.self) private var shop
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("haptics") private var haptics = true
    private var prefs = Prefs()

    @State private var editor: JobEditor
    /// Set once the job has been saved, so saving again updates the same one.
    @State private var savedID: UUID?
    @State private var savedName: String
    @State private var metricKeys: Bool?
    @State private var showsUpgrade = false
    @State private var asksName = false
    @State private var nameDraft = ""
    @State private var notice: UndoOffer?
    @State private var taps = 0
    @State private var refusals = 0

    init(kind: JobKind, saved: SavedJob?) {
        self.kind = kind
        let stored = UserDefaults.standard.string(forKey: "unitSystem") ?? ""
        let system = UnitSystem(rawValue: stored) ?? Prefs.regionSystem
        _editor = State(initialValue: JobEditor(form: saved?.form ?? .blank(kind, system: system), system: system))
        _savedID = State(initialValue: saved?.id)
        _savedName = State(initialValue: saved?.name ?? "")
    }

    /// Paid jobs show sample sizes, and cannot be typed into, until the app is bought.
    private var isLocked: Bool {
        !kind.isFree && !shop.isPro
    }

    /// What is on show: the user's own sizes, or the sample while the job is locked.
    private var working: JobEditor {
        isLocked ? JobEditor(form: .sample(kind, system: prefs.system), system: prefs.system) : editor
    }

    private var usesMetricKeys: Bool {
        metricKeys ?? (prefs.system == .metric)
    }

    private func money(_ amount: Double) -> String {
        amount.formatted(.currency(code: locale.currency?.identifier ?? "USD"))
    }

    var body: some View {
        let outcome = working.form.solve(system: prefs.system, formatter: prefs.formatter, money: money)
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DiagramView(diagram: outcome.diagram)
                        .frame(height: 210)
                        .frame(maxWidth: .infinity)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    if isLocked {
                        sampleNotice
                    }
                    if let prompt = outcome.prompt {
                        // What to do next sits right under the drawing, before the boxes it is talking about.
                        Text(LocalizedStringKey(prompt))
                            .font(Theme.body(17, .medium))
                            .foregroundStyle(Theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("prompt")
                    }
                    ForEach(working.form.choiceGroups(system: prefs.system)) { group in
                        choiceBar(group)
                    }
                    VStack(spacing: 8) {
                        ForEach(working.fields) { field in
                            fieldRow(field)
                                .id(field.id)
                        }
                    }
                    answers(outcome)
                }
                .padding(16)
            }
            .onChange(of: editor.activeField) { _, field in
                guard let field else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    scroller.scrollTo(field, anchor: .center)
                }
            }
        }
        .background(Theme.ground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            let showsKeys = !isLocked && editor.activeField != nil
            Group {
                if showsKeys {
                    // The keys rise from the bottom edge like the phone's own keyboard.
                    keypadPanel
                        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.move(edge: .bottom))
                } else if let notice {
                    UndoBar(offer: notice, onUndo: {})
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .transition(AnyTransition.opacity)
                }
            }
            .animation(.easeOut(duration: 0.22), value: showsKeys)
        }
        .navigationTitle(savedName.isEmpty ? Text(LocalizedStringKey(kind.title)) : Text(verbatim: savedName))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if shop.isPro, outcome.isSolved {
                    ShareLink(item: cutList(outcome)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(Text("Share cut list"))
                    .accessibilityIdentifier("shareJob")
                } else {
                    Button {
                        if !shop.isPro { showsUpgrade = true }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(shop.isPro)
                    .accessibilityLabel(Text("Share cut list"))
                    .accessibilityIdentifier("shareJob")
                }
                Button(action: save) {
                    Image(systemName: savedID == nil ? "tray.and.arrow.down" : "tray.and.arrow.down.fill")
                }
                .accessibilityLabel(Text("Save job"))
                .accessibilityIdentifier("saveJob")
            }
        }
        .sheet(isPresented: $showsUpgrade) {
            UpgradeSheet(kind: kind.isFree ? .stairs : kind)
                .appAppearance()
        }
        .alert("Name this job", isPresented: $asksName) {
            TextField("Name", text: $nameDraft)
            Button("Save") {
                keep(named: nameDraft)
            }
            Button("Cancel", role: .cancel) {}
        }
        .sensoryFeedback(trigger: taps) { _, _ in haptics ? .impact(weight: .light) : nil }
        .sensoryFeedback(trigger: refusals) { _, _ in haptics ? .warning : nil }
        .onChange(of: prefs.system) { _, system in
            editor.system = system
            metricKeys = nil
        }
        .task(id: notice?.id) {
            // A notice clears itself after a moment.
            guard notice != nil else { return }
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { notice = nil }
        }
    }

    // MARK: Sample notice

    private var sampleNotice: some View {
        HStack(spacing: 12) {
            Text("These are sample sizes. Unlock the app to type your own.")
                .font(Theme.body(15, .medium))
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button {
                showsUpgrade = true
            } label: {
                Text("Unlock")
                    .font(Theme.body(16, .semibold))
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(PressStyle())
            .accessibilityIdentifier("unlockButton")
        }
        .accessibilityIdentifier("sampleNotice")
    }

    // MARK: Choices and fields

    /// One row of choices, each a full 44 points tall so it can be hit with a gloved thumb.
    private func choiceBar(_ group: JobChoice) -> some View {
        let chosen = working.form.choice(group.id, default: group.options.first?.id ?? "")
        return HStack(spacing: 6) {
            ForEach(group.options) { option in
                let isChosen = option.id == chosen
                Button {
                    if isLocked {
                        showsUpgrade = true
                    } else if !isChosen {
                        editor.choose(option.id, for: group.id)
                        taps += 1
                    }
                } label: {
                    ChipLabel(
                        title: option.isWord ? String(localized: String.LocalizationValue(option.label), locale: locale) : option.label,
                        isSelected: isChosen
                    )
                }
                .buttonStyle(PressStyle())
                .accessibilityAddTraits(isChosen ? .isSelected : [])
                .accessibilityIdentifier("choice-\(group.id)-\(option.id)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(LocalizedStringKey(group.label)))
        .accessibilityIdentifier("choice-\(group.id)")
    }

    private func fieldRow(_ field: JobField) -> some View {
        let isActive = !isLocked && editor.activeField == field.id
        let shown = working.shown(field, formatter: prefs.formatter)
        return Button {
            if isLocked {
                showsUpgrade = true
            } else {
                editor.activate(isActive ? nil : field.id)
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(field.label))
                        .font(Theme.body(17, .semibold))
                        .foregroundStyle(Theme.text)
                    if !field.hint.isEmpty {
                        Text(LocalizedStringKey(field.hint))
                            .font(Theme.body(13))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                if let shown {
                    MeasureText(parts: shown, size: 28)
                } else {
                    Text(field.isOptional ? LocalizedStringKey("Optional") : LocalizedStringKey("Tap to type"))
                        .font(Theme.body(15))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 60)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isActive ? Theme.accentInk : Color.clear, lineWidth: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("field-\(field.id)")
    }

    // MARK: Answers

    @ViewBuilder
    private func answers(_ outcome: JobOutcome) -> some View {
        if let hero = outcome.hero {
            VStack(spacing: 0) {
                answerRow(hero, isHero: true)
                ForEach(outcome.rows) { row in
                    Rectangle()
                        .fill(Theme.line)
                        .frame(height: 1)
                    answerRow(row, isHero: false)
                }
            }
            .padding(.horizontal, 14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        if let title = outcome.marksTitle, !outcome.marks.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(LocalizedStringKey(title))
                    .font(Theme.body(16, .semibold))
                    .foregroundStyle(Theme.text)
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 10) {
                    ForEach(Array(outcome.marks.enumerated()), id: \.offset) { index, mark in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(verbatim: String(index + 1))
                                .font(Theme.body(14, .medium))
                                .monospacedDigit()
                                .foregroundStyle(Theme.muted)
                                .frame(minWidth: 24, alignment: .trailing)
                            MeasureText(parts: mark, size: 24)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityIdentifier("marks")
        }
        if let footnote = outcome.footnote {
            Text(LocalizedStringKey(footnote))
                .font(Theme.body(13))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func answerRow(_ row: AnswerRow, isHero: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(row.label))
                    .font(Theme.body(isHero ? 18 : 16, .semibold))
                    .foregroundStyle(Theme.text)
                if let advice = row.advice {
                    Text(LocalizedStringKey(advice))
                        .font(Theme.body(13))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                if isHero {
                    FittedMeasure(parts: row.value, largest: 46, smallest: 28, ink: Theme.accentInk)
                } else {
                    MeasureText(parts: row.value, size: 26)
                }
                if let alternates = row.alternates, !alternates.isEmpty {
                    Text(Theme.tightText(alternates, size: 13))
                        .accessibilityLabel(Text(verbatim: alternates))
                        .font(Theme.body(13))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .layoutPriority(1)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .contextMenu {
            if let quantity = row.quantity {
                Button {
                    model.use(quantity)
                } label: {
                    Label("Use in calculator", systemImage: "plus.forwardslash.minus")
                }
            }
            Button {
                UIPasteboard.general.string = row.value.plain
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("answer-\(row.id)")
    }

    // MARK: Keypad

    private var keypadPanel: some View {
        let metric = usesMetricKeys
        let isLength = editor.active?.kind == .length
        return VStack(spacing: 8) {
            if isLength, !metric {
                FractionStrip(precision: prefs.precision, isOff: isOff, press: press)
            }
            Keypad(rows: PadKey.fieldRows(metric: metric), keyHeight: 50, isOff: isOff, press: press)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Theme.ground)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)
        }
    }

    private func isOff(_ key: PadKey) -> Bool {
        switch key {
        case .entry(let entryKey):
            var trial = editor
            return !trial.press(entryKey)
        case .swapUnits:
            return editor.active?.kind != .length
        default:
            return false
        }
    }

    private func press(_ key: PadKey) {
        switch key {
        case .entry(let entryKey):
            guard editor.press(entryKey) else {
                refusals += 1
                return
            }
        case .backspace:
            editor.backspace()
        case .clear:
            editor.clearField()
        case .next:
            editor.advance()
        case .hide:
            editor.activate(nil)
        case .swapUnits(let toMetric):
            guard editor.active?.kind == .length else { return }
            metricKeys = toMetric
        case .operation, .equals, .negate, .percent:
            return
        }
        taps += 1
    }

    // MARK: Saving and sharing

    private func cutList(_ outcome: JobOutcome) -> String {
        let title = savedName.isEmpty ? String(localized: String.LocalizationValue(kind.title), locale: locale) : savedName
        return Wording.cutList(title: title, editor: working, outcome: outcome, formatter: prefs.formatter) { word in
            String(localized: String.LocalizationValue(word), locale: locale)
        }
    }

    private func save() {
        guard shop.isPro else {
            showsUpgrade = true
            return
        }
        editor.activate(nil)
        if savedID != nil {
            keep(named: savedName)
        } else {
            nameDraft = String(localized: String.LocalizationValue(kind.title), locale: locale)
            asksName = true
        }
    }

    private func keep(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = savedID ?? UUID()
        savedID = id
        savedName = trimmed.isEmpty ? String(localized: String.LocalizationValue(kind.title), locale: locale) : String(trimmed.prefix(40))
        model.keep(SavedJob(id: id, name: savedName, form: editor.form))
        notice = UndoOffer(message: String(localized: "Saved. Find it under Jobs.", locale: locale), undo: nil)
    }
}
