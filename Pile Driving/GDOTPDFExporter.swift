import UIKit

/* ---------------------------------------------------------------
   GDOT pile driving record export.

   This exporter generates a state-labeled printable pile driving record from
   Georgia DOT form-detail fields and the captured blow log.
------------------------------------------------------------------*/

enum GDOTPDFExporter {

    static func buildPileDrivingRecordPDF(
        _ pile: Pile,
        departmentName: String = "GEORGIA DEPARTMENT OF TRANSPORTATION"
    ) -> Data {
        let pageW: CGFloat = 612
        let pageH: CGFloat = 792
        let margin: CGFloat = 36
        let rightX = pageW - margin
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))

        return renderer.pdfData { ctx in
            var y: CGFloat = 0
            let fd = pile.formData
            let gd = fd.gdot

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
                draw(departmentName, x: margin, atY: y, size: 11, bold: true)
                drawRight("PILE DRIVING RECORD", xRight: rightX, atY: y, size: 11, bold: true)
                y += 15
                line(margin, y, rightX, y, 0.8)
                y += 10
                if let title {
                    draw(title, x: margin, atY: y, size: 10, bold: true)
                    y += 16
                }
            }
            func checkBreak(_ needed: CGFloat = 24) {
                if y > pageH - margin - needed { newPage("Blow Log Continued") }
            }
            func fieldBox(label: String, value: String, x: CGFloat, width: CGFloat) {
                draw(label.uppercased(), x: x, atY: y, size: 6.8, bold: true)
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

            newPage()

            row([
                ("Project", fd.projectNumber, 122),
                ("Contract", fd.contractNumber, 104),
                ("Date", fd.date, 84),
                ("Inspector", gd.inspector, 120),
                ("County / Route", gd.countyRoute.isEmpty ? fd.roadNumber : gd.countyRoute, 98),
            ])
            row([
                ("Structure", pile.structure, 150),
                ("Station / Location", gd.station.isEmpty ? pile.location : gd.station, 190),
                ("Bent / Footing", gd.footing.isEmpty ? pile.bridgeBent : gd.footing, 92),
                ("Pile No.", pile.pileNumber, 80),
            ])
            row([
                ("Contractor", pile.contractor, 155),
                ("Pile Type / Size", pile.pileType, 145),
                ("Pile Length", pile.pileLengthFt, 78),
                ("Cutoff Elev.", fd.pileCutOffElev, 80),
                ("Plan Tip Elev.", gd.planTipElevation.isEmpty ? plannedTipElevation(fd) : gd.planTipElevation, 78),
            ])
            row([
                ("Hammer Make / Model", hammerTypeText(pile.hammer), 180),
                ("Serial No.", fd.serialNumber, 92),
                ("Ram Weight", pile.hammer.ramWeightLb, 78),
                ("Rated Energy", pile.hammer.ratedEnergyFtLb, 92),
                ("Hammer Cushion", gd.hammerCushion, 78),
            ])
            row([
                ("Driving Criteria", fd.drivingCriteria, 180),
                ("Required Resistance", fd.requiredDrivingResistanceTons, 110),
                ("Achieved Resistance", fd.achievedDrivingResistanceTons, 110),
                ("Start", fd.startTime, 56),
                ("Stop", fd.stopTime, 56),
            ])

            y += 2
            draw("As-Built Foundation Data", x: margin, atY: y, size: 10, bold: true)
            y += 14
            row([
                ("Template Elev.", fd.templateElevNA ? "N/A" : fd.templateElev, 92),
                ("Ground Elev.", fd.originalGroundElevNA ? "N/A" : fd.originalGroundElev, 92),
                ("Final Tip Elev.", gd.finalTipElevation.isEmpty ? finalTipElevation(fd) : gd.finalTipElevation, 92),
                ("Pay Item", gd.payItemNumber, 80),
                ("Predrill Method", gd.predrillMethod, 110),
            ])
            row([
                ("Work Order", gd.workOrderNumber, 92),
                ("Pile Head Elev.", gd.pileHeadElevation, 92),
                ("Ground Elev.", gd.groundElevation, 92),
                ("Weather", gd.weather, 92),
                ("Temp", gd.temperature, 60),
                ("Project Engineer", gd.projectEngineer, 110),
            ])

            drawBlowLogHeader(y: &y, margin: margin, rightX: rightX, draw: draw, line: line, strokeRect: strokeRect)
            for foot in pile.feet {
                checkBreak(22)
                drawBlowLogRow(foot, pile: pile, y: &y, margin: margin, draw: draw, line: line, strokeRect: strokeRect)
            }

            y += 12
            checkBreak(64)
            draw("Additional Notes", x: margin, atY: y, size: 9, bold: true)
            y += 12
            strokeRect(CGRect(x: margin, y: y, width: rightX - margin, height: 42))
            draw([gd.remarks, fd.additionalInfo].filter { !$0.isEmpty }.joined(separator: " | "), x: margin + 4, atY: y + 5, size: 8)
            y += 58
            draw("Project Engineer: ________________________________    Date: ______________", x: margin, atY: y, size: 8.5)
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

    private static func payLength(_ fd: FormData) -> String {
        if !fd.steelPayLengthNA, !fd.steelPayLength.isEmpty { return fd.steelPayLength }
        if !fd.concretePayLengthNA, !fd.concretePayLength.isEmpty { return fd.concretePayLength }
        return ""
    }

    private static func drawBlowLogHeader(
        y: inout CGFloat,
        margin: CGFloat,
        rightX: CGFloat,
        draw: (String, CGFloat, CGFloat, CGFloat, Bool) -> Void,
        line: (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) -> Void,
        strokeRect: (CGRect, CGFloat) -> Void
    ) {
        let columns: [(String, CGFloat)] = [
            ("Depth", margin),
            ("Blows", margin + 58),
            ("BPF", margin + 112),
            ("Stroke", margin + 166),
            ("BPM", margin + 222),
            ("Tip Elev.", margin + 276),
            ("Soil / Comments", margin + 344),
        ]
        strokeRect(CGRect(x: margin, y: y, width: rightX - margin, height: 18), 0.7)
        for column in columns.dropFirst() { line(column.1, y, column.1, y + 18, 0.5) }
        for column in columns { draw(column.0, column.1 + 3, y + 4, 7.5, true) }
        y += 18
    }

    private static func drawBlowLogRow(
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
        let values = [
            fmt1(foot.footMark),
            String(foot.blows.count),
            String(foot.blows.count),
            fmtStroke(stats.avgStroke),
            stats.avgBpm.map { String(format: "%.0f", $0) } ?? "",
            elev.map { String(format: "%.2f", $0) } ?? "",
            foot.soilType,
        ]
        let xs: [CGFloat] = [margin, margin + 58, margin + 112, margin + 166, margin + 222, margin + 276, margin + 344]
        strokeRect(CGRect(x: margin, y: y, width: 540, height: 16), 0.5)
        for x in xs.dropFirst() { line(x, y, x, y + 16, 0.4) }
        for (i, value) in values.enumerated() { draw(value, xs[i] + 3, y + 3, 7.5, false) }
        y += 16
    }
}
