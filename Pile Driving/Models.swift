import Foundation

private extension KeyedDecodingContainer {
    func decodeDefault(_ type: String.Type, forKey key: Key, defaultValue: String = "") -> String {
        (try? decodeIfPresent(type, forKey: key)) ?? defaultValue
    }

    func decodeDefault(_ type: Bool.Type, forKey key: Key, defaultValue: Bool = false) -> Bool {
        (try? decodeIfPresent(type, forKey: key)) ?? defaultValue
    }

    func decodeDefault<T: Decodable>(_ type: T.Type, forKey key: Key, defaultValue: T) -> T {
        (try? decodeIfPresent(type, forKey: key)) ?? defaultValue
    }
}

/* ---------------------------------------------------------------
   PILE DRIVING LOG — data model
   A field tool for recording pile driving blow counts by depth,
   with hammer-stroke estimation from blow-rate timing.
   Data is stored locally on this device as JSON.
------------------------------------------------------------------*/

/// Timestamps are stored as milliseconds since 1970 throughout,
/// matching the original field-log format.
func nowMs() -> Double { Date().timeIntervalSince1970 * 1000 }

struct Blow: Codable, Equatable {
    var t: Double
}

struct FootRecord: Codable, Equatable {
    var footMark: Double
    var blows: [Blow]
    var startTime: Double?
    var endTime: Double?
    var soilType: String = ""
}

struct CurrentFoot: Codable, Equatable {
    var footMark: Double = 0
    var blows: [Blow] = []
    var startTime: Double? = nil
}

/// One start/stop driving session — supports multiple pauses/resumes
/// (splices, interruptions, etc.) in one pile.
struct DriveSession: Codable, Equatable {
    var start: Double
    var end: Double?
}

enum CriteriaType: String, Codable {
    case none, blowsPerFoot, tipElevation
}

struct CriteriaRow: Codable, Equatable, Identifiable {
    var id = UUID()
    var blows: String = ""
    var strokeFt: String = ""
}

/// Structured stop conditions, used to trigger the on-screen alert while
/// driving. Separate from formData.drivingCriteria, which is the free-text
/// driving criteria field printed on the selected agency form.
struct Criteria: Codable, Equatable {
    var type: CriteriaType = .none
    /// e.g. 50 blows/ft @ 7.5' stroke, 45 @ 8.0', ...
    var blowsPerFootTable: [CriteriaRow] = [CriteriaRow()]
    var tipElevationFt: String = ""
    var practicalRefusalBlowsPerFoot: String = DOTAgency.scdot.practicalRefusalBlowsPerFoot
}

enum StrokeMethod: String, Codable {
    case formula, table
}

struct HammerTableRow: Codable, Equatable, Identifiable {
    var id = UUID()
    var bpm: String = ""
    var strokeFt: String = ""
}

struct Hammer: Codable, Equatable {
    var type: String = hammerTypes[0]
    var make: String = ""
    var model: String = ""
    var ramWeightLb: String = ""
    var ratedEnergyFtLb: String = ""
    var method: StrokeMethod = .formula
    var k: String = "4.025"
    var table: [HammerTableRow] = [HammerTableRow()]
}

enum DOTAgency: String, Codable, CaseIterable, Equatable {
    case scdot
    case gdot
    case tdot
    case fdot
    case ncdot
    case vdot

    var displayName: String {
        switch self {
        case .scdot: return "South Carolina DOT"
        case .gdot: return "Georgia DOT"
        case .tdot: return "Tennessee DOT"
        case .fdot: return "Florida DOT"
        case .ncdot: return "North Carolina DOT"
        case .vdot: return "Virginia DOT"
        }
    }

    var shortName: String {
        switch self {
        case .scdot: return "SCDOT"
        case .gdot: return "GDOT"
        case .tdot: return "TDOT"
        case .fdot: return "FDOT"
        case .ncdot: return "NCDOT"
        case .vdot: return "VDOT"
        }
    }

    var formTitle: String {
        switch self {
        case .scdot: return "Form 700.15"
        case .gdot, .tdot: return "Pile Driving Record"
        case .fdot: return "Form 700-010-60"
        case .ncdot: return "Pile Driving Data Form"
        case .vdot: return "Form C-1"
        }
    }

