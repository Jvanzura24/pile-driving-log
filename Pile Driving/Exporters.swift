import Foundation
#if canImport(UIKit)
import UIKit
#endif

func hammerTypeText(_ hammer: Hammer) -> String {
    let makeModel = [hammer.make, hammer.model].filter { !$0.isEmpty }.joined(separator: " ")
    return makeModel + (hammer.type.isEmpty ? "" : " (\(hammer.type))")
}

// MARK: - CSV

func buildCsv(_ pile: Pile) -> String {
    var rows: [[String]] = [["Foot Mark", "Blows", "Avg Stroke (ft)", "Avg BPM", "Tip Elev (ft)", "Duration (s)", "Soil Type"]]
    for f in pile.feet {
        let s = Calc.footStats(hammer: pile.hammer, foot: f)
        let elev = Calc.footElevation(pile: pile, footMark: f.footMark)
        rows.append([
            fmtNum(f.footMark),
            String(f.blows.count),
            roundStrokeHalf(s.avgStroke).map { String(format: "%.1f", $0) } ?? "",
            s.avgBpm.map { String(format: "%.1f", $0) } ?? "",
            elev.map { String(format: "%.1f", $0) } ?? "",
            String(format: "%.1f", s.durationS),
            f.soilType,
        ])
    }
    let fd = pile.formData
    let totalDriveMs = pile.driveSessions.reduce(0.0) { $0 + (($1.end ?? nowMs()) - $1.start) }
    let header =
        "# \(pile.location) | \(pile.structure) | Bent \(pile.bridgeBent) | Pile \(pile.pileNumber) | Contractor: \(pile.contractor.isEmpty ? "—" : pile.contractor)\n" +
        "# Pile: \(pile.pileType.isEmpty ? "—" : pile.pileType) | Length: \(pile.pileLengthFt.isEmpty ? "—" : pile.pileLengthFt) ft | Cut-off elev: \(fd.pileCutOffElev.isEmpty ? "—" : fd.pileCutOffElev)\n" +
        "# Hammer: \(pile.hammer.make) \(pile.hammer.model) (\(pile.hammer.type))\n" +
        "# Driving sessions: \(pile.driveSessions.count) | Total driving time: \(fmtDuration(totalDriveMs))\n"
    return header + rows.map { $0.joined(separator: ",") }.joined(separator: "\n")
}

// MARK: - PDF (SCDOT Form 700.15 layout)

#if canImport(UIKit)
/// Generates a US-letter PDF mirroring Form 700.15's page-1 fields and the
/// pages 2-4 blow log, using the same layout as the original export.
enum PDFExporter {

    static func buildFormPDF(_ pile: Pile) -> Data {
        let pageW: CGFloat = 612, pageH: CGFloat = 792, margin: CGFloat = 40
        let rightX = pageW - margin
        let fd = pile.formData

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        return renderer.pdfData { ctx in
            var y: CGFloat = 0

            func font(_ size: CGFloat, _ bold: Bool) -> UIFont {
                bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size)
            }
            func attrs(_ size: CGFloat, _ bold: Bool) -> [NSAttributedString.Key: Any] {
                [.font: font(size, bold), .foregroundColor: UIColor.black]
            }
            func draw(_ text: String, x: CGFloat, atY: CGFloat, size: CGFloat = 9, bold: Bool = false) {
                (text as NSString).draw(at: CGPoint(x: x, y: atY), withAttributes: attrs(size, bold))
            }
            func textWidth(_ text: String, size: CGFloat, bold: Bool) -> CGFloat {
                (text as NSString).size(withAttributes: attrs(size, bold)).width
            }
            func drawRight(_ text: String, xRight: CGFloat, atY: CGFloat, size: CGFloat, bold: Bool = false) {
                draw(text, x: xRight - textWidth(text, size: size, bold: bold), atY: atY, size: size, bold: bold)
            }
            func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ lw: CGFloat = 0.75) {
                let p = UIBezierPath()
                p.move(to: CGPoint(x: x1, y: y1))
                p.addLine(to: CGPoint(x: x2, y: y2))
                p.lineWidth = lw
                UIColor.black.setStroke()
                p.stroke()
            }
            func strokeRect(_ r: CGRect, _ lw: CGFloat = 0.75) {
                let p = UIBezierPath(rect: r)
                p.lineWidth = lw
                UIColor.black.setStroke()
                p.stroke()
            }
            func wrapLines(_ text: String, size: CGFloat, bold: Bool, maxWidth: CGFloat) -> [String] {
                let words = text.split(separator: " ").map(String.init)
                guard !words.isEmpty else { return [""] }
                var lines: [String] = []
                var cur = ""
                for w in words {
                    let test = cur.isEmpty ? w : cur + " " + w
                    if textWidth(test, size: size, bold: bold) > maxWidth && !cur.isEmpty {
                        lines.append(cur)
                        cur = w
                    } else {
                        cur = test
                    }
                }
                if !cur.isEmpty { lines.append(cur) }
                return lines
            }
            func newPage(_ heading: String? = nil) {
                ctx.beginPage()
                y = margin
                if let heading {
                    draw(heading, x: margin, atY: y, size: 12, bold: true)
                    y += 18
                }
            }
            func checkBreak(_ needed: CGFloat = 30) {
                if y > pageH - margin - needed { newPage() }
            }
            func dash(_ v: String) -> String { v.isEmpty ? "-" : v }

