import XCTest
@testable import MeasureEngine

final class FormattingTests: XCTestCase {
    let f = MeasureFormatter()

    func testFeetInchesFractions() {
        XCTAssertEqual(f.feetInches(150.375).plain, "12′ 6 3/8″")
        XCTAssertEqual(f.feetInches(144).plain, "12′ 0″")
        XCTAssertEqual(f.feetInches(144.375).plain, "12′ 0 3/8″")
        XCTAssertEqual(f.feetInches(0.375).plain, "3/8″")
        XCTAssertEqual(f.feetInches(6).plain, "6″")
        XCTAssertEqual(f.feetInches(0).plain, "0″")
        XCTAssertEqual(f.feetInches(-18.5).plain, "−1′ 6 1/2″")
    }

    func testRoundingCarriesIntoInchesAndFeet() {
        // 11 63/64 in rounds up to a whole foot at sixteenths.
        XCTAssertEqual(f.feetInches(11.99).plain, "1′ 0″")
        XCTAssertEqual(f.feetInches(5.97).plain, "6″")
        XCTAssertEqual(MeasureFormatter(precision: .sixtyFourth).feetInches(0.515625).plain, "33/64″")
        XCTAssertEqual(MeasureFormatter(precision: .half).feetInches(6.3).plain, "6 1/2″")
        XCTAssertEqual(f.feetInches(-0.01).plain, "0″")
    }

    func testOtherStyles() {
        let length = Quantity.feet(12, inches: 6)
        XCTAssertEqual(f.parts(length, style: .inches).plain, "150″")
        XCTAssertEqual(f.parts(length, style: .decimalFeet).plain, "12.5 ft")
        XCTAssertEqual(f.parts(length, style: .millimetres).plain, "3810 mm")
        XCTAssertEqual(f.parts(length, style: .metres).plain, "3.81 m")
        XCTAssertEqual(f.parts(.length(2400, .millimetres), style: .millimetres).plain, "2400 mm")
        XCTAssertEqual(f.parts(.area(120, .feet), style: .feetInches).plain, "120 sq ft")
        XCTAssertEqual(f.parts(.volume(27, .feet), style: .yards).plain, "1 cu yd")
        XCTAssertEqual(f.parts(.number(2.5), style: .feetInches).plain, "2.5")
        XCTAssertEqual(MeasureFormatter(decimalSeparator: ",").parts(length, style: .decimalFeet).plain, "12,5 ft")
        XCTAssertEqual(f.degrees(33.69).plain, "33.7°")
    }

    func testAlternates() {
        let shown = f.alternates(.feet(8), system: .imperial).map(\.plain)
        XCTAssertEqual(shown, ["96″", "8 ft", "2438 mm", "2.438 m"])
        XCTAssertEqual(f.primary(.length(2400, .millimetres), system: .metric).plain, "2400 mm")
    }
}

final class EntryTests: XCTestCase {
    private func typed(_ keys: [EntryKey]) -> Entry {
        var entry = Entry()
        for key in keys { XCTAssertTrue(entry.press(key), "\(key) was refused") }
        return entry
    }

    func testFeetInchFraction() {
        let entry = typed([.digit(1), .digit(2), .feet, .digit(6), .inch, .digit(3), .slash, .digit(8)])
        XCTAssertEqual(entry.value, .feet(12, inches: 6.375))
        XCTAssertEqual(entry.parts().plain, "12′ 6 3/8″")
    }

