#if canImport(PDFKit) && canImport(UIKit)
import Foundation
import PDFKit
import CoreText
import UIKit

/* ---------------------------------------------------------------
   PDF export — fills the official SCDOT Form 700.15 fillable PDF
   (bundled as Form700-15.pdf, Rev. 12/2024, 75-row blow log).

   The app's data is flattened: values are drawn permanently into
   the page content so they show in every PDF viewer and can't be
   edited afterward. Form fields the app didn't fill are carried
   over as live AcroForm widgets, so the remaining blanks (e.g.
   signatures) can still be filled in by hand.

   Page 1 fields are matched by their AcroForm field names; the
   blow-log pages (2-4) use inconsistent auto-generated names, so
   their widgets are matched by table column position instead.
------------------------------------------------------------------*/

enum FormPDFExporter {

    enum Fill {
        case text(String)
        case check
    }

    /// Fills the bundled official form. Returns nil if the resource is
    /// missing so callers can fall back to the drawn-from-scratch PDF.
    static func buildFormPDF(_ pile: Pile) -> Data? {
        guard let url = Bundle.main.url(forResource: "Form700-15", withExtension: "pdf") else { return nil }
        return fill(blankFormURL: url, pile: pile)
    }

    static func fill(blankFormURL: URL, pile: Pile) -> Data? {
        guard let doc = PDFDocument(url: blankFormURL), doc.pageCount >= 4 else { return nil }
        var fills: [Int: [(PDFAnnotation, Fill)]] = [:]
        fills[0] = page1Fills(doc, pile)
        collectBlowLogFills(doc, pile, into: &fills)
        return flatten(doc, fills: fills)
    }

    // MARK: - Page 1: named fields

