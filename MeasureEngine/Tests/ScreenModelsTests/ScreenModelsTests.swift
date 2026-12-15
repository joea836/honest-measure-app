import Foundation
import MeasureEngine
import XCTest
@testable import ScreenModels

final class JobTests: XCTestCase {
    let formatter = MeasureFormatter()

    func solve(_ form: JobForm, _ system: UnitSystem = .imperial) -> JobOutcome {
        form.solve(system: system, formatter: formatter) { "$" + String(format: "%.2f", $0) }
    }

    func testEveryJobHasAGuideDrawingAndAPromptWhenBlank() {
        for system in UnitSystem.allCases {
            for kind in JobKind.allCases {
                let outcome = solve(.blank(kind, system: system), system)
                XCTAssertNil(outcome.hero, "\(kind)")
                XCTAssertNotNil(outcome.prompt, "\(kind)")
                XCTAssertFalse(outcome.diagram.strokes.isEmpty, "\(kind)")
                XCTAssertTrue(outcome.diagram.isGuide, "\(kind)")
            }
        }
    }

    func testEverySampleSolvesInBothSystems() {
        for system in UnitSystem.allCases {
            for kind in JobKind.allCases {
                let outcome = solve(.sample(kind, system: system), system)
                XCTAssertNotNil(outcome.hero, "\(kind) \(system)")
                XCTAssertNil(outcome.prompt, "\(kind) \(system)")
                XCTAssertFalse(outcome.diagram.isGuide, "\(kind) \(system)")
                let box = outcome.diagram.bounds
                XCTAssertGreaterThan(box.maxX - box.minX, 0.5)
                XCTAssertGreaterThan(box.maxY - box.minY, 0.2)
                for point in outcome.diagram.strokes.flatMap(\.points) {
                    XCTAssertTrue(point.x.isFinite && point.y.isFinite)
                }
            }
        }
    }

    func testRafterFromRunAndPitch() {
        let outcome = solve(.sample(.rightAngle, system: .imperial))
        XCTAssertEqual(outcome.hero?.label, "Diagonal")
        XCTAssertEqual(outcome.hero?.value.plain, "13′ 5″")
        XCTAssertEqual(outcome.rows.first { $0.id == JobKey.rise }?.value.plain, "6′ 0″")
        XCTAssertEqual(outcome.rows.first { $0.id == "angle" }?.value.plain, "26.6°")
        XCTAssertEqual(outcome.rows.first { $0.id == JobKey.pitch }?.value.plain, "6 in 12")
    }

    func testThreeSidesAsksToClearOne() {
        var form = JobForm(kind: .rightAngle)
        form.values = [JobKey.rise: .feet(3), JobKey.run: .feet(4), JobKey.diagonal: .feet(5)]
        XCTAssertEqual(solve(form).prompt, "Two sizes are enough. Clear one of rise, run or diagonal.")
    }

    func testStairsSample() {
        let outcome = solve(.sample(.stairs, system: .imperial))
        // 109 1/4 in at no more than 7 3/4 in a step is 15 steps.
        XCTAssertEqual(outcome.hero?.value.plain, "15")
        XCTAssertEqual(outcome.marks.count, 15)
        XCTAssertEqual(outcome.marks.last?.plain, "9′ 1 1/4″")
        XCTAssertEqual(outcome.rows.first { $0.id == "treads" }?.value.plain, "14")
        XCTAssertEqual(outcome.rows.first { $0.id == "totalRun" }?.value.plain, "11′ 8″")
    }

    func testConcreteSlab() {
        let outcome = solve(.sample(.concrete, system: .imperial))
        // 12 × 10 ft × 4 in = 40 cu ft, plus 10% = 44 cu ft = 1.63 cu yd.
        XCTAssertEqual(outcome.hero?.value.plain, "1.63 cu yd")
        XCTAssertEqual(outcome.rows.first { $0.id == "net" }?.value.plain, "1.48 cu yd")
        XCTAssertEqual(outcome.rows.first { $0.id == "bag-80 lb" }?.value.plain, "74")
        XCTAssertEqual(outcome.rows.first { $0.id == "bag-80 lb" }?.label, "80 lb bags")
    }