    func testShortcuts() {
        XCTAssertEqual(typed([.digit(1), .digit(2), .feet, .digit(6)]).value, .feet(12, inches: 6))
        XCTAssertEqual(typed([.digit(6), .fraction(1, 2)]).value, .feet(0, inches: 6.5))
        XCTAssertEqual(typed([.digit(8), .feet, .fraction(3, 4)]).value, .feet(8, inches: 0.75))
        XCTAssertEqual(typed([.digit(3), .slash, .digit(8)]).value, .feet(0, inches: 0.375))
        XCTAssertEqual(typed([.digit(8), .feet, .digit(3), .slash, .digit(1), .digit(6)]).value, .feet(8, inches: 0.1875))
        XCTAssertEqual(typed([.fraction(1, 4)]).value, .feet(0, inches: 0.25))
        XCTAssertEqual(typed([.digit(2), .point, .digit(5)]).value, .number(2.5))
        XCTAssertEqual(typed([.point, .digit(5)]).value, .number(0.5))
    }

    func testMetric() {
        let entry = typed([.digit(2), .digit(4), .digit(0), .digit(0), .unit(.millimetres)])
        XCTAssertEqual(entry.value, .length(2400, .millimetres))
        XCTAssertEqual(entry.parts().plain, "2400 mm")
        XCTAssertEqual(typed([.digit(1), .point, .digit(2), .unit(.metres)]).parts(decimalSeparator: ",").plain, "1,2 m")
    }

    func testUnfinishedAndRefused() {
        var entry = typed([.digit(3), .slash])
        XCTAssertNil(entry.value)
        XCTAssertEqual(entry.parts().plain, "3/″")
        XCTAssertFalse(entry.press(.slash))
        XCTAssertFalse(entry.press(.digit(0)), "a fraction cannot have zero on the bottom")
        XCTAssertFalse(entry.press(.feet))
        entry = typed([.digit(6), .inch])
        XCTAssertFalse(entry.press(.feet), "feet cannot follow inches")
        XCTAssertFalse(entry.press(.point))
        entry = typed([.digit(5), .unit(.millimetres)])
        XCTAssertFalse(entry.press(.digit(1)))
        var empty = Entry()
        XCTAssertFalse(empty.press(.feet))
        XCTAssertFalse(empty.press(.slash))
        XCTAssertNil(empty.value)
        XCTAssertNil(typed([.digit(6), .inch, .digit(3)]).value, "waiting for the fraction bar")
    }

    func testBackspace() {
        var entry = typed([.digit(1), .digit(2), .feet, .digit(6)])
        entry.backspace()
        XCTAssertEqual(entry.value, .feet(12))
        entry.backspace()
        XCTAssertEqual(entry.value, .number(12))
    }
}

final class CalculatorTests: XCTestCase {
    private func feet(_ c: inout Calculator, _ feet: Int, _ inches: Int = 0) {
        for digit in String(feet) { c.press(.digit(Int(String(digit))!)) }
        c.press(.feet)
        if inches > 0 {
            for digit in String(inches) { c.press(.digit(Int(String(digit))!)) }
        }
    }

    private func number(_ c: inout Calculator, _ value: Int) {
        for digit in String(value) { c.press(.digit(Int(String(digit))!)) }
    }

    func testAddingLengths() {
        var c = Calculator()
        feet(&c, 12, 6)
        c.operation(.add)
        feet(&c, 3, 8)
        let line = c.equals()
        XCTAssertEqual(c.result, .feet(16, inches: 2))
        XCTAssertEqual(line?.items.count, 3)
        XCTAssertEqual(line?.result, .feet(16, inches: 2))
    }

    func testLeftToRightChainAndDimensions() {
        var c = Calculator()
        feet(&c, 10)
        c.operation(.multiply)
        feet(&c, 12)
        c.operation(.multiply)
        XCTAssertEqual(c.total, .area(120, .feet))
        c.press(.digit(4))
        c.press(.inch)
        c.equals()
        XCTAssertEqual(c.result?.dimension, 3)
        XCTAssertEqual(c.result!.value(in: .feet), 40, accuracy: 1e-9)
    }

    func testDividingLengthsGivesANumber() {
        var c = Calculator()
        feet(&c, 12)
        c.operation(.divide)
        number(&c, 16)
        c.press(.inch)
        c.equals()
        XCTAssertEqual(c.result, .number(9))
    }