    static func page1Fills(_ doc: PDFDocument, _ pile: Pile) -> [(PDFAnnotation, Fill)] {
        guard let page = doc.page(at: 0) else { return [] }
        let fd = pile.formData
        func naValue(_ value: String, _ na: Bool) -> String { na ? "" : value }

        let text: [String: String] = [
            "Date": fd.date,
            "Contract": fd.contractNumber,
            "Project": fd.projectNumber,
            "Road": fd.roadNumber,
            "Road Info": fd.roadInfo,
            "Bent": pile.bridgeBent,
            "Pile": pile.pileNumber,
            "Pile TypeSize": pile.pileType,
            "Pile Length Excluding Point": pile.pileLengthFt,
            "Pile Point Exposed Length Size": fd.pilePointExposedLengthSize,
            "Hammer Type 1": hammerTypeText(pile.hammer),
            "Hammer Type 2": fd.serialNumber,      // this field sits on the Serial # row
            "Energy  Blow": fd.energyPerBlow,
            "Factored Design Load tons": fd.factoredDesignLoadTons,
            "undefined": fd.resistanceFactor,      // the Resistance Factor (tons) field
            "Operating Rate": fd.operatingRate,
            "Nominal Resistance tons": fd.nominalResistanceTons,
            "Required Driving Resistance tons": fd.requiredDrivingResistanceTons,
            "Driving Criteria": fd.drivingCriteria,
            "Achieved Driving Resistance tons": fd.achievedDrivingResistanceTons,
            "Pile Cushion Type  Thickness": fd.pileCushionTypeThickness,
            "Required Min Penetration": fd.requiredMinPenetration,
            "Actual Penetration": fd.actualPenetration,
            "Start Time": fd.startTime,
            "Stop Time": fd.stopTime,
            "Pile Fabricator": fd.pileFabricator,
            "Date Pile Cast": fd.datePileCast,
            "TEMPLATE": naValue(fd.templateElev, fd.templateElevNA),
            "WATER ELEV": naValue(fd.waterElev, fd.waterElevNA),
            "MIN CONCRETE TIP": naValue(fd.minConcreteTipElev, fd.minConcreteTipElevNA),
            "MIN STEEL TIP": naValue(fd.minSteelTipElev, fd.minSteelTipElevNA),
            "PILE CUT OFF ELEV": naValue(fd.pileCutOffElev, fd.pileCutOffElevNA),
            "ORGINAL GROUND": naValue(fd.originalGroundElev, fd.originalGroundElevNA),
            "FINAL CONCRETE": naValue(fd.finalElevConcreteTip, fd.finalElevConcreteTipNA),
            "FINAL STEEL TIP": naValue(fd.finalElevSteelTip, fd.finalElevSteelTipNA),
            "PG HOSE LENGTH": naValue(fd.pgHoseLength, fd.pgHoseLengthNA),
            "PILE CUT OFF": naValue(fd.pileCutOff, fd.pileCutOffNA),
            "Elev Existing Bridge Deck": naValue(fd.elevExistingBridgeDeck, fd.elevExistingBridgeDeckNA),
            "PILE REBOUND": naValue(fd.pileRebound, fd.pileReboundNA),
            "PILE VERTICAL ALIGNMENT": naValue(fd.pileVerticalAlignment, fd.pileVerticalAlignmentNA),
            "Pile Variance from Plan": naValue(fd.pileVarianceFromPlan, fd.pileVarianceFromPlanNA),
            "BUILD UP/SPLICE": naValue(fd.concreteBuildUpSplice, fd.concreteBuildUpSpliceNA),
            "Concrete Pay Length": naValue(fd.concretePayLength, fd.concretePayLengthNA),
            "# OF SPLICES": naValue(fd.numSteelSplices, fd.numSteelSplicesNA),
            "STEEL PAY": naValue(fd.steelPayLength, fd.steelPayLengthNA),
            "PREDRILLED HOLE": naValue(fd.bottomElevPredrilledHole, fd.bottomElevPredrilledHoleNA),
            "Text1": fd.additionalInfo,
        ]
        let checks: [String: Bool] = [
            "NA2": fd.templateElevNA, "NA3": fd.minConcreteTipElevNA,
            "NA4": fd.pileCutOffElevNA, "NA5": fd.finalElevConcreteTipNA,
            "NA6": fd.pgHoseLengthNA, "NA7": fd.elevExistingBridgeDeckNA,
            "NA8": fd.pileVerticalAlignmentNA, "NA9": fd.concreteBuildUpSpliceNA,
            "NA10": fd.numSteelSplicesNA, "NA11": fd.bottomElevPredrilledHoleNA,
            "NA12": fd.waterElevNA, "NA13": fd.minSteelTipElevNA,
            "NA14": fd.originalGroundElevNA, "NA15": fd.finalElevSteelTipNA,
            "NA16": fd.pileCutOffNA, "NA17": fd.pileReboundNA,
            "NA18": fd.pileVarianceFromPlanNA, "NA19": fd.concretePayLengthNA,
            "NA20": fd.steelPayLengthNA, "NA21": fd.reinforcedPileTipNA,
        ]

        var result: [(PDFAnnotation, Fill)] = []
        for annotation in page.annotations {
            guard let name = annotation.fieldName else { continue }
            if let value = text[name] {
                if !value.isEmpty { result.append((annotation, .text(value))) }
            } else if let checked = checks[name] {
                if checked { result.append((annotation, .check)) }
            } else if name == "Dropdown4" {
                // Reinforced Pile Tip — the blank ships with "No" preselected.
                let value = fd.reinforcedPileTipNA
                    ? "" : fd.reinforcedPileTip.trimmingCharacters(in: .whitespaces)
                if value.isEmpty {
                    annotation.widgetStringValue = " "   // clear the preset; stays fillable
                } else {
                    result.append((annotation, .text(value)))
                }
            }
        }
        return result
    }

    // MARK: - Pages 2-4: blow log matched by column position