            func fieldRow(_ l1: String, _ v1: String, _ l2: String = "", _ v2: String = "") {
                checkBreak()
                draw("\(l1):", x: margin, atY: y, size: 8, bold: true)
                draw(dash(v1), x: margin + 150, atY: y, size: 8)
                if !l2.isEmpty {
                    draw("\(l2):", x: margin + 300, atY: y, size: 8, bold: true)
                    draw(dash(v2), x: margin + 430, atY: y, size: 8)
                }
                y += 13
            }
            func wideRow(_ label: String, _ value: String) {
                checkBreak()
                draw("\(label):", x: margin, atY: y, size: 8, bold: true)
                let lines = wrapLines(dash(value), size: 8, bold: false, maxWidth: rightX - (margin + 150))
                draw(lines.first ?? "", x: margin + 150, atY: y, size: 8)
                y += 13
                for l in lines.dropFirst() {
                    checkBreak()
                    draw(l, x: margin + 150, atY: y, size: 8)
                    y += 13
                }
            }

            // ---- Page 1: header + form fields ----
            newPage()
            draw("PILE DRIVING LOG", x: margin, atY: y, size: 15, bold: true)
            drawRight("Form 700.15  ·  Rev. 12/2024", xRight: rightX, atY: y + 5, size: 8)
            y += 20
            line(margin, y, rightX, y, 1)
            y += 6
            draw("\(dash(pile.structure))  ·  Bent \(dash(pile.bridgeBent))  ·  Pile \(dash(pile.pileNumber))", x: margin, atY: y, size: 11, bold: true)
            y += 15
            draw(pile.location, x: margin, atY: y, size: 9)
            y += 18

            fieldRow("Date", fd.date, "Contract #", fd.contractNumber)
            fieldRow("Project #", fd.projectNumber, "Road #", fd.roadNumber)
            wideRow("Road Info", fd.roadInfo)
            fieldRow("Bent #", pile.bridgeBent, "Pile #", pile.pileNumber)
            wideRow("Pile Type/Size", pile.pileType)
            fieldRow("Pile Length (Excl. Point)", pile.pileLengthFt, "Hammer Type", hammerTypeText(pile.hammer))
            fieldRow("Pile Point Exposed Length/Size", fd.pilePointExposedLengthSize, "Serial #", fd.serialNumber)
            fieldRow("Energy / Blow", fd.energyPerBlow, "Factored Design Load (tons)", fd.factoredDesignLoadTons)
            fieldRow("Resistance Factor", fd.resistanceFactor, "Operating Rate", fd.operatingRate)
            fieldRow("Nominal Resistance (tons)", fd.nominalResistanceTons, "Req'd Driving Resistance (tons)", fd.requiredDrivingResistanceTons)
            wideRow("Driving Criteria", fd.drivingCriteria)
            fieldRow("Achieved Driving Resistance (tons)", fd.achievedDrivingResistanceTons)
            wideRow("Pile Cushion Type & Thickness", fd.pileCushionTypeThickness)
            fieldRow("Required Min. Penetration", fd.requiredMinPenetration, "Actual Penetration", fd.actualPenetration)
            fieldRow("Start Time", fd.startTime, "Stop Time", fd.stopTime)
            wideRow("Pile Fabricator", fd.pileFabricator)
            fieldRow("Date Pile Cast", fd.datePileCast)

            y += 4
            checkBreak(140)
            line(margin, y, rightX, y)
            y += 14