    func testTimesAPlainNumber() {
        var c = Calculator()
        feet(&c, 2, 3)
        c.operation(.multiply)
        number(&c, 4)
        c.equals()
        XCTAssertEqual(c.result, .feet(9))
    }

    func testMismatchedUnitsIsAnErrorThatClears() {
        var c = Calculator()
        feet(&c, 2)
        c.operation(.add)
        number(&c, 4)
        XCTAssertNil(c.equals())
        XCTAssertEqual(c.error, .unitsDontMatch)
        c.press(.digit(7))
        XCTAssertNil(c.error)
        XCTAssertEqual(c.operand, .number(7))
    }

    func testDivideByZero() {
        var c = Calculator()
        feet(&c, 2)
        c.operation(.divide)
        c.press(.digit(0))
        c.equals()
        XCTAssertEqual(c.error, .divideByZero)
    }

    func testCarryOnFromAnAnswer() {
        var c = Calculator()
        feet(&c, 8)
        c.operation(.add)
        feet(&c, 2)
        c.equals()
        c.operation(.divide)
        number(&c, 2)
        c.equals()
        XCTAssertEqual(c.result, .feet(5))
    }

    func testChangingTheOperation() {
        var c = Calculator()
        feet(&c, 8)
        c.operation(.add)
        c.operation(.subtract)
        feet(&c, 2)
        c.equals()
        XCTAssertEqual(c.result, .feet(6))
        XCTAssertEqual(c.items.count, 3)
    }

    func testPercentAddsWaste() {
        var c = Calculator()
        feet(&c, 80)
        c.operation(.add)
        number(&c, 10)
        c.percent()
        c.equals()
        XCTAssertEqual(c.result!.value(in: .feet), 88, accuracy: 1e-9)
    }

    func testLoneValueShowsAsAnAnswer() {
        var c = Calculator()
        number(&c, 2400)
        c.press(.unit(.millimetres))
        XCTAssertNil(c.equals())
        XCTAssertEqual(c.result, .length(2400, .millimetres))
    }

    func testUnfinishedFractionBlocksOperations() {
        var c = Calculator()
        c.press(.digit(3))
        c.press(.slash)
        c.operation(.add)
        XCTAssertNil(c.pending)
        c.press(.digit(8))
        c.operation(.add)
        XCTAssertEqual(c.pending, .add)
    }

    func testClearThenClearAll() {
        var c = Calculator()
        feet(&c, 8)
        c.operation(.add)
        feet(&c, 2)
        c.clear()
        XCTAssertEqual(c.total, .feet(8))
        c.clear()
        XCTAssertNil(c.total)
    }

    func testLoadAndNegate() {
        var c = Calculator()
        c.load(.feet(3))
        c.negate()
        c.operation(.add)
        feet(&c, 5)
        c.equals()
        XCTAssertEqual(c.result, .feet(2))
    }
}

final class SolverTests: XCTestCase {
    func testThreeFourFive() throws {
        let t = try RightAngle.solve(rise: 36, run: 48).get()
        XCTAssertEqual(t.diagonal, 60, accuracy: 1e-9)
        XCTAssertEqual(t.pitch, 9, accuracy: 1e-9)
        XCTAssertEqual(t.angle, 36.8699, accuracy: 1e-3)
        XCTAssertEqual(t.levelCut, 53.1301, accuracy: 1e-3)
        XCTAssertEqual(try RightAngle.solve(rise: 36, diagonal: 60).get().run, 48, accuracy: 1e-9)
        XCTAssertEqual(try RightAngle.solve(run: 48, diagonal: 60).get().rise, 36, accuracy: 1e-9)
    }

