import Foundation
import MeasureEngine

/// One line of a job's answer.
public struct AnswerRow: Identifiable, Equatable, Sendable {
    public var id: String
    /// A word to translate.
    public var label: String
    public var value: MeasureParts
    /// The same answer in other units. Not translated.
    public var alternates: String?
    /// A sentence of advice under the answer. Translated.
    public var advice: String?
    /// Set when the answer is a measure that can be carried into the calculator.
    public var quantity: Quantity?

    public init(id: String, label: String, value: MeasureParts, alternates: String? = nil, advice: String? = nil, quantity: Quantity? = nil) {
        self.id = id
        self.label = label
        self.value = value
        self.alternates = alternates
        self.advice = advice
        self.quantity = quantity
    }
}

/// Everything a job screen shows once the sizes are in.
public struct JobOutcome: Equatable, Sendable {
    /// The answer the user came for, shown biggest.
    public var hero: AnswerRow?
    public var rows: [AnswerRow]
    /// The heading over the pencil marks. Translated.
    public var marksTitle: String?
    public var marks: [MeasureParts]
    public var diagram: Diagram
    /// What to type next, when there is no answer yet. Translated.
    public var prompt: String?
    /// A caution that always applies. Translated.
    public var footnote: String?

    public var isSolved: Bool { hero != nil }
}

extension JobForm {
    /// Works the job out.
    /// - Parameter money: writes a price the way the phone's region does.
    public func solve(system: UnitSystem, formatter: MeasureFormatter, money: (Double) -> String) -> JobOutcome {
        let tools = Tools(system: system, formatter: formatter)
        switch kind {
        case .rightAngle: return solveRightAngle(tools)
        case .stairs: return solveStairs(tools)
        case .concrete: return solveConcrete(tools)
        case .spacing: return solveSpacing(tools)
        case .area: return solveArea(tools, money: money)
        }
    }

    /// Shared ways of writing answers.
    struct Tools {
        var system: UnitSystem
        var formatter: MeasureFormatter

        func text(_ inches: Double) -> String {
            formatter.primary(Quantity(amount: inches, dimension: 1), system: system).plain
        }

        func alternates(_ quantity: Quantity, limit: Int = 2) -> String {
            formatter.alternates(quantity, system: system).prefix(limit).map(\.plain).joined(separator: "  ·  ")
        }

        func lengthRow(_ id: String, _ label: String, _ inches: Double, advice: String? = nil) -> AnswerRow {
            let quantity = Quantity(amount: inches, dimension: 1)
            return AnswerRow(id: id, label: label, value: formatter.primary(quantity, system: system), alternates: alternates(quantity), advice: advice, quantity: quantity)
        }

        func countRow(_ id: String, _ label: String, _ count: Int, advice: String? = nil) -> AnswerRow {
            AnswerRow(id: id, label: label, value: MeasureParts(pieces: [.number(String(count))]), advice: advice)
        }

        func angleRow(_ id: String, _ label: String, _ degrees: Double, advice: String? = nil) -> AnswerRow {
            AnswerRow(id: id, label: label, value: formatter.degrees(degrees), advice: advice)
        }

        /// A volume in the unit concrete and fill are ordered in.
        func volumeRow(_ id: String, _ label: String, _ cubicInches: Double) -> AnswerRow {
            let quantity = Quantity(amount: cubicInches, dimension: 3)
            let style: DisplayStyle = system == .imperial ? .yards : .metres
            let others: [DisplayStyle] = system == .imperial ? [.decimalFeet, .metres] : [.centimetres, .yards]
            let alternates = others.map { formatter.parts(quantity, style: $0).plain }.joined(separator: "  ·  ")
            return AnswerRow(id: id, label: label, value: formatter.parts(quantity, style: style), alternates: alternates, quantity: quantity)
        }

        func areaRow(_ id: String, _ label: String, _ squareInches: Double) -> AnswerRow {
            let quantity = Quantity(amount: squareInches, dimension: 2)
            let style: DisplayStyle = system == .imperial ? .decimalFeet : .metres
            let others: [DisplayStyle] = system == .imperial ? [.yards, .metres] : [.decimalFeet, .yards]
            let alternates = others.map { formatter.parts(quantity, style: $0).plain }.joined(separator: "  ·  ")
            return AnswerRow(id: id, label: label, value: formatter.parts(quantity, style: style), alternates: alternates, quantity: quantity)
        }

        /// The label a drawing puts on a size: the size when it is known, its name when it is not.
        func dimension(_ inches: Double?, name: String, solved: Bool = false) -> Dimension {
            guard let inches else { return Dimension(text: name, kind: .name) }
            return Dimension(text: text(inches), kind: solved ? .solved : .given)
        }
    }

    // MARK: Right angle

