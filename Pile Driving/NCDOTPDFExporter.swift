import UIKit

/* ---------------------------------------------------------------
   NCDOT Pile Driving Data Form export.

   Uses the uploaded SECTION 450 - PILE DATA FORM.pdf as the actual form
   background, then overlays app values into the blanks so the output is a
   duplicate of the NCDOT form.
------------------------------------------------------------------*/

enum NCDOTPDFExporter {

    private static let templateName = "SECTION 450 - PILE DATA FORM"
    private static let rowsPerPage = 30

    static func buildPileDrivingDataFormPDF(_ pile: Pile) -> Data {
        let template = loadTemplate()
        let pageRect = template?.page.getBoxRect(.mediaBox) ?? CGRect(x: 0, y: 0, width: 612, height: 792)
        let pageSize = pageRect.size
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))

        return renderer.pdfData { ctx in
            var remainingFeet = pile.feet
            repeat {
                let pageFeet = Array(remainingFeet.prefix(rowsPerPage))
                remainingFeet = Array(remainingFeet.dropFirst(rowsPerPage))
                ctx.beginPage()
                let cg = ctx.cgContext
                if let template {
                    drawTemplate(template.page, in: cg, pageSize: pageSize)
                } else {
                    drawTemplateMissingNotice(pageSize: pageSize)
                }
                drawValues(for: pile, feet: pageFeet, pageSize: pageSize)
            } while !remainingFeet.isEmpty
        }
    }

    private struct Template {
        let document: CGPDFDocument
        let page: CGPDFPage
    }

    private static func loadTemplate() -> Template? {
        guard let url = Bundle.main.url(forResource: templateName, withExtension: "pdf") else { return nil }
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
        let message = "NCDOT template missing: \(templateName).pdf"
        (message as NSString).draw(
            at: CGPoint(x: 36, y: 36),
            withAttributes: [.font: UIFont.boldSystemFont(ofSize: 12), .foregroundColor: UIColor.black]
        )
        UIBezierPath(rect: CGRect(x: 24, y: 24, width: pageSize.width - 48, height: pageSize.height - 48)).stroke()
    }

    private static func drawValues(for pile: Pile, feet: [FootRecord], pageSize: CGSize) {
        let fd = pile.formData
        let nc = fd.ncdot
        let sx = pageSize.width / 612
        let sy = pageSize.height / 792

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x * sx, y: y * sy)
        }
        func scaled(_ value: CGFloat) -> CGFloat {
            value * min(sx, sy)
        }
        func attrs(_ fontSize: CGFloat = 7.2, bold: Bool = false) -> [NSAttributedString.Key: Any] {
            [
                .font: bold ? UIFont.boldSystemFont(ofSize: scaled(fontSize)) : UIFont.systemFont(ofSize: scaled(fontSize)),
                .foregroundColor: UIColor.black,
            ]
        }
        func draw(_ text: String, _ x: CGFloat, _ y: CGFloat, fontSize: CGFloat = 7.2, bold: Bool = false) {
            guard !text.isEmpty else { return }
            (text as NSString).draw(at: point(x, y), withAttributes: attrs(fontSize, bold: bold))
        }
        func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
            CGRect(x: x * sx, y: y * sy, width: width * sx, height: height * sy)
        }
        func drawField(_ text: String, _ x: CGFloat, lineY: CGFloat, fontSize: CGFloat = 7.2) {
            draw(text, x, lineY - fontSize - 1, fontSize: fontSize)
        }
        func drawCentered(_ text: String, in drawRect: CGRect, fontSize: CGFloat = 6.9) {
            guard !text.isEmpty else { return }
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            style.lineBreakMode = .byTruncatingTail
            var attributes = attrs(fontSize)
            attributes[.paragraphStyle] = style
            (text as NSString).draw(in: drawRect, withAttributes: attributes)
        }
        func firstNonEmpty(_ values: String...) -> String {
            values.first(where: { !$0.isEmpty }) ?? ""
        }
        func finalTipElevation() -> String {
            if !fd.finalElevSteelTipNA, !fd.finalElevSteelTip.isEmpty { return fd.finalElevSteelTip }
            if !fd.finalElevConcreteTipNA, !fd.finalElevConcreteTip.isEmpty { return fd.finalElevConcreteTip }
            return ""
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

        // Header fields. Coordinates are aligned to the uploaded NCDOT template.
        drawField(nc.personnel, 371, lineY: 69)
        drawField(nc.description, 86, lineY: 92)
        drawField(pile.structure, 510, lineY: 92)
        drawField(fd.projectNumber, 86, lineY: 107)
        drawField(nc.station, 251, lineY: 107)
        drawField(firstNonEmpty(nc.initialDriveDate, fd.date), 510, lineY: 107)
        drawField(nc.tipNumber, 86, lineY: 122)
        drawField(pile.bridgeBent, 251, lineY: 122)
        drawField(nc.restrikeRedriveDate, 510, lineY: 122)
        drawField(nc.county, 86, lineY: 138)
        drawField(pile.pileNumber, 251, lineY: 138)
        drawField(pile.pileLengthFt, 510, lineY: 138)
        drawField(pile.pileType, 86, lineY: 153)
        drawField(fd.requiredDrivingResistanceTons, 510, lineY: 153)
        drawField(fd.templateElevNA ? "N/A" : fd.templateElev, 124, lineY: 178)
        drawField(fd.pileCutOffElevNA ? "N/A" : fd.pileCutOffElev, 304, lineY: 178)
        drawField(nc.jettingElevation, 510, lineY: 178)
        drawField(fd.originalGroundElevNA ? "N/A" : fd.originalGroundElev, 124, lineY: 193)
        drawField(finalTipElevation(), 304, lineY: 193)
        drawField(nc.embeddedLength, 510, lineY: 193)
        drawField(hammerTypeText(pile.hammer), 160, lineY: 219)
        drawField(nc.helmetWeight, 465, lineY: 219)
        drawField(nc.hammerCushionMaterial, 160, lineY: 234)
        drawField(nc.pileCushionMaterial, 465, lineY: 234)
        drawField(nc.hammerCushionArea, 160, lineY: 249)
        drawField(nc.hammerCushionThickness, 160, lineY: 264)
        drawField(nc.pileCushionArea, 465, lineY: 249)
        drawField(nc.pileCushionThickness, 465, lineY: 264)

        let rowY0: CGFloat = 323
        let rowHeight: CGFloat = 14.3
        let depthRect = CGRect(x: 28, y: 0, width: 66, height: rowHeight)
        let blowsRect = CGRect(x: 94, y: 0, width: 57, height: rowHeight)
        let setRect = CGRect(x: 151, y: 0, width: 57, height: rowHeight)
        let resistanceRect = CGRect(x: 208, y: 0, width: 66, height: rowHeight)
        let remarksX: CGFloat = 278

        for (row, foot) in feet.enumerated() {
            let y = rowY0 + CGFloat(row) * rowHeight
            let bpf = Double(foot.blows.count)
            let setFor10 = bpf > 0 ? String(format: "%.2f", 120.0 / bpf) : ""
            drawCentered(fmt1(foot.footMark), in: rect(depthRect.minX, y + 3, depthRect.width, depthRect.height), fontSize: 6.9)
            drawCentered(String(foot.blows.count), in: rect(blowsRect.minX, y + 3, blowsRect.width, blowsRect.height), fontSize: 6.9)
            drawCentered(setFor10, in: rect(setRect.minX, y + 3, setRect.width, setRect.height), fontSize: 6.9)
            drawCentered(fd.achievedDrivingResistanceTons, in: rect(resistanceRect.minX, y + 3, resistanceRect.width, resistanceRect.height), fontSize: 6.9)
            draw(foot.soilType, remarksX, y + 3, fontSize: 6.9)
        }

        let remarks = [nc.remarks, fd.additionalInfo].filter { !$0.isEmpty }.joined(separator: " | ")
        for (index, line) in wrappedLines(remarks, maxWidth: 292, fontSize: 6.5).prefix(rowsPerPage).enumerated() {
            draw(line, remarksX, rowY0 + CGFloat(index) * rowHeight + 3, fontSize: 6.5)
        }

        draw(nc.sheetNumber, 474, 763, fontSize: 7.2)
        draw(nc.sheetCount, 524, 763, fontSize: 7.2)
    }
}
