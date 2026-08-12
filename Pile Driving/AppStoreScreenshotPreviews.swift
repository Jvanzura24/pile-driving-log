#if DEBUG
import SwiftUI
import PDFKit

@MainActor
private enum AppStoreDemoFactory {
    static let baseTime = 1_786_365_600_000.0
    private static let hour = 3_600_000.0
    private static let activeBlowCounts: [Int] = [
        9, 10, 11, 12, 12, 13, 14, 15,
        16, 17, 18, 20, 22, 24, 26, 28,
        31, 34, 37, 40, 43, 45, 47, 49
    ]
    private static let activeSoils: [String] = [
        "Loose fine sand", "", "", "Sandy clay", "", "", "", "Stiff clay",
        "", "", "", "", "", "Stiff clay", "", "",
        "", "Marl", "", "", "", "Marl", "", ""
    ]

    static var activePile: Pile {
        var pile = basePile(id: "screenshot-active", createdAt: baseTime - 2 * hour, bent: "4", pileNumber: "12")
        pile.criteria.type = .blowsPerFoot
        pile.criteria.blowsPerFootTable = [
            criteriaRow(blows: "45", stroke: "7.5"),
            criteriaRow(blows: "40", stroke: "8.0")
        ]
        pile.criteria.practicalRefusalBlowsPerFoot = "120"

        var clock = baseTime - 1.9 * hour
        for index in activeBlowCounts.indices {
            let bpm = 46.5 - Double(index) * 0.15
            let record = foot(mark: Double(index + 1), blows: activeBlowCounts[index], bpm: bpm, clock: &clock, soil: activeSoils[index])
            pile.feet.append(record)
        }

        pile.current = CurrentFoot(footMark: 25, blows: [], startTime: nil)
        var currentClock = baseTime - 12_000
        for _ in 0..<7 {
            currentClock += 60_000.0 / 43.0
            pile.current.blows.append(Blow(t: currentClock))
        }
        pile.current.startTime = pile.current.blows.first?.t
        pile.driveSessions = [
            DriveSession(start: baseTime - 1.9 * hour, end: baseTime - 1.2 * hour),
            DriveSession(start: baseTime - 0.6 * hour, end: nil)
        ]
        return pile
    }

    static var finishedPile: Pile {
        var pile = activePile
        pile.id = "screenshot-finished"
        pile.createdAt = baseTime - 6 * hour
        pile.bridgeBent = "4"
        pile.pileNumber = "11"
        pile.finished = true
        pile.current = CurrentFoot(footMark: 34, blows: [], startTime: nil)
        pile.driveSessions = [DriveSession(start: baseTime - 6 * hour, end: baseTime - 4.8 * hour)]
        pile.formData.startTime = "07:41"
        pile.formData.stopTime = "08:52"
        pile.formData.actualPenetration = "33 ft"
        pile.formData.achievedDrivingResistanceTons = "224"
        pile.formData.finalElevConcreteTip = "-20.6"
        return pile
    }

    static var fdotPile: Pile {
        var pile = activePile
        pile.id = "screenshot-fdot"
        pile.agency = .fdot
        pile.formData.fdot.centerlinePierBentStation = "STA 142+88.00"
        pile.formData.fdot.subcontractor = "Palmetto Bridge Builders"
        pile.formData.fdot.payItemNumber = "455-35-12"
        pile.formData.fdot.workOrderNumber = "WO-2411"
        pile.formData.fdot.manufacturedBy = "Coastal Precast"
        pile.formData.fdot.manufacturerPileNumber = "CP-12-88231"
        pile.formData.fdot.hammerCushion = "Micarta, 6 in"
        pile.formData.fdot.dc2Elevation = "-18.5"
        pile.formData.fdot.dcMaxStroke = "8.0"
        pile.formData.fdot.practicalRefusalMinStroke = "7.5"
        pile.formData.fdot.scourElevation = "-12.0"
        pile.formData.fdot.tbmBmElevation = "14.88"
        pile.formData.fdot.hiElevation = "17.42"
        pile.formData.fdot.pileTipElevation = "-20.6"
        pile.formData.fdot.weather = "Clear"
        pile.formData.fdot.temperature = "84 F"
        return pile
    }

    static var setupPile: Pile {
        var pile = activePile
        pile.id = "screenshot-setup"
        pile.depthIncrement = 0.5
        pile.hammer.method = .table
        pile.hammer.table = [hammerRow(bpm: "42", stroke: "8.4"), hammerRow(bpm: "46", stroke: "7.7"), hammerRow(bpm: "50", stroke: "7.1")]
        return pile
    }