    private func solveRightAngle(_ tools: Tools) -> JobOutcome {
        let rise = length(JobKey.rise), run = length(JobKey.run), diagonal = length(JobKey.diagonal)
        let pitch = number(JobKey.pitch)
        func guide(_ prompt: String) -> JobOutcome {
            JobOutcome(
                rows: [],
                marks: [],
                diagram: .triangle(
                    rise: nil, run: nil,
                    riseTag: tools.dimension(rise, name: "Rise"),
                    runTag: tools.dimension(run, name: "Run"),
                    diagonalTag: tools.dimension(diagonal, name: "Diagonal"),
                    angleTag: nil
                ),
                prompt: prompt
            )
        }
        switch RightAngle.solve(rise: rise, run: run, diagonal: diagonal, pitch: pitch) {
        case .failure(.needTwoValues):
            return guide("Type any two of rise, run, diagonal and pitch.")
        case .failure(.diagonalTooShort):
            return guide("The diagonal has to be the longest side. Check the sizes.")
        case .failure(.tooManyValues):
            return guide("Two sizes are enough. Clear one of rise, run or diagonal.")
        case .success(let answer):
            let rows = [
                tools.lengthRow(JobKey.diagonal, "Diagonal", answer.diagonal),
                tools.lengthRow(JobKey.rise, "Rise", answer.rise),
                tools.lengthRow(JobKey.run, "Run", answer.run),
            ]
            // Lead with whichever side was not typed. With a pitch and one side, that is the diagonal.
            let heroID = diagonal == nil ? JobKey.diagonal : (rise == nil ? JobKey.rise : JobKey.run)
            let hero = rows.first { $0.id == heroID }
            var rest = rows.filter { $0.id != heroID }
            let pitchText = tools.formatter.decimal(answer.pitch, places: 2)
            rest.append(AnswerRow(id: JobKey.pitch, label: "Pitch", value: MeasureParts(pieces: [.number(pitchText), .unit("in 12")])))
            rest.append(tools.angleRow("angle", "Angle", answer.angle))
            rest.append(tools.angleRow("plumb", "Plumb cut", answer.plumbCut, advice: "The saw angle for the upright cut at the top."))
            rest.append(tools.angleRow("level", "Level cut", answer.levelCut, advice: "The saw angle for the flat cut that sits on the wall."))
            rest.append(AnswerRow(id: "grade", label: "Grade", value: MeasureParts(pieces: [.number(tools.formatter.decimal(answer.grade, places: 1)), .unit("%")])))
            return JobOutcome(
                hero: hero,
                rows: rest,
                marks: [],
                diagram: .triangle(
                    rise: answer.rise, run: answer.run,
                    riseTag: tools.dimension(answer.rise, name: "Rise", solved: rise == nil),
                    runTag: tools.dimension(answer.run, name: "Run", solved: run == nil),
                    diagonalTag: tools.dimension(answer.diagonal, name: "Diagonal", solved: diagonal == nil),
                    angleTag: Dimension(text: tools.formatter.degrees(answer.angle).plain, kind: .solved)
                )
            )
        }
    }

    // MARK: Stairs

    private func solveStairs(_ tools: Tools) -> JobOutcome {
        let totalRise = length(JobKey.totalRise)
        let footnote = "Stair rules differ from place to place. Check yours before you cut."
        let result = Stairs.solve(totalRise: totalRise ?? 0, maxRiser: length(JobKey.maxRiser) ?? 0, treadDepth: length(JobKey.tread) ?? 0)
        guard case .success(let stairs) = result else {
            let prompt: String
            switch result {
            case .failure(.needRiserLimit): prompt = "Type the tallest step your building rules allow."
            case .failure(.needTreadDepth): prompt = "Type the depth of one tread."
            default: prompt = "Type the height from finished floor to finished floor."
            }
            return JobOutcome(
                rows: [],
                marks: [],
                diagram: .stairs(
                    nil,
                    riseTag: tools.dimension(totalRise, name: "Total rise"),
                    runTag: Dimension(text: "Total run", kind: .name),
                    stringerTag: Dimension(text: "Stringer", kind: .name)
                ),
                prompt: prompt,
                footnote: footnote
            )
        }
        let comfortLow = tools.system == .imperial ? 24.0 : 550 / 25.4
        let comfortHigh = tools.system == .imperial ? 25.0 : 700 / 25.4
        let comfort: String
        if stairs.comfort < comfortLow {
            comfort = "Shorter than the usual comfort range. The steps may feel cramped."
        } else if stairs.comfort > comfortHigh {
            comfort = "Longer than the usual comfort range. The steps may feel like a stretch."
        } else {
            comfort = "Inside the usual comfort range."
        }
        return JobOutcome(
            hero: tools.countRow("risers", "Steps up", stairs.risers, advice: "Counting the last step onto the top floor."),
            rows: [
                tools.lengthRow("riser", "Each step rises", stairs.riserHeight),
                tools.countRow("treads", "Treads", stairs.treads),
                tools.lengthRow("totalRun", "Total run", stairs.totalRun),
                tools.lengthRow("stringer", "Stringer", stairs.stringer, advice: "Floor to floor along the slope. Allow extra for the cuts at each end."),
                tools.angleRow("angle", "Slope", stairs.angle),
                tools.lengthRow("comfort", "Two steps plus a tread", stairs.comfort, advice: comfort),
            ],
            marksTitle: "Height of each step from the lower floor",
            marks: stairs.marks.map { tools.formatter.primary(Quantity(amount: $0, dimension: 1), system: tools.system) },
            diagram: .stairs(
                stairs,
                riseTag: tools.dimension(stairs.totalRise, name: "Total rise"),
                runTag: tools.dimension(stairs.totalRun, name: "Total run", solved: true),
                stringerTag: tools.dimension(stairs.stringer, name: "Stringer", solved: true)
            ),
            footnote: footnote
        )
    }

