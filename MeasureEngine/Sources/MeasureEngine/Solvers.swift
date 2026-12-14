import Foundation

// The jobs. Each takes what the user knows and works out the rest.
// Lengths go in and come out in inches, so the screens can show them in any unit.

// MARK: - Right angle and rafter

/// A right-angled triangle: a roof rafter, a ramp, a brace or squaring up a corner.
public struct RightAngle: Equatable, Sendable {
    public var rise: Double
    public var run: Double
    public var diagonal: Double

    /// The slope in degrees up from level.
    public var angle: Double { atan2(rise, run) * 180 / .pi }
    /// Inches of rise for every 12 inches of run: a "6 in 12" roof is 6.
    public var pitch: Double { run == 0 ? 0 : rise / run * 12 }
    /// Rise as a percentage of run.
    public var grade: Double { run == 0 ? 0 : rise / run * 100 }
    /// The saw angle for the cut that sits upright (against the ridge).
    public var plumbCut: Double { angle }
    /// The saw angle for the cut that sits flat (on the wall plate).
    public var levelCut: Double { 90 - angle }

    public enum Problem: Error, Equatable, Sendable {
        /// Fewer than two values, or values that are zero or less.
        case needTwoValues
        /// The diagonal is not the longest side.
        case diagonalTooShort
        /// Rise, run and diagonal were all given and do not make a right angle.
        case tooManyValues
    }

    /// Solves from any two of rise, run, diagonal and pitch (inches of rise per 12 of run).
    public static func solve(rise: Double? = nil, run: Double? = nil, diagonal: Double? = nil, pitch: Double? = nil) -> Result<RightAngle, Problem> {
        func usable(_ value: Double?) -> Double? {
            guard let value, value > 0, value.isFinite else { return nil }
            return value
        }
        let rise = usable(rise), run = usable(run), diagonal = usable(diagonal), pitch = usable(pitch)
        let lengths = [rise, run, diagonal].compactMap { $0 }.count
        if lengths == 3 { return .failure(.tooManyValues) }
        if let rise, let run {
            return .success(RightAngle(rise: rise, run: run, diagonal: (rise * rise + run * run).squareRoot()))
        }
        if let rise, let diagonal {
            guard diagonal > rise else { return .failure(.diagonalTooShort) }
            return .success(RightAngle(rise: rise, run: (diagonal * diagonal - rise * rise).squareRoot(), diagonal: diagonal))
        }
        if let run, let diagonal {
            guard diagonal > run else { return .failure(.diagonalTooShort) }
            return .success(RightAngle(rise: (diagonal * diagonal - run * run).squareRoot(), run: run, diagonal: diagonal))
        }
        guard let pitch else { return .failure(.needTwoValues) }
        let slope = pitch / 12
        if let run {
            let rise = run * slope
            return .success(RightAngle(rise: rise, run: run, diagonal: (rise * rise + run * run).squareRoot()))
        }
        if let rise {
            let run = rise / slope
            return .success(RightAngle(rise: rise, run: run, diagonal: (rise * rise + run * run).squareRoot()))
        }
        if let diagonal {
            let run = diagonal / (1 + slope * slope).squareRoot()
            return .success(RightAngle(rise: run * slope, run: run, diagonal: diagonal))
        }
        return .failure(.needTwoValues)
    }
}

// MARK: - Stairs

/// A straight flight of stairs from one floor to the next.
public struct Stairs: Equatable, Sendable {
    /// How many steps up, counting the last step onto the top floor.
    public var risers: Int
    /// The exact height of each step.
    public var riserHeight: Double
    /// One fewer than the risers: the top floor is the last tread.
    public var treads: Int
    public var treadDepth: Double
    /// How far the flight reaches along the floor.
    public var totalRun: Double
    public var totalRise: Double
    /// The sloping length of the stringer between the two floors.
    public var stringer: Double
    /// The slope in degrees.
    public var angle: Double
    /// Twice the riser plus the tread: a comfortable stair is about 24 to 25 inches (600 to 630 mm).
    public var comfort: Double
    /// The height of the top of every step above the lower floor, for marking out.
    public var marks: [Double]

    public enum Problem: Error, Equatable, Sendable {
        case needTotalRise
        case needRiserLimit
        case needTreadDepth
    }

