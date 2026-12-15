import MeasureEngine
import ScreenModels
import SwiftUI

/// Every sum finished with equals, newest first, so it can be checked or used again.
struct TapeScreen: View {
    @Environment(AppModel.self) private var model
    var prefs = Prefs()

    @State private var noteTarget: TapeLine?
    @State private var noteDraft = ""
    @State private var asksNote = false
    @State private var asksClear = false

    var body: some View {
        NavigationStack {
            Group {
                if model.library.tape.isEmpty {
                    empty
                } else {
                    list
                }
            }
            .background(Theme.ground.ignoresSafeArea())
            .navigationTitle("Tape")
            .toolbar {
                if !model.library.tape.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear") {
                            asksClear = true
                        }
                        .accessibilityIdentifier("clearTape")
                    }
                }
            }
            .confirmationDialog("Clear the whole tape?", isPresented: $asksClear, titleVisibility: .visible) {
                Button("Clear tape", role: .destructive) {
                    model.clearTape()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes every calculation. Saved jobs are not touched.")
            }
            .alert("Note", isPresented: $asksNote) {
                TextField("Kitchen wall", text: $noteDraft)
                Button("Save") {
                    if let noteTarget {
                        model.setNote(noteDraft, on: noteTarget.id)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("A word or two, so you know what this was.")
            }
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nothing on the tape yet")
                .font(Theme.display(34))
                .foregroundStyle(Theme.text)
            Text("Every calculation you finish with = is kept here. Tap one to use its answer again.")
                .font(Theme.body(17))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                model.tab = .calculator
            } label: {
                BigButtonLabel(title: String(localized: "OPEN CALCULATOR"), height: 60, fontSize: 24)
            }
            .buttonStyle(PressStyle())
            .padding(.top, 14)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var list: some View {
        List {
            ForEach(model.library.tape) { line in
                Button {
                    model.use(line.result)
                } label: {
                    row(line)
                }
                .buttonStyle(.plain)
                // Every dividing line runs the full width, with or without a note.
                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                .listRowBackground(Theme.surface)
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        model.removeLine(line.id)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    Button {
                        startNote(line)
                    } label: {
                        Label("Note", systemImage: "pencil")
                    }
                    .tint(Theme.track)
                }
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = prefs.formatter.primary(line.result, system: prefs.system).plain
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    Button {
                        startNote(line)
                    } label: {
                        Label("Note", systemImage: "pencil")
                    }
                }
                .accessibilityIdentifier("tapeLine")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    /// What it was on the left, the answer on the right, the way a paper tape reads.
    private func row(_ line: TapeLine) -> some View {
        let sum = Wording.sum(line.items, system: prefs.system, formatter: prefs.formatter) + " ="
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                if !line.note.isEmpty {
                    Text(verbatim: line.note)
                        .font(Theme.body(17, .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                }
                Text(Theme.tightText(sum, size: 15))
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .accessibilityLabel(Text(verbatim: sum))
                Text(line.date, format: .relative(presentation: .named))
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            FittedMeasure(parts: prefs.formatter.primary(line.result, system: prefs.system), largest: 32, smallest: 20)
                .layoutPriority(1)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }

    private func startNote(_ line: TapeLine) {
        noteTarget = line
        noteDraft = line.note
        asksNote = true
    }
}
