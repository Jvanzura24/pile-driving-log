import UIKit

/* ---------------------------------------------------------------
   VDOT Form C-1 English export — Pile Driving Record.

   Uses the uploaded C-1.pdf as the actual form background, then overlays app
   values into the blanks. This keeps the export as a replica of the VDOT form.
------------------------------------------------------------------*/

enum VDOTPDFExporter {

    static func buildPileDrivingRecordPDF(_ pile: Pile) -> Data {
        let template = loadTemplate()
        let pageRect = template?.page.getBoxRect(.mediaBox) ?? CGRect(x: 0, y: 0, width: 612, height: 792)
        let pageSize = pageRect.size
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))

        return renderer.pdfData { ctx in
            ctx.beginPage()
            let cg = ctx.cgContext
            if let template {
                drawTemplate(template.page, in: cg, pageSize: pageSize)
            } else {
                drawTemplateMissingNotice(pageSize: pageSize)
            }
            drawValues(for: pile, pageSize: pageSize)
        }
    }

    private struct Template {
        let document: CGPDFDocument
        let page: CGPDFPage
    }

    private static func loadTemplate() -> Template? {
        guard let url = Bundle.main.url(forResource: "C-1", withExtension: "pdf") else { return nil }
        guard let document = CGPDFDocument(url as CFURL), let page = document.page(at: 1) else { return nil }
        return Template(document: document, page: page)
    }

    private static func drawTemplate(_ page: CGPDFPage, in cg: CGContext, pageSize: CGSize) {
        cg.saveGState()
        cg.translateBy(x: 0, y: pageSize.height)
        cg.scaleBy(x: 1, y: -1)
        cg.drawPDFPage(page)
        cg.restoreGState()
    }

    private static func drawTemplateMissingNotice(pageSize: CGSize) {
        let message = "VDOT Form C-1 template missing: C-1.pdf"
        (message as NSString).draw(
            at: CGPoint(x: 36, y: 36),
            withAttributes: [.font: UIFont.boldSystemFont(ofSize: 12), .foregroundColor: UIColor.black]
        )
        UIBezierPath(rect: CGRect(x: 24, y: 24, width: pageSize.width - 48, height: pageSize.height - 48)).stroke()
    }

    private static func drawValues(for pile: Pile, pageSize: CGSize) {
        let fd = pile.formData
        let vd = fd.vdot
        let sx = pageSize.width / 612
        let sy = pageSize.height / 792

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x * sx, y: y * sy)
        }
        func size(_ value: CGFloat) -> CGFloat {
            value * min(sx, sy)
        }
        func attrs(_ fontSize: CGFloat = 7.2, bold: Bool = false) -> [NSAttributedString.Key: Any] {
            [
                .font: bold ? UIFont.boldSystemFont(ofSize: size(fontSize)) : UIFont.systemFont(ofSize: size(fontSize)),
                .foregroundColor: UIColor.black,
            ]
        }
        func draw(_ text: String, _ x: CGFloat, _ y: CGFloat, fontSize: CGFloat = 7.2, bold: Bool = false) {
            guard !text.isEmpty else { return }
            (text as NSString).draw(at: point(x, y), withAttributes: attrs(fontSize, bold: bold))
        }
        func centered(_ text: String, _ x: CGFloat, _ y: CGFloat, width: CGFloat, fontSize: CGFloat = 7.2) {
            guard !text.isEmpty else { return }
            let attributes = attrs(fontSize)
            let measured = (text as NSString).size(withAttributes: attributes).width
            let drawX = x * sx + max(0, width * sx - measured) / 2
            (text as NSString).draw(at: CGPoint(x: drawX, y: y * sy), withAttributes: attributes)
        }
        func firstNonEmpty(_ values: String...) -> String {
            values.first(where: { !$0.isEmpty }) ?? ""
        }
        func wrappedLines(_ text: String, maxWidth: CGFloat, fontSize: CGFloat) -> [String] {
            let words = text.split(separator: " ").map(String.init)
            guard !words.isEmpty else { return [] }
            let attributes = attrs(fontSize)
            var lines: [String] = []
            var current = ""
            for word in words {
                let test = current.isEmpty ? word : "\(current) \(word)"
                if (test as NSString).size(withAttributes: attributes).width > maxWidth * sx, !current.isEmpty {
                    lines.append(current)
                    current = word
                } else {
                    current = test
                }
            }
            if !current.isEmpty { lines.append(current) }
            return lines
        }

        // Top form fields. Coordinates are aligned to the uploaded C-1.pdf blanks.
        draw(fd.projectNumber, 91, 104)
        draw(fd.date, 455, 104)
        draw(pile.contractor, 137, 120)
        draw(pile.pileNumber, 455, 120)
        draw(vd.pileDrivingContractor, 151, 136)
        draw(pile.pileType, 455, 136)
        draw(vd.bearingCapacityRequired, 160, 152)
        draw(vd.substructureUnit, 455, 152)
        draw(vd.designPileCapacity, 178, 168)
        draw(vd.nearestBoringNumber, 455, 168)
        draw(hammerTypeText(pile.hammer), 135, 184)
        draw(fd.startTime, 455, 184)
        draw(firstNonEmpty(fd.energyPerBlow, pile.hammer.ratedEnergyFtLb), 147, 200)
        draw(fd.stopTime, 455, 200)
        draw(pile.hammer.ramWeightLb, 105, 216)
        draw(firstNonEmpty(vd.inspector, fd.gdot.inspector), 455, 216)
        draw(vd.structureRange, 99, 232)
        draw(vd.telephoneNumber, 455, 232)
        draw(fd.pileCushionTypeThickness, 176, 248)
        draw(vd.payLength, 455, 248)

        let valuesByDepth = pile.feet.reduce(into: [Int: FootRecord]()) { result, foot in
            result[Int(foot.footMark.rounded())] = foot
        }
        drawLog(valuesByDepth: valuesByDepth, pile: pile, startDepth: 10, x: 39, y: 320, rowHeight: 11.1, draw: draw)
        drawLog(valuesByDepth: valuesByDepth, pile: pile, startDepth: 45, x: 159, y: 320, rowHeight: 11.1, draw: draw)
        drawLog(valuesByDepth: valuesByDepth, pile: pile, startDepth: 80, x: 279, y: 320, rowHeight: 11.1, draw: draw)

        draw(firstNonEmpty(vd.requiredStroke, vd.requiredBlowCount), 431, 316)
        draw(vd.requiredBearingBPF, 507, 329)
        draw(vd.practicalRefusalBPF, 431, 331)
        draw(vd.absoluteRefusalBPF, 507, 350)
        draw(vd.cutoffElevation, 505, 407)
        draw(vd.groundElevation, 505, 426)
        draw(vd.blowCountsReferencedFrom, 505, 458)
        draw(vd.referenceElevation, 505, 476)
        draw(vd.actualTipElevation, 505, 493)
        draw(vd.planTipElevation, 505, 511)

        if vd.verticalOrBatter == "Vert." {
            draw("X", 370, 550, fontSize: 8.5, bold: true)
        } else if vd.verticalOrBatter == "Bat." {
            draw("X", 414, 550, fontSize: 8.5, bold: true)
            draw(vd.batterRatio, 486, 551)
        }
        draw(vd.preboredJettedElevation, 450, 573)
        draw(vd.reboundInches, 395, 590)
        draw(vd.reboundDepth, 487, 590)

        let comments = [vd.calculationsComments, fd.additionalInfo].filter { !$0.isEmpty }.joined(separator: " | ")
        for (index, line) in wrappedLines(comments, maxWidth: 154, fontSize: 6.6).prefix(8).enumerated() {
            draw(line, 350, 628 + CGFloat(index) * 12, fontSize: 6.6)
        }

        // If a recorded depth is outside the C-1 printed 10'-114' range, leave the
        // form itself unchanged and do not invent extra rows.
        _ = centered
    }

    private static func drawLog(
        valuesByDepth: [Int: FootRecord],
        pile: Pile,
        startDepth: Int,
        x: CGFloat,
        y: CGFloat,
        rowHeight: CGFloat,
        draw: (String, CGFloat, CGFloat, CGFloat, Bool) -> Void
    ) {
        for row in 0..<35 {
            let depth = startDepth + row
            guard let foot = valuesByDepth[depth] else { continue }
            let rowY = y + CGFloat(row) * rowHeight
            draw(String(foot.blows.count), x + 41, rowY, 6.7, false)
            draw(fmtStroke(Calc.footStats(hammer: pile.hammer, foot: foot).avgStroke), x + 73, rowY, 6.7, false)
        }
    }
}