    /// - Parameters:
    ///   - totalRise: floor to floor height.
    ///   - maxRiser: the tallest step allowed (7 3/4 in is common in the US, 220 mm in the UK).
    ///   - treadDepth: the going of each tread.
    public static func solve(totalRise: Double, maxRiser: Double, treadDepth: Double) -> Result<Stairs, Problem> {
        guard totalRise > 0, totalRise.isFinite else { return .failure(.needTotalRise) }
        guard maxRiser > 0, maxRiser.isFinite else { return .failure(.needRiserLimit) }
        guard treadDepth > 0, treadDepth.isFinite else { return .failure(.needTreadDepth) }
        // A hair of tolerance, so 93 in at 7 3/4 in is 12 steps and not 13.
        let risers = max(1, Int((totalRise / maxRiser - 1e-9).rounded(.up)))
        guard risers <= 500 else { return .failure(.needRiserLimit) }
        let riser = totalRise / Double(risers)
        let treads = risers - 1
        let run = Double(treads) * treadDepth
        return .success(Stairs(
            risers: risers,
            riserHeight: riser,
            treads: treads,
            treadDepth: treadDepth,
            totalRun: run,
            totalRise: totalRise,
            stringer: (totalRise * totalRise + run * run).squareRoot(),
            angle: atan2(riser, treadDepth) * 180 / .pi,
            comfort: 2 * riser + treadDepth,
            marks: (1...risers).map { Double($0) * riser }
        ))
    }
}

// MARK: - Concrete

public enum ConcreteShape: Equatable, Sendable {
    /// A slab or a strip footing.
    case slab(length: Double, width: Double, thickness: Double)
    /// A round column or post hole.
    case column(diameter: Double, height: Double)
}

/// A size of ready-mix bag.
public struct ConcreteBag: Equatable, Sendable, Identifiable {
    public var id: String
    /// Cubic inches of mixed concrete one bag makes.
    public var yield: Double

    /// US bags, by the makers' usual yields: 0.30, 0.45 and 0.60 cubic feet.
    public static let pounds40 = ConcreteBag(id: "40 lb", yield: 0.30 * 1728)
    public static let pounds60 = ConcreteBag(id: "60 lb", yield: 0.45 * 1728)
    public static let pounds80 = ConcreteBag(id: "80 lb", yield: 0.60 * 1728)
    /// Metric bags at the same density as the US figures (about 2,136 kg per cubic metre).
    public static let kilos20 = ConcreteBag(id: "20 kg", yield: 20 / 2136 * 61_023.7441)
    public static let kilos25 = ConcreteBag(id: "25 kg", yield: 25 / 2136 * 61_023.7441)

    public static func standard(for system: UnitSystem) -> [ConcreteBag] {
        system == .imperial ? [.pounds80, .pounds60, .pounds40] : [.kilos25, .kilos20]
    }
}

public struct Concrete: Equatable, Sendable {
    /// Cubic inches, before the allowance for waste.
    public var net: Double
    /// Cubic inches to order, with waste added.
    public var volume: Double
    public var bags: [BagCount]

    public struct BagCount: Equatable, Sendable, Identifiable {
        public var bag: ConcreteBag
        public var count: Int
        public var id: String { bag.id }
    }

    public enum Problem: Error, Equatable, Sendable {
        case needSizes
    }

    public static func solve(_ shape: ConcreteShape, wastePercent: Double = 0, bags: [ConcreteBag]) -> Result<Concrete, Problem> {
        let net: Double
        switch shape {
        case .slab(let length, let width, let thickness):
            guard length > 0, width > 0, thickness > 0 else { return .failure(.needSizes) }
            net = length * width * thickness
        case .column(let diameter, let height):
            guard diameter > 0, height > 0 else { return .failure(.needSizes) }
            net = .pi * diameter * diameter / 4 * height
        }
        guard net.isFinite else { return .failure(.needSizes) }
        let volume = net * (1 + max(0, wastePercent) / 100)
        let counts = bags.map { BagCount(bag: $0, count: Int((volume / $0.yield - 1e-9).rounded(.up))) }
        return .success(Concrete(net: net, volume: volume, bags: counts))
    }
}

// MARK: - Spacing marks

/// Setting things out evenly along a length: balusters, pickets, studs, joists.
public struct Spacing: Equatable, Sendable {
    public var count: Int
    /// The clear gap between pieces (equal gaps), or the centre-to-centre spacing (on centre).
    public var gap: Double
    /// Where to pencil each piece along the tape, measured from the start.
    /// Equal gaps: the near edge of each piece. On centre: the centre of each piece.
    public var marks: [Double]

    public enum Problem: Error, Equatable, Sendable {
        case needLength
        case needWidth
        case needGap
        /// The piece is wider than the opening.
        case doesNotFit
    }