    var practicalRefusalBlowsPerFoot: String {
        switch self {
        case .scdot: return "120"
        case .gdot, .tdot, .fdot, .ncdot: return "240"
        case .vdot: return "120"
        }
    }

    var practicalRefusalDescription: String {
        switch self {
        case .scdot:
            return "5 blows in 1/2 inch at full stroke, or equivalent multiples. This is equivalent to 120 blows per foot."
        case .gdot:
            return "20 blows per inch with the hammer at the highest setting or Engineer-determined setting and less than 1/4 inch rebound per blow. This is equivalent to 240 blows per foot."
        case .tdot:
            return "240 blows per foot or fraction thereof, such as 5 blows in 1/4 inch."
        case .fdot:
            return "20 blows per inch with the hammer at the highest setting or Engineer-determined setting and less than 1/4 inch rebound per blow. This is equivalent to 240 blows per foot."
        case .ncdot:
            return "Refusal is commonly handled as 240 blows per foot, 20 blows per inch, or an equivalent set. NCDOT project provisions can control this value."
        case .vdot:
            return "VDOT bridge guidance treats 10 blows per inch or more as excessive hammer blow count. This is equivalent to 120 blows per foot; confirm the project driving criteria."
        }
    }
}

struct GDOTFormData: Codable, Equatable {
    var inspector = ""
    var countyRoute = ""
    var station = ""
    var footing = ""
    var payItemNumber = ""
    var workOrderNumber = ""
    var planTipElevation = ""
    var finalTipElevation = ""
    var pileHeadElevation = ""
    var groundElevation = ""
    var predrillMethod = ""
    var hammerCushion = ""
    var weather = ""
    var temperature = ""
    var projectEngineer = ""
    var remarks = ""

    var isEmpty: Bool {
        [
            inspector, countyRoute, station, footing, payItemNumber,
            workOrderNumber, planTipElevation, finalTipElevation,
            pileHeadElevation, groundElevation, predrillMethod, hammerCushion,
            weather, temperature, projectEngineer, remarks
        ].allSatisfy { $0.isEmpty }
    }
}

struct FDOTFormData: Codable, Equatable {
    var centerlinePierBentStation = ""
    var subcontractor = ""
    var payItemNumber = ""
    var workOrderNumber = ""
    var manufacturedBy = ""
    var manufacturerPileNumber = ""
    var hammerCushion = ""
    var dc2Elevation = ""
    var dcMaxStroke = ""
    var practicalRefusalMinStroke = ""
    var scourElevation = ""
    var tbmBmElevation = ""
    var tbmBmRodRead = ""
    var hiElevation = ""
    var preformedElevation = ""
    var groundRodRead = ""
    var bottomExcavationRodRead = ""
    var bottomExcavationElevation = ""
    var pileHeadRodRead = ""
    var pileHeadElevation = ""
    var pileTipElevation = ""
    var soilPlugElevation = ""
    var naturalGroundElevation = ""
    var plumbOrBatter = "PLUMB"
    var batterVertical = ""
    var batterHorizontal = ""
    var activity = "DRIVE Pile"
    var weather = ""
    var temperature = ""
    var activityNotes = ""
    var referenceDescription = "Template / reference elevation"
}

struct NCDOTFormData: Codable, Equatable {
    var personnel = ""
    var description = ""
    var tipNumber = ""
    var station = ""
    var initialDriveDate = ""
    var restrikeRedriveDate = ""
    var county = ""
    var jettingElevation = ""
    var embeddedLength = ""
    var helmetWeight = ""
    var hammerCushionMaterial = ""
    var hammerCushionArea = ""
    var hammerCushionThickness = ""
    var pileCushionMaterial = ""
    var pileCushionArea = ""
    var pileCushionThickness = ""
    var sheetNumber = ""
    var sheetCount = ""
    var remarks = ""
}

struct VDOTFormData: Codable, Equatable {
    var inspector = ""
    var pileDrivingContractor = ""
    var bearingCapacityRequired = ""
    var designPileCapacity = ""
    var substructureUnit = ""
    var nearestBoringNumber = ""
    var structureRange = ""
    var telephoneNumber = ""
    var payLength = ""
    var requiredBlowCount = ""
    var requiredStroke = ""
    var requiredBearingBPF = ""
    var practicalRefusalBPF = ""
    var absoluteRefusalBPF = ""
    var blowCountsReferencedFrom = ""
    var referenceElevation = ""
    var cutoffElevation = ""
    var groundElevation = ""
    var totalPileLength = ""
    var depthPenetration = ""
    var actualTipElevation = ""
    var planTipElevation = ""
    var verticalOrBatter = "Vert."
    var batterRatio = ""
    var preboredJettedElevation = ""
    var reboundInches = ""
    var reboundDepth = ""
    var calculationsComments = ""