    static func collectBlowLogFills(
        _ doc: PDFDocument, _ pile: Pile, into fills: inout [Int: [(PDFAnnotation, Fill)]]
    ) {
        let fd = pile.formData
        let steel = fd.pileMaterial == "Steel"
        let concrete = fd.pileMaterial == "Concrete"
        var footIndex = 0

        for pageIndex in 1..<doc.pageCount {
            guard footIndex < pile.feet.count, let page = doc.page(at: pageIndex) else { break }
            var result: [(PDFAnnotation, Fill)] = []

            // The header row sits above y=660; everything below is data rows.
            func texts(_ xRange: ClosedRange<CGFloat>) -> [PDFAnnotation] {
                page.annotations
                    .filter { $0.widgetFieldType == .text && xRange.contains($0.bounds.minX) && $0.bounds.midY < 660 }
                    .sorted { $0.bounds.midY > $1.bounds.midY }
            }
            func buttons(_ xRange: ClosedRange<CGFloat>) -> [PDFAnnotation] {
                page.annotations
                    .filter { $0.widgetFieldType == .button && xRange.contains($0.bounds.minX) && $0.bounds.midY < 660 }
                    .sorted { $0.bounds.midY > $1.bounds.midY }
            }
            let soil = page.annotations
                .filter { $0.widgetFieldType == .choice && $0.bounds.midY < 660 }
                .sorted { $0.bounds.midY > $1.bounds.midY }
            let headerChoice = page.annotations
                .first { $0.widgetFieldType == .choice && $0.bounds.midY >= 660 }

            let marks = texts(90...150)
            let steelElevs = texts(160...250)
            let steelNAs = buttons(270...300)
            let concreteElevs = texts(300...350)
            let concreteNAs = buttons(400...430)
            let blows = texts(420...470)
            let strokes = texts(480...560)

            // Material applies to the entire drive, including unused rows on the
            // official form: mark every opposite tip-elevation cell as N/A.
            if concrete {
                for box in steelNAs { result.append((box, .check)) }
            }
            if steel {
                for box in concreteNAs { result.append((box, .check)) }
            }

            // The unlabeled last column's header is a Pressure/Stroke dropdown;
            // we report the computed average stroke there.
            let logMeasurement = fd.logMeasurement == "Pressure" ? "Pressure" : "Stroke"
            if let headerChoice { result.append((headerChoice, .text(logMeasurement))) }

            for row in 0..<marks.count {
                guard footIndex < pile.feet.count else { break }
                let foot = pile.feet[footIndex]
                footIndex += 1

                result.append((marks[row], .text(fmt1(foot.footMark))))
                result.append((blows[row], .text(String(foot.blows.count))))

                if !foot.soilType.isEmpty, row < soil.count {
                    result.append((soil[row], .text(foot.soilType)))
                }

                let elev = Calc.footElevation(pile: pile, footMark: foot.footMark)
                if steel, let elev { result.append((steelElevs[row], .text(fmt1(elev)))) }
                if concrete, let elev { result.append((concreteElevs[row], .text(fmt1(elev)))) }
                let stats = Calc.footStats(hammer: pile.hammer, foot: foot)
                if logMeasurement == "Stroke", stats.avgStroke != nil, row < strokes.count {
                    result.append((strokes[row], .text(fmtStroke(stats.avgStroke))))
                }
            }
            fills[pageIndex] = result
        }
    }

    // MARK: - Flattening

    /// Re-renders the form with the filled values drawn into the page content
    /// (so they display everywhere and can't be edited), then carries the
    /// untouched widgets over so the remaining blanks stay fillable.
    static func flatten(_ doc: PDFDocument, fills: [Int: [(PDFAnnotation, Fill)]]) -> Data? {
        let out = NSMutableData()
        guard let consumer = CGDataConsumer(data: out as CFMutableData),
              let firstPage = doc.page(at: 0)
        else { return nil }
        var mediaBox = firstPage.bounds(for: .mediaBox)
        guard let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else { return nil }

        for pageIndex in 0..<doc.pageCount {
            guard let page = doc.page(at: pageIndex), let cgPage = page.pageRef else { continue }
            ctx.beginPDFPage(nil)
            ctx.saveGState()
            ctx.drawPDFPage(cgPage)   // static page content only — no widgets
            ctx.restoreGState()
            for (annotation, fill) in fills[pageIndex] ?? [] {
                switch fill {
                case .text(let string):
                    drawText(string, in: annotation.bounds, multiline: annotation.isMultiline, ctx)
                case .check:
                    drawCheckedBox(in: annotation.bounds, ctx)
                }
            }
            ctx.endPDFPage()
        }
        ctx.closePDF()

        // Move the unfilled widgets onto the flattened pages.
        guard let newDoc = PDFDocument(data: out as Data) else { return out as Data }
        let filledIDs = Set(fills.values.joined().map { ObjectIdentifier($0.0) })
        for pageIndex in 0..<doc.pageCount {
            guard let oldPage = doc.page(at: pageIndex), let newPage = newDoc.page(at: pageIndex) else { continue }
            for annotation in oldPage.annotations where !filledIDs.contains(ObjectIdentifier(annotation)) {
                oldPage.removeAnnotation(annotation)
                newPage.addAnnotation(annotation)
            }
        }
        return newDoc.dataRepresentation()
    }