    /// Fits as few pieces as will keep every gap at or under `maxGap`, then makes all the gaps equal,
    /// including the gaps at both ends. This is the baluster rule: no gap wider than the limit.
    public static func equalGaps(length: Double, width: Double, maxGap: Double) -> Result<Spacing, Problem> {
        guard length > 0, length.isFinite else { return .failure(.needLength) }
        guard width > 0, width.isFinite else { return .failure(.needWidth) }
        guard maxGap > 0, maxGap.isFinite else { return .failure(.needGap) }
        guard width <= length else { return .failure(.doesNotFit) }
        let needed = ((length - maxGap) / (width + maxGap) - 1e-9).rounded(.up)
        let count = max(0, Int(needed))
        guard count <= 2000 else { return .failure(.needGap) }
        let gap = (length - Double(count) * width) / Double(count + 1)
        let marks = (0..<count).map { gap + Double($0) * (width + gap) }
        return .success(Spacing(count: count, gap: gap, marks: marks))
    }

    /// Marks every `spacing` from the start, with a piece at the start and one at the end: studs at 16 in centres.
    public static func onCentre(length: Double, spacing: Double) -> Result<Spacing, Problem> {
        guard length > 0, length.isFinite else { return .failure(.needLength) }
        guard spacing > 0, spacing.isFinite else { return .failure(.needGap) }
        let steps = Int((length / spacing + 1e-9).rounded(.down))
        guard steps <= 2000 else { return .failure(.needGap) }
        var marks = (0...steps).map { Double($0) * spacing }
        if let last = marks.last, length - last > 1e-6 {
            marks.append(length)
        }
        return .success(Spacing(count: marks.count, gap: spacing, marks: marks))
    }
}

// MARK: - Area and sheets

/// A sheet of plasterboard, plywood or similar.
public struct SheetSize: Equatable, Sendable, Identifiable {
    public var id: String
    public var width: Double
    public var length: Double

    public var area: Double { width * length }

    public static let feet4x8 = SheetSize(id: "4 × 8 ft", width: 48, length: 96)
    public static let feet4x10 = SheetSize(id: "4 × 10 ft", width: 48, length: 120)
    public static let feet4x12 = SheetSize(id: "4 × 12 ft", width: 48, length: 144)
    public static let metric1200x2400 = SheetSize(id: "1200 × 2400", width: 1200 / 25.4, length: 2400 / 25.4)
    public static let metric1200x3000 = SheetSize(id: "1200 × 3000", width: 1200 / 25.4, length: 3000 / 25.4)

    public static func standard(for system: UnitSystem) -> [SheetSize] {
        system == .imperial ? [.feet4x8, .feet4x10, .feet4x12] : [.metric1200x2400, .metric1200x3000]
    }
}

/// A rectangle of floor, wall or ceiling.
public struct AreaJob: Equatable, Sendable {
    /// Square inches, before waste.
    public var area: Double
    /// Square inches with waste added.
    public var areaWithWaste: Double
    /// Once round the edge, for skirting, trim or edging.
    public var perimeter: Double
    /// Cubic inches when a depth was given.
    public var volume: Double?
    public var sheets: Int
    /// Area with waste, times the price for one square foot or square metre.
    public var cost: Double?

    public enum Problem: Error, Equatable, Sendable {
        case needSizes
    }

    /// - Parameters:
    ///   - pricePerUnit: the price of one square foot (imperial) or one square metre (metric).
    public static func solve(
        length: Double,
        width: Double,
        depth: Double? = nil,
        wastePercent: Double = 0,
        sheet: SheetSize,
        pricePerUnit: Double? = nil,
        system: UnitSystem
    ) -> Result<AreaJob, Problem> {
        guard length > 0, width > 0, length.isFinite, width.isFinite else { return .failure(.needSizes) }
        let area = length * width
        let padded = area * (1 + max(0, wastePercent) / 100)
        var volume: Double?
        if let depth, depth > 0 { volume = area * depth }
        var cost: Double?
        if let pricePerUnit, pricePerUnit > 0 {
            let unit: LengthUnit = system == .imperial ? .feet : .metres
            cost = padded / (unit.inches * unit.inches) * pricePerUnit
        }
        return .success(AreaJob(
            area: area,
            areaWithWaste: padded,
            perimeter: 2 * (length + width),
            volume: volume,
            sheets: Int((padded / sheet.area - 1e-9).rounded(.up)),
            cost: cost
        ))
    }
}