    func testConcreteColumnUsesItsOwnFields() {
        var form = JobForm.blank(.concrete, system: .metric)
        form.choices[JobKey.shape] = JobKey.column
        XCTAssertEqual(form.fields(system: .metric).map(\.id), [JobKey.diameter, JobKey.height, JobKey.waste])
        form.values[JobKey.diameter] = .length(300, .millimetres)
        form.values[JobKey.height] = .length(900, .millimetres)
        form.values[JobKey.waste] = nil
        XCTAssertEqual(solve(form, .metric).hero?.value.plain, "0.064 m³")
    }

    func testBalusterSpacing() {
        let outcome = solve(.sample(.spacing, system: .imperial))
        // 76 1/2 in opening, 1 1/2 in balusters, gaps no wider than 4 in: 14 balusters, 15 gaps of 3.7 in.
        XCTAssertEqual(outcome.hero?.value.plain, "14")
        XCTAssertEqual(outcome.rows.first { $0.id == "gap" }?.value.plain, "3 11/16″")
        XCTAssertEqual(outcome.marks.count, 14)
    }

    func testStudsOnCentre() {
        var form = JobForm.blank(.spacing, system: .imperial)
        form.choices[JobKey.mode] = JobKey.centres
        form.values[JobKey.length] = .feet(10)
        let outcome = solve(form)
        // 0, 16, 32 ... 112, then the end at 120.
        XCTAssertEqual(outcome.hero?.value.plain, "9")
        XCTAssertEqual(outcome.marks.last?.plain, "10′ 0″")
        XCTAssertEqual(outcome.rows.first { $0.id == "last" }?.value.plain, "8″")
    }

    func testAreaWithPrice() {
        var form = JobForm.sample(.area, system: .imperial)
        form.values[JobKey.price] = .number(2)
        let outcome = solve(form)
        XCTAssertEqual(outcome.hero?.value.plain, "163.12 sq ft")
        XCTAssertEqual(outcome.rows.first { $0.id == "sheets" }?.value.plain, "6 × 4 × 8 ft")
        XCTAssertEqual(outcome.rows.first { $0.id == "perimeter" }?.value.plain, "51′ 6″")
        XCTAssertEqual(outcome.rows.first { $0.id == "cost" }?.value.plain, "$358.88")
    }
}

final class EditorTests: XCTestCase {
    let formatter = MeasureFormatter()

    func testTypingALength() {
        var editor = JobEditor(form: .blank(.rightAngle, system: .imperial), system: .imperial)
        editor.activate(JobKey.rise)
        for key in [EntryKey.digit(6), .feet, .digit(3), .fraction(1, 2)] {
            XCTAssertTrue(editor.press(key))
        }
        XCTAssertEqual(editor.form.values[JobKey.rise], .feet(6, inches: 3.5))
        XCTAssertEqual(editor.shown(editor.fields[0], formatter: formatter)?.plain, "6′ 3 1/2″")
    }

    func testBareNumberIsInchesOrMillimetres() {
        var editor = JobEditor(form: .blank(.rightAngle, system: .imperial), system: .imperial)
        editor.activate(JobKey.run)
        editor.press(.digit(4))
        editor.press(.digit(8))
        XCTAssertEqual(editor.form.values[JobKey.run], .feet(4))
        XCTAssertEqual(editor.shown(editor.fields[1], formatter: formatter)?.plain, "48″")

        var metric = JobEditor(form: .blank(.rightAngle, system: .metric), system: .metric)
        metric.activate(JobKey.run)
        metric.press(.digit(9))
        metric.press(.digit(0))
        metric.press(.digit(0))
        XCTAssertEqual(metric.form.values[JobKey.run]?.value(in: .millimetres) ?? 0, 900, accuracy: 1e-9)
    }

