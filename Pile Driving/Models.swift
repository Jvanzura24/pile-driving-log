import Foundation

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
/// field printed on the 700.15 form.
struct Criteria: Codable, Equatable {
    var type: CriteriaType = .none
    /// e.g. 50 blows/ft @ 7.5' stroke, 45 @ 8.0', ...
    var blowsPerFootTable: [CriteriaRow] = [CriteriaRow()]
    var tipElevationFt: String = ""
    var practicalRefusalBlowsPerFoot: String = "120"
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

/// Fields specific to SCDOT Form 700.15 (Pile Driving Log), Rev. 12/2024.
/// Values here are the "planned" fields (page 1); as-built fields (start/stop
/// time, actual penetration, final tip elevations, etc.) are filled in from
/// the field record once driving is complete.
struct FormData: Codable, Equatable {
    var date = ""
    var contractNumber = ""
    var projectNumber = ""
    var roadNumber = ""
    var roadInfo = ""
    var pilePointExposedLengthSize = ""
    /// "Steel" | "Concrete" — determines which tip-elev column is used on pages 2-4
    var pileMaterial = ""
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
}

struct Pile: Codable, Equatable, Identifiable {
    var id: String = UUID().uuidString
    var createdAt: Double = nowMs()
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

/// User-maintained "Criteria & Tolerances" quick-reference item for Section 711.
struct SpecNote: Codable, Equatable, Identifiable {
    var id: String = UUID().uuidString
    var text: String

    /// Seed item traces to a source confirmed against the actual current spec —
    /// everything else is left for the user to add from their own copy of
    /// Section 711, since project-specific special provisions and revisions
    /// can change these values.
    static let seed = [
        SpecNote(
            id: "seed-1",
            text: "Practical refusal: 5 blows in 1/2\" at full stroke (or equivalent multiples) = 120 blows/ft. [SCDOT 2025 Standard Specifications, Subsection 711.3.6]"
        )
    ]
}