    init() {}

    enum CodingKeys: String, CodingKey {
        case inspector, pileDrivingContractor, bearingCapacityRequired
        case designPileCapacity, substructureUnit, nearestBoringNumber
        case structureRange, telephoneNumber, payLength, requiredBlowCount
        case requiredStroke, requiredBearingBPF, practicalRefusalBPF
        case absoluteRefusalBPF, blowCountsReferencedFrom, referenceElevation
        case cutoffElevation, groundElevation, totalPileLength, depthPenetration
        case actualTipElevation, planTipElevation, verticalOrBatter, batterRatio
        case preboredJettedElevation, reboundInches, reboundDepth
        case calculationsComments
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        inspector = c.decodeDefault(String.self, forKey: .inspector)
        pileDrivingContractor = c.decodeDefault(String.self, forKey: .pileDrivingContractor)
        bearingCapacityRequired = c.decodeDefault(String.self, forKey: .bearingCapacityRequired)
        designPileCapacity = c.decodeDefault(String.self, forKey: .designPileCapacity)
        substructureUnit = c.decodeDefault(String.self, forKey: .substructureUnit)
        nearestBoringNumber = c.decodeDefault(String.self, forKey: .nearestBoringNumber)
        structureRange = c.decodeDefault(String.self, forKey: .structureRange)
        telephoneNumber = c.decodeDefault(String.self, forKey: .telephoneNumber)
        payLength = c.decodeDefault(String.self, forKey: .payLength)
        requiredBlowCount = c.decodeDefault(String.self, forKey: .requiredBlowCount)
        requiredStroke = c.decodeDefault(String.self, forKey: .requiredStroke)
        requiredBearingBPF = c.decodeDefault(String.self, forKey: .requiredBearingBPF)
        practicalRefusalBPF = c.decodeDefault(String.self, forKey: .practicalRefusalBPF)
        absoluteRefusalBPF = c.decodeDefault(String.self, forKey: .absoluteRefusalBPF)
        blowCountsReferencedFrom = c.decodeDefault(String.self, forKey: .blowCountsReferencedFrom)
        referenceElevation = c.decodeDefault(String.self, forKey: .referenceElevation)
        cutoffElevation = c.decodeDefault(String.self, forKey: .cutoffElevation)
        groundElevation = c.decodeDefault(String.self, forKey: .groundElevation)
        totalPileLength = c.decodeDefault(String.self, forKey: .totalPileLength)
        depthPenetration = c.decodeDefault(String.self, forKey: .depthPenetration)
        actualTipElevation = c.decodeDefault(String.self, forKey: .actualTipElevation)
        planTipElevation = c.decodeDefault(String.self, forKey: .planTipElevation)
        verticalOrBatter = c.decodeDefault(String.self, forKey: .verticalOrBatter, defaultValue: "Vert.")
        batterRatio = c.decodeDefault(String.self, forKey: .batterRatio)
        preboredJettedElevation = c.decodeDefault(String.self, forKey: .preboredJettedElevation)
        reboundInches = c.decodeDefault(String.self, forKey: .reboundInches)
        reboundDepth = c.decodeDefault(String.self, forKey: .reboundDepth)
        calculationsComments = c.decodeDefault(String.self, forKey: .calculationsComments)
    }
}