    func testNumberFieldsRefuseUnits() {
        var editor = JobEditor(form: .blank(.concrete, system: .imperial), system: .imperial)
        editor.activate(JobKey.waste)
        XCTAssertFalse(editor.press(.feet))
        XCTAssertTrue(editor.press(.digit(5)))
        XCTAssertEqual(editor.form.values[JobKey.waste], .number(5))
        XCTAssertEqual(editor.shown(editor.active!, formatter: formatter)?.plain, "5%")
    }

    func testMetricPitchIsTypedInDegrees() {
        var editor = JobEditor(form: .blank(.rightAngle, system: .metric), system: .metric)
        editor.activate(JobKey.pitch)
        editor.press(.digit(4))
        editor.press(.digit(5))
        XCTAssertEqual(editor.form.values[JobKey.pitch]?.amount ?? 0, 12, accuracy: 1e-9)
        editor.activate(nil)
        let pitch = editor.fields.first { $0.id == JobKey.pitch }!
        XCTAssertEqual(editor.shown(pitch, formatter: formatter)?.plain, "45°")
    }

    func testBackspaceAndAdvance() {
        var editor = JobEditor(form: .sample(.stairs, system: .imperial), system: .imperial)
        editor.activate(JobKey.totalRise)
        editor.backspace()
        XCTAssertNil(editor.form.values[JobKey.totalRise])
        editor.press(.digit(9))
        editor.press(.feet)
        editor.backspace()
        XCTAssertEqual(editor.form.values[JobKey.totalRise], .length(9, .inches))
        editor.advance()
        XCTAssertEqual(editor.activeField, JobKey.maxRiser)
        editor.advance()
        editor.advance()
        XCTAssertNil(editor.activeField)
    }

    func testChangingShapeDropsAFieldThatIsGone() {
        var editor = JobEditor(form: .blank(.concrete, system: .imperial), system: .imperial)
        editor.activate(JobKey.thickness)
        editor.choose(JobKey.column, for: JobKey.shape)
        XCTAssertNil(editor.activeField)
    }
}

final class LibraryTests: XCTestCase {
    func testTapeKeepsNewestAndSurvivesSaving() throws {
        var library = Library()
        for index in 0..<(Library.tapeLimit + 5) {
            library.record(TapeLine(items: [.value(.number(Double(index)))], result: .number(Double(index))))
        }
        XCTAssertEqual(library.tape.count, Library.tapeLimit)
        XCTAssertEqual(library.tape.first?.result, .number(Double(Library.tapeLimit + 4)))
        library.setNote("kitchen wall", on: library.tape[0].id)
        library.keep(SavedJob(name: "Back steps", form: .sample(.stairs, system: .imperial)))

        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("library.json")
        try library.save(to: file)
        XCTAssertEqual(Library.load(from: file), library)
        XCTAssertEqual(Library.load(from: file.appendingPathExtension("missing")), Library())
    }

    func testSumAndCutListWording() {
        let formatter = MeasureFormatter()
        let items: [SumItem] = [.value(.feet(12, inches: 6)), .operation(.add), .value(.feet(3, inches: 4.5))]
        XCTAssertEqual(Wording.sum(items, system: .imperial, formatter: formatter), "12′ 6″ + 3′ 4 1/2″")

        let editor = JobEditor(form: .sample(.stairs, system: .imperial), system: .imperial)
        let outcome = editor.form.solve(system: .imperial, formatter: formatter) { String($0) }
        let text = Wording.cutList(title: "Back steps", editor: editor, outcome: outcome, formatter: formatter) { $0 }
        XCTAssertTrue(text.hasPrefix("Back steps\n\nTotal rise: 9′ 1 1/4″"))
        XCTAssertTrue(text.contains("Steps up: 15"))
        XCTAssertTrue(text.contains("15.  9′ 1 1/4″"))
    }
}