    // MARK: Concrete

    private func solveConcrete(_ tools: Tools) -> JobOutcome {
        let isColumn = choice(JobKey.shape, default: JobKey.slab) == JobKey.column
        let shape: ConcreteShape
        let diagram: Diagram
        if isColumn {
            let diameter = length(JobKey.diameter), height = length(JobKey.height)
            shape = .column(diameter: diameter ?? 0, height: height ?? 0)
            diagram = .column(
                diameter: diameter, height: height,
                diameterTag: tools.dimension(diameter, name: "Diameter"),
                heightTag: tools.dimension(height, name: "Depth")
            )
        } else {
            let long = length(JobKey.length), wide = length(JobKey.width), thick = length(JobKey.thickness)
            shape = .slab(length: long ?? 0, width: wide ?? 0, thickness: thick ?? 0)
            diagram = .slab(
                length: long, width: wide, thickness: thick,
                lengthTag: tools.dimension(long, name: "Length"),
                widthTag: tools.dimension(wide, name: "Width"),
                thicknessTag: tools.dimension(thick, name: "Thickness")
            )
        }
        let footnote = "Bag counts use the usual yields printed on the bag. Check the bag you buy."
        guard case .success(let concrete) = Concrete.solve(shape, wastePercent: number(JobKey.waste) ?? 0, bags: ConcreteBag.standard(for: tools.system)) else {
            return JobOutcome(
                rows: [],
                marks: [],
                diagram: diagram,
                prompt: isColumn ? "Type the diameter and the depth." : "Type the length, width and thickness.",
                footnote: footnote
            )
        }
        var rows: [AnswerRow] = []
        if concrete.volume != concrete.net {
            rows.append(tools.volumeRow("net", "Before waste", concrete.net))
        }
        for bag in concrete.bags {
            rows.append(AnswerRow(
                id: "bag-" + bag.bag.id,
                label: "Bags",
                value: MeasureParts(pieces: [.number(String(bag.count)), .unit("× " + bag.bag.id)])
            ))
        }
        return JobOutcome(
            hero: tools.volumeRow("volume", "Concrete to order", concrete.volume),
            rows: rows,
            marks: [],
            diagram: diagram,
            footnote: footnote
        )
    }

    // MARK: Spacing