struct FormData: Codable, Equatable {
    var date = ""
    var contractNumber = ""
    var projectNumber = ""
    var roadNumber = ""
    var roadInfo = ""
    var pilePointExposedLengthSize = ""
    /// "Steel" | "Concrete" — determines which tip-elev column is used on pages 2-4
    var pileMaterial = ""
    /// Form 700.15 pages 2-4 far-right log column: "Stroke" | "Pressure"
    var logMeasurement = "Stroke"
    var serialNumber = ""
    var energyPerBlow = ""
    var operatingRate = ""
    var factoredDesignLoadTons = ""
    var nominalResistanceTons = ""
    var resistanceFactor = ""
    var requiredDrivingResistanceTons = ""
    var drivingCriteria = ""
    var achievedDrivingResistanceTons = ""
    var pileCushionTypeThickness = ""
    var requiredMinPenetration = ""
    var actualPenetration = ""
    var startTime = ""
    var stopTime = ""
    var pileFabricator = ""
    var datePileCast = ""
    var templateElev = ""; var templateElevNA = false
    var waterElev = ""; var waterElevNA = false
    var minConcreteTipElev = ""; var minConcreteTipElevNA = false
    var minSteelTipElev = ""; var minSteelTipElevNA = false
    var pileCutOffElev = ""; var pileCutOffElevNA = false
    var originalGroundElev = ""; var originalGroundElevNA = false
    var finalElevConcreteTip = ""; var finalElevConcreteTipNA = false
    var finalElevSteelTip = ""; var finalElevSteelTipNA = false
    var pgHoseLength = ""; var pgHoseLengthNA = false
    var pileCutOff = ""; var pileCutOffNA = false
    var elevExistingBridgeDeck = ""; var elevExistingBridgeDeckNA = false
    var pileRebound = ""; var pileReboundNA = false
    var pileVerticalAlignment = ""; var pileVerticalAlignmentNA = false
    var pileVarianceFromPlan = ""; var pileVarianceFromPlanNA = false
    var concreteBuildUpSplice = ""; var concreteBuildUpSpliceNA = false
    var concretePayLength = ""; var concretePayLengthNA = false
    var numSteelSplices = ""; var numSteelSplicesNA = false
    var steelPayLength = ""; var steelPayLengthNA = false
    var bottomElevPredrilledHole = ""; var bottomElevPredrilledHoleNA = false
    /// "Yes" | "No"
    var reinforcedPileTip = ""; var reinforcedPileTipNA = false
    var additionalInfo = ""
    var gdot = GDOTFormData()
    var tdot = GDOTFormData()
    var fdot = FDOTFormData()
    var ncdot = NCDOTFormData()
    var vdot = VDOTFormData()

    init() {}

