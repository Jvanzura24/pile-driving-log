#if DEBUG && canImport(UIKit)
import Foundation
import SwiftUI
#if canImport(PDFKit)
import PDFKit
#endif

/* ---------------------------------------------------------------
   Screenshot demo data — DEBUG builds only.
   Activated by the "-demoData" launch argument (Edit Scheme →
   Run → Arguments). Seeds realistic piles so App Store screenshots
   show a working job site instead of an empty list. Blow timestamps
   are generated at plausible diesel-hammer rates (42-47 BPM) so the
   live stroke, BPM, and depth-gauge readouts all compute correctly.
------------------------------------------------------------------*/

extension PileStore {

    func seedDemoDataIfRequested() {
        guard CommandLine.arguments.contains("-demoData"),
              !index.contains(where: { $0.id.hasPrefix("demo-") })
        else { return }

        let now = nowMs()
        let hour = 3_600_000.0

        // ---- Pile A: mid-drive, shown on the driving screen ----
        var a = Pile()
        a.id = "demo-a"
        a.createdAt = now - 2 * hour
        a.location = "US-521 over Black River — Georgetown County, SC"
        a.structure = "Bridge 2, NB Lanes"
        a.bridgeBent = "4"
        a.pileNumber = "12"
        a.contractor = "Palmetto Bridge Builders"
        a.pileType = "18\" Square Prestressed Concrete"
        a.pileLengthFt = "75"
        a.hammer.type = "Diesel — open end"
        a.hammer.make = "Delmag"
        a.hammer.model = "D19-42"
        a.hammer.ramWeightLb = "4009"
        a.hammer.ratedEnergyFtLb = "42800"
        a.criteria.type = .blowsPerFoot
        a.criteria.blowsPerFootTable = [
            {
                var r = CriteriaRow(); r.blows = "45"; r.strokeFt = "7.5"; return r
            }(),
            {
                var r = CriteriaRow(); r.blows = "40"; r.strokeFt = "8.0"; return r
            }(),
        ]
        a.criteria.practicalRefusalBlowsPerFoot = "120"

        var fd = FormData()
        fd.date = demoDateString()
        fd.contractNumber = "8.2411"
        fd.projectNumber = "P029882"
        fd.roadNumber = "US-521"
        fd.roadInfo = "US-521 NB over Black River"
        fd.pileMaterial = "Concrete"
        fd.serialNumber = "D42-88231"
        fd.energyPerBlow = "42,800 ft-lb"
        fd.operatingRate = "42–48 BPM"
        fd.factoredDesignLoadTons = "110"
        fd.nominalResistanceTons = "220"
        fd.resistanceFactor = "0.50"
        fd.requiredDrivingResistanceTons = "220"
        fd.drivingCriteria = "45 blows/ft @ 7.5' stroke (220 tons)"
        fd.pileCushionTypeThickness = "Plywood, 6 in"
        fd.requiredMinPenetration = "30 ft"
        fd.startTime = "09:02"
        fd.pileFabricator = "Coastal Precast, Ravenel SC"
        fd.datePileCast = "05/02/2026"
        fd.templateElev = "12.500"
        fd.waterElevNA = true
        fd.minConcreteTipElev = "-32.0"
        fd.minSteelTipElevNA = true
        fd.pileCutOffElev = "18.25"
        fd.originalGroundElev = "9.8"
        a.formData = fd

        // Blow counts ramp up as the pile finds bearing.
        let blowsA = [9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 20,
                      22, 24, 26, 28, 31, 34, 37, 40, 43, 45, 47, 49]
        let soilsA = ["Loose fine sand", "", "", "Sandy clay", "", "",
                      "", "Stiff clay", "", "", "", "",
                      "", "Stiff clay", "", "", "", "Marl",
                      "", "", "", "Marl", "", ""]
        var clock = now - 1.9 * hour
        for (i, blows) in blowsA.enumerated() {
            a.feet.append(demoFoot(mark: Double(i + 1), blows: blows,
                                   bpm: 46.5 - Double(i) * 0.15, clock: &clock, soil: soilsA[i]))
        }
        // A few blows into the current foot, with the drive timer running.
        a.current = CurrentFoot(footMark: 25, blows: [], startTime: nil)
        var t = now - 12_000.0
        for _ in 0..<7 {
            t += 60_000.0 / 43.0
            a.current.blows.append(Blow(t: t))
        }
        a.current.startTime = a.current.blows.first?.t
        a.driveSessions = [
            DriveSession(start: now - 1.9 * hour, end: now - 1.2 * hour),
            DriveSession(start: now - 0.6 * hour, end: nil),
        ]

        // ---- Pile B: finished earlier today ----
        var b = demoFinishedPile(
            id: "demo-b", createdAt: now - 6 * hour, bent: "4", pile: "11",
            base: a, feetCount: 33, startBlows: 8,
            start: now - 6 * hour, stop: now - 4.8 * hour,
            startClock: "07:41", stopClock: "08:52"
        )
        b.formData.actualPenetration = "33 ft"
        b.formData.achievedDrivingResistanceTons = "224"
        b.formData.finalElevConcreteTip = "-20.6"

        // ---- Pile C: finished yesterday ----
        var c = demoFinishedPile(
            id: "demo-c", createdAt: now - 27 * hour, bent: "3", pile: "8",
            base: a, feetCount: 29, startBlows: 10,
            start: now - 27 * hour, stop: now - 25.9 * hour,
            startClock: "13:05", stopClock: "14:11"
        )
        c.formData.actualPenetration = "29 ft"
        c.formData.achievedDrivingResistanceTons = "221"
        c.formData.finalElevConcreteTip = "-16.4"

        // Oldest first so the index shows newest at the top.
        save(c)
        save(b)
        save(a)
    }