    static func listStore() -> PileStore {
        let store = PileStore()
        store.save(finishedPile)
        store.save(activePile)
        var older = finishedPile
        older.id = "screenshot-older"
        older.createdAt = baseTime - 27 * hour
        older.bridgeBent = "3"
        older.pileNumber = "8"
        older.feet = Array(older.feet.prefix(29))
        store.save(older)
        return store
    }

    private static func basePile(id: String, createdAt: Double, bent: String, pileNumber: String) -> Pile {
        var pile = Pile()
        pile.id = id
        pile.createdAt = createdAt
        pile.location = "US-521 over Black River - Georgetown County, SC"
        pile.structure = "Bridge 2, NB Lanes"
        pile.bridgeBent = bent
        pile.pileNumber = pileNumber
        pile.contractor = "Palmetto Bridge Builders"
        pile.pileType = "18\" Square Prestressed Concrete"
        pile.pileLengthFt = "75"
        pile.hammer.type = "Diesel - open end"
        pile.hammer.make = "Delmag"
        pile.hammer.model = "D19-42"
        pile.hammer.ramWeightLb = "4009"
        pile.hammer.ratedEnergyFtLb = "42800"

        var form = FormData()
        form.date = "08/10/2026"
        form.contractNumber = "8.2411"
        form.projectNumber = "P029882"
        form.roadNumber = "US-521"
        form.roadInfo = "US-521 NB over Black River"
        form.pileMaterial = "Concrete"
        form.serialNumber = "D42-88231"
        form.energyPerBlow = "42,800 ft-lb"
        form.operatingRate = "42-48 BPM"
        form.factoredDesignLoadTons = "110"
        form.nominalResistanceTons = "220"
        form.resistanceFactor = "0.50"
        form.requiredDrivingResistanceTons = "220"
        form.drivingCriteria = "45 blows/ft @ 7.5' stroke (220 tons)"
        form.pileCushionTypeThickness = "Plywood, 6 in"
        form.requiredMinPenetration = "30 ft"
        form.startTime = "09:02"
        form.pileFabricator = "Coastal Precast, Ravenel SC"
        form.datePileCast = "05/02/2026"
        form.templateElev = "12.500"
        form.waterElevNA = true
        form.minConcreteTipElev = "-32.0"
        form.minSteelTipElevNA = true
        form.pileCutOffElev = "18.25"
        form.originalGroundElev = "9.8"
        pile.formData = form
        return pile
    }

    private static func criteriaRow(blows: String, stroke: String) -> CriteriaRow {
        var row = CriteriaRow()
        row.blows = blows
        row.strokeFt = stroke
        return row
    }

    private static func hammerRow(bpm: String, stroke: String) -> HammerTableRow {
        var row = HammerTableRow()
        row.bpm = bpm
        row.strokeFt = stroke
        return row
    }

    private static func foot(mark: Double, blows: Int, bpm: Double, clock: inout Double, soil: String) -> FootRecord {
        var blowList: [Blow] = []
        let interval = 60_000.0 / bpm
        for index in 0..<blows {
            clock += interval * (0.96 + Double(index % 5) * 0.02)
            blowList.append(Blow(t: clock))
        }
        clock += 24_000
        return FootRecord(footMark: mark, blows: blowList, startTime: blowList.first?.t, endTime: blowList.last?.t, soilType: soil)
    }
}

private struct ScreenshotListHost: View {
    @StateObject private var store = AppStoreDemoFactory.listStore()

    var body: some View {
        PileListView(store: store, error: "", onOpen: { _ in }, onNew: {})
    }
}

private struct ScreenshotDrivingHost: View {
    @State private var pile = AppStoreDemoFactory.activePile

    var body: some View {
        DrivingLogView(pile: $pile, onPersist: { _ in }, onEditSetup: {}, onEditFormData: {}, onFinish: {}, onBack: {})
    }
}

private struct ScreenshotSummaryHost: View {
    @State private var pile = AppStoreDemoFactory.finishedPile

    var body: some View {
        SummaryView(pile: $pile, onPersist: { _ in }, onEditFormData: {}, onBack: {}, onReopen: {})
    }
}

private struct ScreenshotPDFHost: View {
    var body: some View {
        DemoPDFScreen(pile: AppStoreDemoFactory.finishedPile, onBack: {})
    }
}