    /// Font for the stamped-in values. Prefers Minion Pro if a licensed copy
    /// is bundled and registered; otherwise uses the iOS system serif
    /// (New York), falling back to Georgia — both close to Minion Pro in feel.
    static func serifFont(_ size: CGFloat) -> CTFont {
        let minion = CTFontCreateWithName("Minion Pro" as CFString, size, nil)
        if (CTFontCopyPostScriptName(minion) as String).range(of: "Minion", options: .caseInsensitive) != nil {
            return minion
        }
        let base = UIFont.systemFont(ofSize: size)
        let uiFont: UIFont
        if let descriptor = base.fontDescriptor.withDesign(.serif) {
            uiFont = UIFont(descriptor: descriptor, size: size)
        } else {
            uiFont = UIFont(name: "Georgia", size: size) ?? base
        }
        return CTFontCreateWithFontDescriptor(uiFont.fontDescriptor as CTFontDescriptor, size, nil)
    }

    static func drawText(_ string: String, in bounds: CGRect, multiline: Bool, _ ctx: CGContext) {
        guard !string.isEmpty else { return }
        let inset = bounds.insetBy(dx: 2, dy: 1)
        func attributed(_ size: CGFloat) -> CFAttributedString {
            let font = serifFont(size)
            let attrs: [NSAttributedString.Key: Any] = [
                NSAttributedString.Key(kCTFontAttributeName as String): font,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0, alpha: 1),
            ]
            return NSAttributedString(string: string, attributes: attrs)
        }

        ctx.saveGState()
        ctx.textMatrix = .identity
        if multiline {
            let framesetter = CTFramesetterCreateWithAttributedString(attributed(8))
            let path = CGPath(rect: inset, transform: nil)
            let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: 0, length: 0), path, nil)
            CTFrameDraw(frame, ctx)
        } else {
            var fontSize: CGFloat = 9
            var line = CTLineCreateWithAttributedString(attributed(fontSize))
            let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            if width > inset.width {
                fontSize = max(5, fontSize * inset.width / width)
                line = CTLineCreateWithAttributedString(attributed(fontSize))
            }
            ctx.textPosition = CGPoint(x: inset.minX, y: bounds.midY - fontSize * 0.36)
            CTLineDraw(line, ctx)
        }
        ctx.restoreGState()
    }

    /// The empty box outline is part of the removed widget's appearance,
    /// so draw both the box and the X.
    static func drawCheckedBox(in bounds: CGRect, _ ctx: CGContext) {
        let box = bounds.insetBy(dx: 0.5, dy: 0.5)
        let x = box.insetBy(dx: 1.8, dy: 1.8)
        ctx.saveGState()
        ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
        ctx.setLineWidth(0.8)
        ctx.stroke(box)
        ctx.setLineWidth(1.2)
        ctx.move(to: CGPoint(x: x.minX, y: x.minY))
        ctx.addLine(to: CGPoint(x: x.maxX, y: x.maxY))
        ctx.move(to: CGPoint(x: x.minX, y: x.maxY))
        ctx.addLine(to: CGPoint(x: x.maxX, y: x.minY))
        ctx.strokePath()
        ctx.restoreGState()
    }
}
#endif