    private func solveSpacing(_ tools: Tools) -> JobOutcome {
        let long = length(JobKey.length)
        if choice(JobKey.mode, default: JobKey.gaps) == JobKey.centres {
            let spacing = length(JobKey.spacing)
            guard case .success(let answer) = Spacing.onCentre(length: long ?? 0, spacing: spacing ?? 0) else {
                return JobOutcome(
                    rows: [],
                    marks: [],
                    diagram: .setOut(
                        length: nil, pieces: [], hasPosts: false,
                        firstTag: tools.dimension(spacing, name: "Spacing"), firstTagAt: 0.1,
                        lengthTag: tools.dimension(long, name: "Length")
                    ),
                    prompt: long == nil ? "Type the length to lay out." : "Type the spacing, center to center."
                )
            }
            // Drawn at the width of a stud so the marks read as pieces.
            let half = 0.75
            let pieces = answer.marks.map { (start: $0 - half, end: $0 + half) }
            var rows: [AnswerRow] = []
            if answer.marks.count >= 2 {
                let last = answer.marks[answer.marks.count - 1] - answer.marks[answer.marks.count - 2]
                if abs(last - answer.gap) > 1e-6 {
                    rows.append(tools.lengthRow("last", "Last space", last, advice: "The end piece sits closer than the rest."))
                }
            }
            return JobOutcome(
                hero: tools.countRow("count", "Pieces", answer.count, advice: "One at each end and one on every mark between."),
                rows: rows,
                marksTitle: "Center of each piece from the start",
                marks: answer.marks.map { tools.formatter.primary(Quantity(amount: $0, dimension: 1), system: tools.system) },
                diagram: .setOut(
                    length: long, pieces: pieces, hasPosts: false,
                    firstTag: tools.dimension(answer.gap, name: "Spacing"), firstTagAt: answer.gap / 2,
                    lengthTag: tools.dimension(long, name: "Length")
                )
            )
        }
        let width = length(JobKey.pieceWidth), maxGap = length(JobKey.maxGap)
        let result = Spacing.equalGaps(length: long ?? 0, width: width ?? 0, maxGap: maxGap ?? 0)
        guard case .success(let answer) = result else {
            let prompt: String
            switch result {
            case .failure(.needWidth): prompt = "Type the width of one piece."
            case .failure(.needGap): prompt = "Type the widest gap your building rules allow."
            case .failure(.doesNotFit): prompt = "The piece is wider than the opening. Check the sizes."
            default: prompt = "Type the opening, post to post."
            }
            return JobOutcome(
                rows: [],
                marks: [],
                diagram: .setOut(
                    length: nil, pieces: [], hasPosts: true,
                    firstTag: Dimension(text: "Gap", kind: .name), firstTagAt: 0.1,
                    lengthTag: tools.dimension(long, name: "Opening")
                ),
                prompt: prompt
            )
        }
        let pieceWidth = width ?? 0
        return JobOutcome(
            hero: tools.countRow("count", "Pieces", answer.count),
            rows: [
                tools.lengthRow("gap", "Every gap", answer.gap, advice: "The same at both ends and between every piece."),
            ],
            marksTitle: "Near edge of each piece from the start",
            marks: answer.marks.map { tools.formatter.primary(Quantity(amount: $0, dimension: 1), system: tools.system) },
            diagram: .setOut(
                length: long, pieces: answer.marks.map { (start: $0, end: $0 + pieceWidth) }, hasPosts: true,
                firstTag: tools.dimension(answer.gap, name: "Gap", solved: true), firstTagAt: answer.gap / 2,
                lengthTag: tools.dimension(long, name: "Opening")
            ),
            footnote: "Gap rules differ from place to place. Check yours before you fix anything."
        )
    }

    // MARK: Area

    private func solveArea(_ tools: Tools, money: (Double) -> String) -> JobOutcome {
        let long = length(JobKey.length), wide = length(JobKey.width)
        let sheets = SheetSize.standard(for: tools.system)
        let sheet = sheets.first { $0.id == choices[JobKey.sheet] } ?? sheets[0]
        let result = AreaJob.solve(
            length: long ?? 0,
            width: wide ?? 0,
            depth: length(JobKey.depth),
            wastePercent: number(JobKey.waste) ?? 0,
            sheet: sheet,
            pricePerUnit: number(JobKey.price),
            system: tools.system
        )
        guard case .success(let answer) = result else {
            return JobOutcome(
                rows: [],
                marks: [],
                diagram: .floor(
                    length: nil, width: nil, sheet: sheet,
                    lengthTag: tools.dimension(long, name: "Length"),
                    widthTag: tools.dimension(wide, name: "Width"),
                    areaTag: nil
                ),
                prompt: "Type the length and the width."
            )
        }
        let hero = tools.areaRow("area", "Area", answer.area)
        var rows: [AnswerRow] = []
        if answer.areaWithWaste != answer.area {
            rows.append(tools.areaRow("withWaste", "With waste", answer.areaWithWaste))
        }
        rows.append(AnswerRow(
            id: "sheets",
            label: "Sheets",
            value: MeasureParts(pieces: [.number(String(answer.sheets)), .unit("× " + sheet.id)]),
            advice: "By area, with your waste added. Awkward rooms need more."
        ))
        rows.append(tools.lengthRow("perimeter", "All the way round", answer.perimeter, advice: "For baseboard, trim or edging."))
        if let volume = answer.volume {
            rows.append(tools.volumeRow("volume", "Volume to fill", volume))
        }
        if let cost = answer.cost {
            rows.append(AnswerRow(id: "cost", label: "Cost", value: MeasureParts(pieces: [.number(money(cost))]), advice: "Area with waste, times your price."))
        }
        return JobOutcome(
            hero: hero,
            rows: rows,
            marks: [],
            diagram: .floor(
                length: long, width: wide, sheet: sheet,
                lengthTag: tools.dimension(long, name: "Length"),
                widthTag: tools.dimension(wide, name: "Width"),
                areaTag: Dimension(text: hero.value.plain, kind: .solved)
            )
        )
    }
}
