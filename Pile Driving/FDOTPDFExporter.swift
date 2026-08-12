import UIKit

/* ---------------------------------------------------------------
   FDOT pile driving log export.

   FDOT identifies its pile form as Pile Driving Log, Form No. 700-010-60.
   Current FDOT guidance describes this as an electronic Excel workbook with
   Page 1 for project/pile/driving criteria information and Pages 2-4+ for
   per-foot driving log data and comments. This exporter generates a printable
   FDOT-labeled PDF from the app's captured field data; an official workbook
   template can be mapped later if we bundle FDOT's XLSX form directly.
------------------------------------------------------------------*/

enum FDOTPDFExporter {

    static func buildPileDrivingLogPDF(_ pile: Pile) -> Data {
        let pageW: CGFloat = 612
        let pageH: CGFloat = 792
        let margin: CGFloat = 36
        let rightX = pageW - margin
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))

        return renderer.pdfData { ctx in
            var y: CGFloat = 0
            let fd = pile.formData
            let ff = fd.fdot

            func font(_ size: CGFloat, _ bold: Bool = false) -> UIFont {
                bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size)
            }
            func attrs(_ size: CGFloat, _ bold: Bool = false) -> [NSAttributedString.Key: Any] {
                [.font: font(size, bold), .foregroundColor: UIColor.black]
            }
            func draw(_ text: String, x: CGFloat, atY: CGFloat, size: CGFloat = 8, bold: Bool = false) {
                (text as NSString).draw(at: CGPoint(x: x, y: atY), withAttributes: attrs(size, bold))
            }
            func textWidth(_ text: String, size: CGFloat, bold: Bool = false) -> CGFloat {
                (text as NSString).size(withAttributes: attrs(size, bold)).width
            }
            func drawRight(_ text: String, xRight: CGFloat, atY: CGFloat, size: CGFloat, bold: Bool = false) {
                draw(text, x: xRight - textWidth(text, size: size, bold: bold), atY: atY, size: size, bold: bold)
            }
            func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ lw: CGFloat = 0.6) {
                let p = UIBezierPath()
                p.move(to: CGPoint(x: x1, y: y1))
                p.addLine(to: CGPoint(x: x2, y: y2))
                p.lineWidth = lw
                UIColor.black.setStroke()
                p.stroke()
            }
            func strokeRect(_ rect: CGRect, _ lw: CGFloat = 0.6) {
                let p = UIBezierPath(rect: rect)
                p.lineWidth = lw
                UIColor.black.setStroke()
                p.stroke()
            }
            func dash(_ value: String) -> String { value.isEmpty ? "-" : value }
            func newPage(_ title: String? = nil) {
                ctx.beginPage()
                y = margin
                draw("STATE OF FLORIDA DEPARTMENT OF TRANSPORTATION", x: margin, atY: y, size: 10.5, bold: true)
                drawRight("PILE DRIVING LOG", xRight: rightX, atY: y, size: 11, bold: true)
                y += 14
                draw("Form No. 700-010-60", x: margin, atY: y, size: 8, bold: true)
                drawRight("Construction", xRight: rightX, atY: y, size: 8)
                y += 12
                line(margin, y, rightX, y, 0.8)
                y += 10
                if let title {
                    draw(title, x: margin, atY: y, size: 10, bold: true)
                    y += 16
                }
            }
            func checkBreak(_ needed: CGFloat = 24) {
                if y > pageH - margin - needed {
                    newPage("Pile Log Continued")
                    drawLogHeader(y: &y, margin: margin, rightX: rightX, draw: draw, line: line, strokeRect: strokeRect)
                }
            }
            func fieldBox(label: String, value: String, x: CGFloat, width: CGFloat) {
                draw(label.uppercased(), x: x, atY: y, size: 6.6, bold: true)
                strokeRect(CGRect(x: x, y: y + 10, width: width, height: 18))
                draw(dash(value), x: x + 4, atY: y + 14, size: 8)
            }
            func row(_ fields: [(String, String, CGFloat)]) {
                var x = margin
                for field in fields {
                    fieldBox(label: field.0, value: field.1, x: x, width: field.2)
                    x += field.2 + 8
                }
                y += 36
            }

            newPage("Pile Log Pg 1")

            row([
                ("Structure No.", pile.structure, 106),
                ("Project No.", fd.projectNumber, 106),
                ("Contract No.", fd.contractNumber, 104),
                ("Date", fd.date, 76),
                ("Roadway", fd.roadNumber, 112),
            ])
            row([
                ("C/L Pier/Bent Station", ff.centerlinePierBentStation.isEmpty ? fd.roadInfo : ff.centerlinePierBentStation, 150),
                ("Pier / Bent", pile.bridgeBent, 86),
                ("Pile No.", pile.pileNumber, 72),
                ("Pile Size / Type", pile.pileType, 136),
                ("Length (ft)", pile.pileLengthFt, 76),
            ])
            row([
                ("Contractor", pile.contractor, 150),
                ("Subcontractor", ff.subcontractor, 126),
                ("Pile Fabricator", ff.manufacturedBy.isEmpty ? fd.pileFabricator : ff.manufacturedBy, 126),
                ("Date Cast", fd.datePileCast, 86),
            ])
            row([
                ("Hammer Make / Model", hammerTypeText(pile.hammer), 170),
                ("Serial No.", fd.serialNumber, 86),
                ("Ram Weight", pile.hammer.ramWeightLb, 76),
                ("Rated Energy", pile.hammer.ratedEnergyFtLb, 88),
                ("Energy / Blow", fd.energyPerBlow, 82),
            ])
            row([
                ("Driving Criteria", fd.drivingCriteria, 132),
                ("DC2 Elev.", ff.dc2Elevation, 70),
                ("DC Max Stroke", ff.dcMaxStroke, 86),
                ("PR Min Stroke", ff.practicalRefusalMinStroke, 84),
                ("Pile Cushion", fd.pileCushionTypeThickness, 70),
            ])
            row([
                ("REF Elev.", fd.templateElevNA ? "N/A" : fd.templateElev, 74),
                ("Ground Elev.", fd.originalGroundElevNA ? "N/A" : fd.originalGroundElev, 74),
                ("Cutoff Elev.", fd.pileCutOffElevNA ? "N/A" : fd.pileCutOffElev, 74),
                ("Min Tip Elev.", plannedTipElevation(fd), 74),
                ("Pile Tip Elev.", ff.pileTipElevation.isEmpty ? finalTipElevation(fd) : ff.pileTipElevation, 86),
                ("Scour Elev.", ff.scourElevation, 72),
            ])
            row([
                ("Activity", ff.activity, 86),
                ("Start Time", fd.startTime, 66),
                ("Stop Time", fd.stopTime, 66),
                ("Weather", ff.weather, 96),
                ("Temp F", ff.temperature, 60),
                ("Plumb/Batter", ff.plumbOrBatter, 86),
            ])

            draw("Notes", x: margin, atY: y, size: 9, bold: true)
            y += 12
            strokeRect(CGRect(x: margin, y: y, width: rightX - margin, height: 38))
            draw([ff.activityNotes, fd.additionalInfo].filter { !$0.isEmpty }.joined(separator: " | "), x: margin + 4, atY: y + 5, size: 8)
            y += 52

            drawLogHeader(y: &y, margin: margin, rightX: rightX, draw: draw, line: line, strokeRect: strokeRect)
            for foot in pile.feet {
                checkBreak(18)
                drawLogRow(foot, pile: pile, y: &y, margin: margin, draw: draw, line: line, strokeRect: strokeRect)
            }

            y += 14
            checkBreak(48)
            draw("Qualified Inspector: I certify the Pile Driving Log content.", x: margin, atY: y, size: 8.5)
            y += 18
            draw("Name: ________________________________  Signature: ________________________________  Date: ____________", x: margin, atY: y, size: 8.2)
        }
    }

    private static func plannedTipElevation(_ fd: FormData) -> String {
        if !fd.minSteelTipElevNA, !fd.minSteelTipElev.isEmpty { return fd.minSteelTipElev }
        if !fd.minConcreteTipElevNA, !fd.minConcreteTipElev.isEmpty { return fd.minConcreteTipElev }
        return ""
    }

    private static func finalTipElevation(_ fd: FormData) -> String {
        if !fd.finalElevSteelTipNA, !fd.finalElevSteelTip.isEmpty { return fd.finalElevSteelTip }
        if !fd.finalElevConcreteTipNA, !fd.finalElevConcreteTip.isEmpty { return fd.finalElevConcreteTip }
        return ""
    }

    private static func drawLogHeader(
        y: inout CGFloat,
        margin: CGFloat,
        rightX: CGFloat,
        draw: (String, CGFloat, CGFloat, CGFloat, Bool) -> Void,
        line: (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) -> Void,
        strokeRect: (CGRect, CGFloat) -> Void
    ) {
        let xs: [CGFloat] = [margin, margin + 52, margin + 104, margin + 154, margin + 204, margin + 254, margin + 314, margin + 374, margin + 432]
        let labels = ["Depth", "Blows", "BPF", "BPI", "Stroke", "BPM", "Time", "Tip Elev.", "Comments"]
        strokeRect(CGRect(x: margin, y: y, width: rightX - margin, height: 18), 0.7)
        for x in xs.dropFirst() { line(x, y, x, y + 18, 0.5) }
        for (i, label) in labels.enumerated() { draw(label, xs[i] + 3, y + 4, 7.2, true) }
        y += 18
    }

    private static func drawLogRow(
        _ foot: FootRecord,
        pile: Pile,
        y: inout CGFloat,
        margin: CGFloat,
        draw: (String, CGFloat, CGFloat, CGFloat, Bool) -> Void,
        line: (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) -> Void,
        strokeRect: (CGRect, CGFloat) -> Void
    ) {
        let stats = Calc.footStats(hammer: pile.hammer, foot: foot)
        let elev = Calc.footElevation(pile: pile, footMark: foot.footMark)
        let bpi = Double(foot.blows.count) / 12.0
        let values = [
            fmt1(foot.footMark),
            String(foot.blows.count),
            String(foot.blows.count),
            String(format: "%.1f", bpi),
            fmtStroke(stats.avgStroke),
            stats.avgBpm.map { String(format: "%.0f", $0) } ?? "",
            foot.endTime.map(fmtClock) ?? "",
            elev.map { String(format: "%.2f", $0) } ?? "",
            foot.soilType,
        ]
        let xs: [CGFloat] = [margin, margin + 52, margin + 104, margin + 154, margin + 204, margin + 254, margin + 314, margin + 374, margin + 432]
        strokeRect(CGRect(x: margin, y: y, width: 540, height: 16), 0.5)
        for x in xs.dropFirst() { line(x, y, x, y + 16, 0.4) }
        for (i, value) in values.enumerated() { draw(value, xs[i] + 3, y + 3, 7.2, false) }
        y += 16
    }
}