            // ---- Elevation / as-built two-column block ----
            let leftRows: [(String, String, Bool)] = [
                ("Template Elev.", fd.templateElev, fd.templateElevNA),
                ("Min. Concrete Tip Elev.", fd.minConcreteTipElev, fd.minConcreteTipElevNA),
                ("Pile Cut-Off Elev", fd.pileCutOffElev, fd.pileCutOffElevNA),
                ("Final Elev. Concrete Tip", fd.finalElevConcreteTip, fd.finalElevConcreteTipNA),
                ("PG Hose Length", fd.pgHoseLength, fd.pgHoseLengthNA),
                ("Elev. Existing Bridge Deck", fd.elevExistingBridgeDeck, fd.elevExistingBridgeDeckNA),
                ("Pile Vertical Alignment", fd.pileVerticalAlignment, fd.pileVerticalAlignmentNA),
                ("Concrete Build-Up / Splice", fd.concreteBuildUpSplice, fd.concreteBuildUpSpliceNA),
                ("# of Steel Splices", fd.numSteelSplices, fd.numSteelSplicesNA),
                ("Bottom Elev Predrilled Hole", fd.bottomElevPredrilledHole, fd.bottomElevPredrilledHoleNA),
            ]
            let rightRows: [(String, String, Bool)] = [
                ("Water Elev", fd.waterElev, fd.waterElevNA),
                ("Min. Steel Tip Elev", fd.minSteelTipElev, fd.minSteelTipElevNA),
                ("Original Ground Elev", fd.originalGroundElev, fd.originalGroundElevNA),
                ("Final Elev. Steel Tip", fd.finalElevSteelTip, fd.finalElevSteelTipNA),
                ("Pile Cut-Off", fd.pileCutOff, fd.pileCutOffNA),
                ("Pile Rebound", fd.pileRebound, fd.pileReboundNA),
                ("Pile Variance from Plan", fd.pileVarianceFromPlan, fd.pileVarianceFromPlanNA),
                ("Concrete Pay Length", fd.concretePayLength, fd.concretePayLengthNA),
                ("Steel Pay Length", fd.steelPayLength, fd.steelPayLengthNA),
                ("Reinforced Pile Tip", fd.reinforcedPileTip, fd.reinforcedPileTipNA),
            ]
            for (i, l) in leftRows.enumerated() {
                checkBreak()
                let rr = rightRows[i]
                draw("\(l.0):", x: margin, atY: y, size: 7.5, bold: true)
                draw(l.2 ? "N/A" : dash(l.1), x: margin + 140, atY: y, size: 7.5)
                draw("\(rr.0):", x: margin + 300, atY: y, size: 7.5, bold: true)
                draw(rr.2 ? "N/A" : dash(rr.1), x: margin + 440, atY: y, size: 7.5)
                y += 12
            }

            y += 6
            checkBreak(90)
            draw("Additional Info:", x: margin, atY: y, size: 8.5, bold: true)
            y += 12
            for l in wrapLines(dash(fd.additionalInfo), size: 8, bold: false, maxWidth: rightX - margin) {
                checkBreak()
                draw(l, x: margin, atY: y, size: 8)
                y += 11
            }

            y += 14
            checkBreak(40)
            draw("Contractor Rep Signature: ______________________________     Date: ____________", x: margin, atY: y, size: 8.5)
            y += 16
            draw("SCDOT Inspector Signature: _____________________________     Date: ____________", x: margin, atY: y, size: 8.5)

            // ---- Blow log pages ----
            let steelCol = fd.pileMaterial == "Steel"
            let concreteCol = fd.pileMaterial == "Concrete"
            let cols: [(label: String, x: CGFloat)] = [
                ("Soil Type", margin),
                ("Mark", margin + 150),
                ("Steel Tip Elev", margin + 220),
                ("Concrete Tip Elev", margin + 310),
                ("Blows/ft", margin + 410),
            ]
            let tableRight = margin + 480

            func drawTableHeader() {
                checkBreak()
                strokeRect(CGRect(x: margin, y: y, width: tableRight - margin, height: 16))
                for c in cols.dropFirst() { line(c.x, y, c.x, y + 16, 0.5) }
                for c in cols { draw(c.label, x: c.x + 3, atY: y + 3, size: 8, bold: true) }
                y += 16
            }

            newPage("Blow Log")
            drawTableHeader()

            for f in pile.feet {
                if y > pageH - margin - 20 {
                    newPage("Blow Log (cont.)")
                    drawTableHeader()
                }
                let elev = Calc.footElevation(pile: pile, footMark: f.footMark)
                let rowVals = [
                    f.soilType,
                    fmt1(f.footMark),
                    steelCol && elev != nil ? fmt1(elev) : "",
                    concreteCol && elev != nil ? fmt1(elev) : "",
                    String(f.blows.count),
                ]
                strokeRect(CGRect(x: margin, y: y, width: tableRight - margin, height: 15))
                for c in cols.dropFirst() { line(c.x, y, c.x, y + 15, 0.5) }
                for (i, c) in cols.enumerated() { draw(rowVals[i], x: c.x + 3, atY: y + 3, size: 8) }
                y += 15
            }
        }
    }
}
#endif

// MARK: - Temp file helper for the share sheet

func writeTempExport(data: Data, filename: String) -> URL? {
    // `.temporaryDirectory` falls back to the unwritable `/tmp` on Android (nothing sets
    // `TMPDIR` there); the caches directory is writable and sandboxed on every platform.
    let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        ?? FileManager.default.temporaryDirectory
    let url = dir.appendingPathComponent(filename)
    do {
        try data.write(to: url, options: .atomic)
        return url
    } catch {
        return nil
    }
}

func exportBaseName(_ pile: Pile) -> String {
    let num = pile.pileNumber.isEmpty ? "log" : pile.pileNumber
    return "pile-" + num.replacingOccurrences(of: " ", with: "_")
}