    func testRafterFromPitch() throws {
        // A 6 in 12 roof over a 12 ft run: 6 ft rise, rafter 13 ft 5 in.
        let t = try RightAngle.solve(run: 144, pitch: 6).get()
        XCTAssertEqual(t.rise, 72, accuracy: 1e-9)
        XCTAssertEqual(MeasureFormatter().feetInches(t.diagonal).plain, "13′ 5″")
        XCTAssertEqual(try RightAngle.solve(rise: 72, pitch: 6).get().run, 144, accuracy: 1e-9)
        XCTAssertEqual(try RightAngle.solve(diagonal: t.diagonal, pitch: 6).get().run, 144, accuracy: 1e-9)
    }

    func testRightAngleProblems() {
        XCTAssertEqual(RightAngle.solve(rise: 36), .failure(.needTwoValues))
        XCTAssertEqual(RightAngle.solve(rise: 60, diagonal: 36), .failure(.diagonalTooShort))
        XCTAssertEqual(RightAngle.solve(rise: 3, run: 4, diagonal: 5), .failure(.tooManyValues))
        XCTAssertEqual(RightAngle.solve(rise: -3, run: 0), .failure(.needTwoValues))
    }

    func testStairs() throws {
        // 9 ft floor to floor, 7 3/4 in limit, 10 in treads.
        let s = try Stairs.solve(totalRise: 108, maxRiser: 7.75, treadDepth: 10).get()
        XCTAssertEqual(s.risers, 14)
        XCTAssertEqual(s.riserHeight, 108.0 / 14, accuracy: 1e-9)
        XCTAssertEqual(s.treads, 13)
        XCTAssertEqual(s.totalRun, 130, accuracy: 1e-9)
        XCTAssertEqual(s.stringer, (108.0 * 108 + 130 * 130).squareRoot(), accuracy: 1e-9)
        XCTAssertEqual(s.marks.count, 14)
        XCTAssertEqual(s.marks.last!, 108, accuracy: 1e-9)
        XCTAssertEqual(s.comfort, 2 * 108.0 / 14 + 10, accuracy: 1e-9)
    }

    func testStairsExactFit() throws {
        // 93 in is exactly twelve 7 3/4 in steps, not thirteen.
        XCTAssertEqual(try Stairs.solve(totalRise: 93, maxRiser: 7.75, treadDepth: 10).get().risers, 12)
        // 2600 mm with a 220 mm limit: 12 steps of 216.7 mm.
        let metric = try Stairs.solve(totalRise: 2600 / 25.4, maxRiser: 220 / 25.4, treadDepth: 250 / 25.4).get()
        XCTAssertEqual(metric.risers, 12)
        XCTAssertEqual(metric.riserHeight * 25.4, 216.667, accuracy: 1e-3)
        XCTAssertEqual(Stairs.solve(totalRise: 0, maxRiser: 7, treadDepth: 10), .failure(.needTotalRise))
    }

    func testConcreteSlab() throws {
        // 10 ft × 10 ft × 4 in = 33.33 cu ft = 1.23 cu yd; 56 bags of 80 lb.
        let c = try Concrete.solve(.slab(length: 120, width: 120, thickness: 4), bags: ConcreteBag.standard(for: .imperial)).get()
        XCTAssertEqual(c.volume / 1728, 33.3333, accuracy: 1e-3)
        XCTAssertEqual(c.volume / 46656, 1.2346, accuracy: 1e-3)
        XCTAssertEqual(c.bags.map(\.count), [56, 75, 112])
        let padded = try Concrete.solve(.slab(length: 120, width: 120, thickness: 4), wastePercent: 10, bags: [.pounds80]).get()
        XCTAssertEqual(padded.volume / 1728, 36.6667, accuracy: 1e-3)
        XCTAssertEqual(padded.bags[0].count, 62)
    }