    enum CodingKeys: String, CodingKey {
        case date, contractNumber, projectNumber, roadNumber, roadInfo
        case pilePointExposedLengthSize, pileMaterial, logMeasurement, serialNumber
        case energyPerBlow, operatingRate, factoredDesignLoadTons
        case nominalResistanceTons, resistanceFactor
        case requiredDrivingResistanceTons, drivingCriteria
        case achievedDrivingResistanceTons, pileCushionTypeThickness
        case requiredMinPenetration, actualPenetration, startTime, stopTime
        case pileFabricator, datePileCast, templateElev, templateElevNA
        case waterElev, waterElevNA, minConcreteTipElev, minConcreteTipElevNA
        case minSteelTipElev, minSteelTipElevNA, pileCutOffElev
        case pileCutOffElevNA, originalGroundElev, originalGroundElevNA
        case finalElevConcreteTip, finalElevConcreteTipNA, finalElevSteelTip
        case finalElevSteelTipNA, pgHoseLength, pgHoseLengthNA
        case pileCutOff, pileCutOffNA, elevExistingBridgeDeck
        case elevExistingBridgeDeckNA, pileRebound, pileReboundNA
        case pileVerticalAlignment, pileVerticalAlignmentNA
        case pileVarianceFromPlan, pileVarianceFromPlanNA
        case concreteBuildUpSplice, concreteBuildUpSpliceNA
        case concretePayLength, concretePayLengthNA, numSteelSplices
        case numSteelSplicesNA, steelPayLength, steelPayLengthNA
        case bottomElevPredrilledHole, bottomElevPredrilledHoleNA
        case reinforcedPileTip, reinforcedPileTipNA, additionalInfo
        case gdot, tdot, fdot, ncdot, vdot
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        date = c.decodeDefault(String.self, forKey: .date)
        contractNumber = c.decodeDefault(String.self, forKey: .contractNumber)
        projectNumber = c.decodeDefault(String.self, forKey: .projectNumber)
        roadNumber = c.decodeDefault(String.self, forKey: .roadNumber)
        roadInfo = c.decodeDefault(String.self, forKey: .roadInfo)
        pilePointExposedLengthSize = c.decodeDefault(String.self, forKey: .pilePointExposedLengthSize)
        pileMaterial = c.decodeDefault(String.self, forKey: .pileMaterial)
        logMeasurement = c.decodeDefault(String.self, forKey: .logMeasurement, defaultValue: "Stroke")
        serialNumber = c.decodeDefault(String.self, forKey: .serialNumber)
        energyPerBlow = c.decodeDefault(String.self, forKey: .energyPerBlow)
        operatingRate = c.decodeDefault(String.self, forKey: .operatingRate)
        factoredDesignLoadTons = c.decodeDefault(String.self, forKey: .factoredDesignLoadTons)
        nominalResistanceTons = c.decodeDefault(String.self, forKey: .nominalResistanceTons)
        resistanceFactor = c.decodeDefault(String.self, forKey: .resistanceFactor)
        requiredDrivingResistanceTons = c.decodeDefault(String.self, forKey: .requiredDrivingResistanceTons)
        drivingCriteria = c.decodeDefault(String.self, forKey: .drivingCriteria)
        achievedDrivingResistanceTons = c.decodeDefault(String.self, forKey: .achievedDrivingResistanceTons)
        pileCushionTypeThickness = c.decodeDefault(String.self, forKey: .pileCushionTypeThickness)
        requiredMinPenetration = c.decodeDefault(String.self, forKey: .requiredMinPenetration)
        actualPenetration = c.decodeDefault(String.self, forKey: .actualPenetration)
        startTime = c.decodeDefault(String.self, forKey: .startTime)
        stopTime = c.decodeDefault(String.self, forKey: .stopTime)
        pileFabricator = c.decodeDefault(String.self, forKey: .pileFabricator)
        datePileCast = c.decodeDefault(String.self, forKey: .datePileCast)
        templateElev = c.decodeDefault(String.self, forKey: .templateElev)
        templateElevNA = c.decodeDefault(Bool.self, forKey: .templateElevNA)
        waterElev = c.decodeDefault(String.self, forKey: .waterElev)
        waterElevNA = c.decodeDefault(Bool.self, forKey: .waterElevNA)
        minConcreteTipElev = c.decodeDefault(String.self, forKey: .minConcreteTipElev)
        minConcreteTipElevNA = c.decodeDefault(Bool.self, forKey: .minConcreteTipElevNA)
        minSteelTipElev = c.decodeDefault(String.self, forKey: .minSteelTipElev)
        minSteelTipElevNA = c.decodeDefault(Bool.self, forKey: .minSteelTipElevNA)
        pileCutOffElev = c.decodeDefault(String.self, forKey: .pileCutOffElev)
        pileCutOffElevNA = c.decodeDefault(Bool.self, forKey: .pileCutOffElevNA)
        originalGroundElev = c.decodeDefault(String.self, forKey: .originalGroundElev)
        originalGroundElevNA = c.decodeDefault(Bool.self, forKey: .originalGroundElevNA)
        finalElevConcreteTip = c.decodeDefault(String.self, forKey: .finalElevConcreteTip)
        finalElevConcreteTipNA = c.decodeDefault(Bool.self, forKey: .finalElevConcreteTipNA)
        finalElevSteelTip = c.decodeDefault(String.self, forKey: .finalElevSteelTip)
        finalElevSteelTipNA = c.decodeDefault(Bool.self, forKey: .finalElevSteelTipNA)
        pgHoseLength = c.decodeDefault(String.self, forKey: .pgHoseLength)
        pgHoseLengthNA = c.decodeDefault(Bool.self, forKey: .pgHoseLengthNA)
        pileCutOff = c.decodeDefault(String.self, forKey: .pileCutOff)
        pileCutOffNA = c.decodeDefault(Bool.self, forKey: .pileCutOffNA)
        elevExistingBridgeDeck = c.decodeDefault(String.self, forKey: .elevExistingBridgeDeck)
        elevExistingBridgeDeckNA = c.decodeDefault(Bool.self, forKey: .elevExistingBridgeDeckNA)
        pileRebound = c.decodeDefault(String.self, forKey: .pileRebound)
        pileReboundNA = c.decodeDefault(Bool.self, forKey: .pileReboundNA)
        pileVerticalAlignment = c.decodeDefault(String.self, forKey: .pileVerticalAlignment)
        pileVerticalAlignmentNA = c.decodeDefault(Bool.self, forKey: .pileVerticalAlignmentNA)
        pileVarianceFromPlan = c.decodeDefault(String.self, forKey: .pileVarianceFromPlan)
        pileVarianceFromPlanNA = c.decodeDefault(Bool.self, forKey: .pileVarianceFromPlanNA)
        concreteBuildUpSplice = c.decodeDefault(String.self, forKey: .concreteBuildUpSplice)
        concreteBuildUpSpliceNA = c.decodeDefault(Bool.self, forKey: .concreteBuildUpSpliceNA)
        concretePayLength = c.decodeDefault(String.self, forKey: .concretePayLength)
        concretePayLengthNA = c.decodeDefault(Bool.self, forKey: .concretePayLengthNA)
        numSteelSplices = c.decodeDefault(String.self, forKey: .numSteelSplices)
        numSteelSplicesNA = c.decodeDefault(Bool.self, forKey: .numSteelSplicesNA)
        steelPayLength = c.decodeDefault(String.self, forKey: .steelPayLength)
        steelPayLengthNA = c.decodeDefault(Bool.self, forKey: .steelPayLengthNA)
        bottomElevPredrilledHole = c.decodeDefault(String.self, forKey: .bottomElevPredrilledHole)
        bottomElevPredrilledHoleNA = c.decodeDefault(Bool.self, forKey: .bottomElevPredrilledHoleNA)
        reinforcedPileTip = c.decodeDefault(String.self, forKey: .reinforcedPileTip)
        reinforcedPileTipNA = c.decodeDefault(Bool.self, forKey: .reinforcedPileTipNA)
        additionalInfo = c.decodeDefault(String.self, forKey: .additionalInfo)
        gdot = c.decodeDefault(GDOTFormData.self, forKey: .gdot, defaultValue: GDOTFormData())
        tdot = c.decodeDefault(GDOTFormData.self, forKey: .tdot, defaultValue: GDOTFormData())
        fdot = c.decodeDefault(FDOTFormData.self, forKey: .fdot, defaultValue: FDOTFormData())
        ncdot = c.decodeDefault(NCDOTFormData.self, forKey: .ncdot, defaultValue: NCDOTFormData())
        vdot = c.decodeDefault(VDOTFormData.self, forKey: .vdot, defaultValue: VDOTFormData())
    }
}