private struct ScreenshotDOTSelectionHost: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            PileSetupView(pile: AppStoreDemoFactory.setupPile, onCancel: {}, onAgencyChange: { _ in }, onSave: { _ in })
            DOTSelectionDropdown()
                .padding(.top, 188)
                .padding(.horizontal, 20)
        }
    }
}

private struct DOTSelectionDropdown: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(DOTAgency.allCases, id: \.rawValue) { agency in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(agency.displayName)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.text)
                        Text(agency.formTitle)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Theme.textDim)
                    }
                    Spacer()
                    Text(agency.shortName)
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundStyle(agency == .scdot ? Theme.accentText : Theme.accent)
                        .padding(.vertical, 5)
                        .padding(.horizontal, 7)
                        .background(agency == .scdot ? Theme.accent : Theme.accent.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                    if agency == .scdot {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Theme.accent)
                    }
                }
                .padding(.vertical, 9)
                .padding(.horizontal, 12)
                .background(agency == .scdot ? Theme.accent.opacity(0.08) : Color.clear)
                .overlay(alignment: .bottom) {
                    if agency != DOTAgency.allCases.last {
                        Theme.line.frame(height: 1)
                    }
                }
            }
        }
        .background(Theme.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.55), radius: 18, x: 0, y: 10)
    }
}

private struct AppStoreScreenshot<Content: View>: View {
    let title: String
    let subtitle: String
    let badge: String
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x101418), Color(hex: 0x18222A), Color(hex: 0x211A14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 54) {
                VStack(spacing: 18) {
                    Text(badge.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .kerning(1.2)
                        .foregroundStyle(Theme.accent)
                    Text(title)
                        .font(.system(size: 28, weight: .black))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.text)
                        .lineSpacing(2)
                        .minimumScaleFactor(0.72)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.textDim)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(2)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 32)

                PhoneFrame {
                    content
                }

                Spacer(minLength: 12)
            }
            .padding(.horizontal, 24)
        }
        .frame(width: 430, height: 932)
    }
}

private struct PhoneFrame<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(Color.black)
                .shadow(color: .black.opacity(0.55), radius: 18, x: 0, y: 10)
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1.5)
                .padding(3)
            content
                .frame(width: 393, height: 852)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .scaleEffect(0.78)
                .allowsHitTesting(false)
            Capsule()
                .fill(Color.black)
                .frame(width: 110, height: 25)
                .padding(.top, 10)
        }
        .frame(width: 326, height: 708)
        .clipped()
    }
}

#Preview("01 List", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Every pile in one field log",
        subtitle: "Track active and finished records on-device.",
        badge: "Pile Driving"
    ) {
        ScreenshotListHost()
    }
}

#Preview("02 Driving", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Tap blows while you drive",
        subtitle: "Live stroke, BPM, tip elevation, and refusal alerts.",
        badge: "Live Log"
    ) {
        ScreenshotDrivingHost()
    }
}

#Preview("03 Setup", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Set criteria before the hammer starts",
        subtitle: "DOT selection, depth increments, hammer presets, and stroke tables are built in.",
        badge: "Setup"
    ) {
        PileSetupView(pile: AppStoreDemoFactory.setupPile, onCancel: {}, onAgencyChange: { _ in }, onSave: { _ in })
    }
}

#Preview("04 DOT Details", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Fill state forms from the job site",
        subtitle: "SCDOT, FDOT, GDOT, TDOT, NCDOT, and VDOT forms.",
        badge: "DOT Forms"
    ) {
        FormDataView(pile: AppStoreDemoFactory.fdotPile, onCancel: {}, onSave: { _ in })
    }
}

#Preview("05 Summary", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Review, edit, and export",
        subtitle: "Blow logs, soil notes, CSV, PDF, and Excel outputs are ready at closeout.",
        badge: "Closeout"
    ) {
        ScreenshotSummaryHost()
    }
}

#Preview("06 PDF", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Generate the finished form",
        subtitle: "Create shareable agency paperwork from field data.",
        badge: "Export"
    ) {
        ScreenshotPDFHost()
    }
}

#Preview("07 DOT Selection", traits: .fixedLayout(width: 430, height: 932)) {
    AppStoreScreenshot(
        title: "Choose the DOT form you need",
        subtitle: "Active support for SCDOT, FDOT, GDOT, TDOT, NCDOT, and VDOT.",
        badge: "State DOTs"
    ) {
        ScreenshotDOTSelectionHost()
    }
}
#endif