    func testConcreteColumnAndMetricBags() throws {
        // A 12 in post hole 3 ft deep: 2.356 cu ft, four 80 lb bags.
        let c = try Concrete.solve(.column(diameter: 12, height: 36), bags: [.pounds80]).get()
        XCTAssertEqual(c.volume / 1728, 2.3562, accuracy: 1e-3)
        XCTAssertEqual(c.bags[0].count, 4)
        // One cubic metre is about 86 bags of 25 kg at this density.
        let metre = 1000 / 25.4
        let m = try Concrete.solve(.slab(length: metre, width: metre, thickness: metre), bags: ConcreteBag.standard(for: .metric)).get()
        XCTAssertEqual(m.bags.map(\.count), [86, 107])
        XCTAssertEqual(Concrete.solve(.column(diameter: 0, height: 5), bags: []), .failure(.needSizes))
    }

    func testBalusterSpacing() throws {
        // 6 ft opening, 1 1/2 in balusters, no gap over 4 in: 13 balusters, 14 equal gaps.
        let s = try Spacing.equalGaps(length: 72, width: 1.5, maxGap: 4).get()
        XCTAssertEqual(s.count, 13)
        XCTAssertEqual(s.gap, (72 - 13 * 1.5) / 14, accuracy: 1e-9)
        XCTAssertLessThanOrEqual(s.gap, 4)
        XCTAssertEqual(s.marks.first!, s.gap, accuracy: 1e-9)
        // The far edge of the last baluster is one gap short of the end.
        XCTAssertEqual(s.marks.last! + 1.5 + s.gap, 72, accuracy: 1e-9)
        // One fewer baluster would break the limit.
        XCTAssertGreaterThan((72 - 12 * 1.5) / 13, 4)
    }

    func testSpacingEdges() throws {
        XCTAssertEqual(try Spacing.equalGaps(length: 3, width: 1, maxGap: 4).get().count, 0)
        XCTAssertEqual(Spacing.equalGaps(length: 1, width: 2, maxGap: 4), .failure(.doesNotFit))
        // Exactly fits: 4 + 2 + 4 = 10 needs one piece.
        XCTAssertEqual(try Spacing.equalGaps(length: 10, width: 2, maxGap: 4).get().count, 1)
    }

    func testStudsOnCentre() throws {
        // A 12 ft wall at 16 in centres: marks every 16 in, 10 studs.
        let s = try Spacing.onCentre(length: 144, spacing: 16).get()
        XCTAssertEqual(s.count, 10)
        XCTAssertEqual(s.marks.last!, 144, accuracy: 1e-9)
        // A 10 ft wall does not land on a mark, so the end stud is added.
        let odd = try Spacing.onCentre(length: 120, spacing: 16).get()
        XCTAssertEqual(odd.marks.suffix(2), [112, 120])
        XCTAssertEqual(odd.count, 9)
    }

    func testAreaSheetsAndCost() throws {
        // A 12 ft × 8 ft wall: 96 sq ft, three 4 × 8 sheets, four with 10% waste.
        let plain = try AreaJob.solve(length: 144, width: 96, sheet: .feet4x8, system: .imperial).get()
        XCTAssertEqual(plain.area / 144, 96, accuracy: 1e-9)
        XCTAssertEqual(plain.sheets, 3)
        XCTAssertEqual(plain.perimeter, 480, accuracy: 1e-9)
        let padded = try AreaJob.solve(length: 144, width: 96, depth: 4, wastePercent: 10, sheet: .feet4x8, pricePerUnit: 2, system: .imperial).get()
        XCTAssertEqual(padded.sheets, 4)
        XCTAssertEqual(padded.cost!, 211.2, accuracy: 1e-9)
        XCTAssertEqual(padded.volume! / 1728, 32, accuracy: 1e-9)
        // 3.6 m × 2.4 m at 10 a square metre.
        let metric = try AreaJob.solve(length: 3600 / 25.4, width: 2400 / 25.4, sheet: .metric1200x2400, pricePerUnit: 10, system: .metric).get()
        XCTAssertEqual(metric.sheets, 3)
        XCTAssertEqual(metric.cost!, 86.4, accuracy: 1e-6)
    }
}