struct Pile: Codable, Equatable, Identifiable {
    var id: String = UUID().uuidString
    var createdAt: Double = nowMs()
    /// Optional for backward compatibility with saved piles created before state-specific forms.
    var agency: DOTAgency? = .scdot
    var dotAgency: DOTAgency { agency ?? .scdot }
    var location = ""
    var structure = ""
    var bridgeBent = ""
    var pileNumber = ""
    var contractor = ""
    var pileType = ""
    var pileLengthFt = ""
    var startingFootMark: Double = 0
    var depthIncrement: Double = 1
    var criteria = Criteria()
    var hammer = Hammer()
    var formData = FormData()
    var feet: [FootRecord] = []
    var driveSessions: [DriveSession] = []
    var current = CurrentFoot()
    var finished = false
}

/// Lightweight entry kept in the pile index for the list screen.
struct PileMeta: Codable, Identifiable {
    var id: String
    var location: String
    var structure: String
    var bridgeBent: String
    var pileNumber: String
    var createdAt: Double
    var footCount: Int
    var finished: Bool

    init(_ p: Pile) {
        id = p.id
        location = p.location
        structure = p.structure
        bridgeBent = p.bridgeBent
        pileNumber = p.pileNumber
        createdAt = p.createdAt
        footCount = p.feet.count
        finished = p.finished
    }
}

/// User-maintained "Criteria & Tolerances" quick-reference item for the selected DOT.
struct SpecNote: Codable, Equatable, Identifiable {
    var id: String = UUID().uuidString
    var text: String

    /// Seeded note is intentionally conservative; project-specific provisions
    /// and agency revisions can change pile driving requirements.
    static func seed(for agency: DOTAgency) -> [SpecNote] {
        [
            SpecNote(
                id: "seed-\(agency.rawValue)-1",
                text: "Confirm pile driving criteria, refusal, tolerances, pay limits, and required record fields in the current \(agency.shortName) specifications and project special provisions before driving."
            )
        ]
    }
}