    func demoFinishedPile(
        id: String, createdAt: Double, bent: String, pile pileNumber: String,
        base: Pile, feetCount: Int, startBlows: Int,
        start: Double, stop: Double, startClock: String, stopClock: String
    ) -> Pile {
        var p = base
        p.id = id
        p.createdAt = createdAt
        p.bridgeBent = bent
        p.pileNumber = pileNumber
        p.finished = true
        p.feet = []
        p.current = CurrentFoot(footMark: Double(feetCount + 1), blows: [], startTime: nil)
        p.driveSessions = [DriveSession(start: start, end: stop)]
        p.formData.startTime = startClock
        p.formData.stopTime = stopClock

        let soils = ["Loose fine sand", "Sandy clay", "Stiff clay", "Marl"]
        var clock = start
        for i in 0..<feetCount {
            let ramp = Double(i) / Double(max(feetCount - 1, 1))
            let blows = startBlows + Int(ramp * ramp * 42)
            let soil = i % 7 == 0 ? soils[min(i / 8, soils.count - 1)] : ""
            p.feet.append(demoFoot(mark: Double(i + 1), blows: blows,
                                   bpm: 46.5 - ramp * 3.5, clock: &clock, soil: soil))
        }
        return p
    }

    /// One foot of blows at roughly the given rate, with natural variation.
    func demoFoot(mark: Double, blows: Int, bpm: Double, clock: inout Double, soil: String) -> FootRecord {
        var arr: [Blow] = []
        let interval = 60_000.0 / bpm
        for _ in 0..<blows {
            clock += interval * Double.random(in: 0.95...1.05)
            arr.append(Blow(t: clock))
        }
        clock += Double.random(in: 15_000...40_000)   // repositioning gap between feet
        return FootRecord(footMark: mark, blows: arr,
                          startTime: arr.first?.t, endTime: arr.last?.t, soilType: soil)
    }

    func demoDateString() -> String {
        let f = DateFormatter()
        f.dateFormat = "MM/dd/yyyy"
        return f.string(from: Date())
    }
}

/* ---------------------------------------------------------------
   Screenshot-only screen: renders the filled 700.15 PDF export
   in-app so App Store screenshots can show the auto-filled form.
   Reached via "-demoScreen pdf" (see ContentView.jumpToDemoScreen).
------------------------------------------------------------------*/

#if canImport(PDFKit)
struct DemoPDFScreen: View {
    let pile: Pile
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Form 700.15 — Filled by App") {
                Button("‹ Summary", action: onBack)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                EmptyView()
            }

            DemoPDFKitView(data: FormPDFExporter.buildFormPDF(pile) ?? PDFExporter.buildFormPDF(pile))

            HStack(spacing: 8) {
                SmallActionButton(title: "Share / Save PDF…", accent: true) {}
                SmallActionButton(title: "Share / Save Excel…", accent: true) {}
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(Theme.bg)
    }
}

private struct DemoPDFKitView: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.document = PDFDocument(data: data)
        v.autoScales = true
        v.backgroundColor = UIColor(Theme.bg)
        return v
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}
}
#endif
#endif
