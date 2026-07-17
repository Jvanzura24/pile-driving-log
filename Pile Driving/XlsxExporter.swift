import Foundation

/* ---------------------------------------------------------------
   XLSX export — SCDOT Form 700.15 workbook.
   Builds a real Office Open XML spreadsheet with no third-party
   dependencies: the .xlsx container is a zip archive written here
   with stored (uncompressed) entries, holding hand-generated XML
   parts. Sheet 1 mirrors the form's page-1 fields; sheet 2 holds
   the pages 2-4 blow log.
------------------------------------------------------------------*/

enum XlsxExporter {

    /// Cell style indexes — must match the order of cellXfs in stylesXml.
    private enum Style {
        static let plain = 0
        static let bold = 1
        static let title = 2
        static let header = 3   // bold + gray fill + border
        static let boxed = 4    // bordered table cell
    }

    static func buildFormXlsx(_ pile: Pile) -> Data {
        var zip = ZipArchive()
        func add(_ name: String, _ xml: String) {
            zip.addFile(named: name, data: Data(xml.utf8))
        }
        add("[Content_Types].xml", contentTypesXml)
        add("_rels/.rels", rootRelsXml)
        add("xl/workbook.xml", workbookXml)
        add("xl/_rels/workbook.xml.rels", workbookRelsXml)
        add("xl/styles.xml", stylesXml)
        add("xl/worksheets/sheet1.xml", formSheetXml(pile))
        add("xl/worksheets/sheet2.xml", blowLogSheetXml(pile))
        return zip.finish()
    }

    // MARK: - Sheet 1: Form 700.15 page-1 fields

    private static func formSheetXml(_ pile: Pile) -> String {
        let fd = pile.formData
        var sheet = SheetBuilder()
        sheet.columnWidths = [(1, 30), (2, 18), (3, 7), (4, 3), (5, 30), (6, 18), (7, 7)]

        let titleRow = sheet.row([t(1, "PILE DRIVING LOG", Style.title), t(6, "Form 700.15")])
        sheet.merge(fromCol: 1, toCol: 5, row: titleRow)
        sheet.row([t(1, "South Carolina Department of Transportation"), t(6, "Rev. 12/2024")])
        sheet.blankRow()

        // Values stay as text so entries like serial numbers keep leading zeros.
        func fieldRow(_ l1: String, _ v1: String, _ l2: String = "", _ v2: String = "") {
            var cells = [t(1, l1, Style.bold), t(2, v1)]
            if !l2.isEmpty { cells += [t(5, l2, Style.bold), t(6, v2)] }
            sheet.row(cells)
        }
        func wideRow(_ label: String, _ value: String) {
            let r = sheet.row([t(1, label, Style.bold), t(2, value)])
            sheet.merge(fromCol: 2, toCol: 7, row: r)
        }

        // Same field order and wording as the official form's page 1.
        fieldRow("Date", fd.date, "Contract #", fd.contractNumber)
        fieldRow("Project #", fd.projectNumber, "Road #", fd.roadNumber)
        wideRow("Road Info", fd.roadInfo)
        fieldRow("Bent #", pile.bridgeBent, "Pile #", pile.pileNumber)
        wideRow("Pile Type/Size", pile.pileType)
        fieldRow("Pile Length (Excluding Point)", pile.pileLengthFt, "Hammer Type", hammerTypeText(pile.hammer))
        fieldRow("Pile Point Exposed Length /Size", fd.pilePointExposedLengthSize, "Serial #", fd.serialNumber)
        fieldRow("Energy / Blow", fd.energyPerBlow, "Factored Design Load (tons)", fd.factoredDesignLoadTons)
        fieldRow("Resistance Factor (tons)", fd.resistanceFactor, "Operating Rate", fd.operatingRate)
        fieldRow("Nominal Resistance (tons)", fd.nominalResistanceTons, "Required Driving Resistance (tons)", fd.requiredDrivingResistanceTons)
        fieldRow("Driving Criteria", fd.drivingCriteria, "Achieved Driving Resistance (tons)", fd.achievedDrivingResistanceTons)
        wideRow("Pile Cushion Type & Thickness", fd.pileCushionTypeThickness)
        fieldRow("Required Min. Penetration", fd.requiredMinPenetration, "Actual Penetration", fd.actualPenetration)
        fieldRow("Start Time", fd.startTime, "Stop Time", fd.stopTime)
        fieldRow("Pile Fabricator", fd.pileFabricator, "Date Pile Cast", fd.datePileCast)

        // Elevation / as-built table with the form's N/A checkboxes.
        sheet.blankRow()
        func naBox(_ na: Bool) -> String { na ? "N/A ☒" : "N/A ☐" }
        func elevationRow(_ left: (String, String, Bool), _ right: (String, String, Bool)) {
            sheet.row([
                t(1, left.0, Style.header), t(2, left.2 ? "" : left.1, Style.boxed), t(3, naBox(left.2), Style.boxed),
                t(5, right.0, Style.header), t(6, right.2 ? "" : right.1, Style.boxed), t(7, naBox(right.2), Style.boxed),
            ])
        }
        elevationRow(("Template Elev.", fd.templateElev, fd.templateElevNA),
                     ("Water Elev", fd.waterElev, fd.waterElevNA))
        elevationRow(("Min. Concrete Tip Elev.", fd.minConcreteTipElev, fd.minConcreteTipElevNA),
                     ("Min. Steel Tip Elev", fd.minSteelTipElev, fd.minSteelTipElevNA))
        elevationRow(("Pile Cut-Off Elev", fd.pileCutOffElev, fd.pileCutOffElevNA),
                     ("Original Ground Elev", fd.originalGroundElev, fd.originalGroundElevNA))
        elevationRow(("Final Elev. Concrete Tip", fd.finalElevConcreteTip, fd.finalElevConcreteTipNA),
                     ("Final Elev. Steel Tip", fd.finalElevSteelTip, fd.finalElevSteelTipNA))
        elevationRow(("PG Hose Length", fd.pgHoseLength, fd.pgHoseLengthNA),
                     ("Pile Cut-Off", fd.pileCutOff, fd.pileCutOffNA))
        elevationRow(("Elev. Existing Bridge Deck", fd.elevExistingBridgeDeck, fd.elevExistingBridgeDeckNA),
                     ("Pile Rebound", fd.pileRebound, fd.pileReboundNA))
        elevationRow(("Pile Vertical Alignment", fd.pileVerticalAlignment, fd.pileVerticalAlignmentNA),
                     ("Pile Variance from Plan", fd.pileVarianceFromPlan, fd.pileVarianceFromPlanNA))
        elevationRow(("Concrete Build-Up / Splice", fd.concreteBuildUpSplice, fd.concreteBuildUpSpliceNA),
                     ("Concrete Pay Length", fd.concretePayLength, fd.concretePayLengthNA))
        elevationRow(("# of Steel Splices", fd.numSteelSplices, fd.numSteelSplicesNA),
                     ("Steel Pay Length", fd.steelPayLength, fd.steelPayLengthNA))
        elevationRow(("Bottom Elev Predrilled Hole", fd.bottomElevPredrilledHole, fd.bottomElevPredrilledHoleNA),
                     ("Reinforced Pile Tip", fd.reinforcedPileTip, fd.reinforcedPileTipNA))

        sheet.blankRow()
        let infoRow = sheet.row([t(1, "Additional Info.", Style.header), t(2, fd.additionalInfo, Style.boxed)])
        sheet.merge(fromCol: 2, toCol: 7, row: infoRow)
        sheet.blankRow()
        sheet.row([t(1, "Contractor Rep Signature:", Style.bold), t(5, "Date:", Style.bold)])
        sheet.blankRow()
        sheet.row([t(1, "SCDOT Inspector Signature:", Style.bold), t(5, "Date:", Style.bold)])

        return sheet.xml()
    }

    // MARK: - Sheet 2: blow log (same columns as the form's pages 2-4)

    private static func blowLogSheetXml(_ pile: Pile) -> String {
        let fd = pile.formData
        let steelCol = fd.pileMaterial == "Steel"
        let concreteCol = fd.pileMaterial == "Concrete"

        var sheet = SheetBuilder()
        sheet.columnWidths = [(1, 16), (2, 10), (3, 14), (4, 7), (5, 17), (6, 7), (7, 10), (8, 10)]
        sheet.row([
            t(1, "Soil Type", Style.header),
            t(2, "Mark", Style.header),
            t(3, "Steel Tip Elev", Style.header),
            t(4, "N/A", Style.header),
            t(5, "Concrete Tip Elev", Style.header),
            t(6, "N/A", Style.header),
            t(7, "Blows/ ft", Style.header),
            t(8, "Stroke", Style.header),
        ])
        for f in pile.feet {
            let elev = Calc.footElevation(pile: pile, footMark: f.footMark)
            let stroke = Calc.footStats(hammer: pile.hammer, foot: f).avgStroke
            sheet.row([
                t(1, f.soilType, Style.boxed),
                n(2, f.footMark, Style.boxed),
                steelCol && elev != nil ? n(3, elev!, Style.boxed) : t(3, "", Style.boxed),
                t(4, concreteCol ? "☒" : "☐", Style.boxed),
                concreteCol && elev != nil ? n(5, elev!, Style.boxed) : t(5, "", Style.boxed),
                t(6, steelCol ? "☒" : "☐", Style.boxed),
                n(7, Double(f.blows.count), Style.boxed),
                stroke != nil ? n(8, (stroke! * 10).rounded() / 10, Style.boxed) : t(8, "", Style.boxed),
            ])
        }
        return sheet.xml()
    }

    private static func t(_ col: Int, _ text: String, _ style: Int = Style.plain) -> SheetBuilder.Cell {
        SheetBuilder.Cell(col: col, value: .text(text), style: style)
    }

    private static func n(_ col: Int, _ value: Double, _ style: Int = Style.plain) -> SheetBuilder.Cell {
        SheetBuilder.Cell(col: col, value: .number(value), style: style)
    }

    // MARK: - Fixed workbook parts

    private static let contentTypesXml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
        <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
        <Default Extension="xml" ContentType="application/xml"/>
        <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
        <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
        <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
        <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
        </Types>
        """

    private static let rootRelsXml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
        <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
        </Relationships>
        """

    private static let workbookXml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
        <sheets>
        <sheet name="Form 700.15" sheetId="1" r:id="rId1"/>
        <sheet name="Blow Log" sheetId="2" r:id="rId2"/>
        </sheets>
        </workbook>
        """

    private static let workbookRelsXml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
        <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
        <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
        <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
        </Relationships>
        """

    /// cellXfs order defines the Style indexes above.
    private static let stylesXml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
        <fonts count="3">
        <font><sz val="11"/><name val="Calibri"/></font>
        <font><b/><sz val="11"/><name val="Calibri"/></font>
        <font><b/><sz val="14"/><name val="Calibri"/></font>
        </fonts>
        <fills count="3">
        <fill><patternFill patternType="none"/></fill>
        <fill><patternFill patternType="gray125"/></fill>
        <fill><patternFill patternType="solid"><fgColor rgb="FFE8E8E8"/><bgColor indexed="64"/></patternFill></fill>
        </fills>
        <borders count="2">
        <border><left/><right/><top/><bottom/><diagonal/></border>
        <border><left style="thin"/><right style="thin"/><top style="thin"/><bottom style="thin"/><diagonal/></border>
        </borders>
        <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
        <cellXfs count="5">
        <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
        <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
        <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>
        <xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>
        <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1"/>
        </cellXfs>
        <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
        </styleSheet>
        """
}

// MARK: - Worksheet XML builder

private struct SheetBuilder {
    enum Value {
        case text(String)
        case number(Double)
    }
    struct Cell {
        var col: Int
        var value: Value
        var style: Int
    }

    var columnWidths: [(column: Int, width: Double)] = []
    private var rowsXml = ""
    private var rowIndex = 0
    private var merges: [String] = []

    static func colLetter(_ col: Int) -> String {
        var c = col, s = ""
        while c > 0 {
            s = String(UnicodeScalar(UInt8(65 + (c - 1) % 26))) + s
            c = (c - 1) / 26
        }
        return s
    }

    @discardableResult
    mutating func row(_ cells: [Cell]) -> Int {
        rowIndex += 1
        rowsXml += "<row r=\"\(rowIndex)\">"
        for cell in cells.sorted(by: { $0.col < $1.col }) {
            let ref = Self.colLetter(cell.col) + String(rowIndex)
            switch cell.value {
            case .number(let v):
                rowsXml += "<c r=\"\(ref)\" s=\"\(cell.style)\"><v>\(v)</v></c>"
            case .text(let s) where s.isEmpty:
                rowsXml += "<c r=\"\(ref)\" s=\"\(cell.style)\"/>"
            case .text(let s):
                rowsXml += "<c r=\"\(ref)\" s=\"\(cell.style)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(xmlEscape(s))</t></is></c>"
            }
        }
        rowsXml += "</row>"
        return rowIndex
    }

    mutating func blankRow() {
        row([])
    }

    mutating func merge(fromCol: Int, toCol: Int, row: Int) {
        merges.append("\(Self.colLetter(fromCol))\(row):\(Self.colLetter(toCol))\(row)")
    }

    func xml() -> String {
        var s = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
        s += "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
        if !columnWidths.isEmpty {
            s += "<cols>"
            for c in columnWidths {
                s += "<col min=\"\(c.column)\" max=\"\(c.column)\" width=\"\(c.width)\" customWidth=\"1\"/>"
            }
            s += "</cols>"
        }
        s += "<sheetData>" + rowsXml + "</sheetData>"
        if !merges.isEmpty {
            s += "<mergeCells count=\"\(merges.count)\">"
            for m in merges { s += "<mergeCell ref=\"\(m)\"/>" }
            s += "</mergeCells>"
        }
        s += "</worksheet>"
        return s
    }
}

private func xmlEscape(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
}

// MARK: - Minimal zip writer (stored entries — no compression needed)

private struct ZipArchive {
    private var fileData = Data()
    private var centralDirectory = Data()
    private var entryCount: UInt16 = 0

    mutating func addFile(named name: String, data: Data) {
        let nameBytes = Data(name.utf8)
        let crc = crc32(data)
        let size = UInt32(data.count)
        let offset = UInt32(fileData.count)

        // Local file header
        fileData.appendLE32(0x04034B50)
        fileData.appendLE16(20)                       // version needed to extract
        fileData.appendLE16(0)                        // flags
        fileData.appendLE16(0)                        // method: stored
        fileData.appendLE16(0)                        // mod time
        fileData.appendLE16(0)                        // mod date
        fileData.appendLE32(crc)
        fileData.appendLE32(size)                     // compressed size
        fileData.appendLE32(size)                     // uncompressed size
        fileData.appendLE16(UInt16(nameBytes.count))
        fileData.appendLE16(0)                        // extra field length
        fileData.append(nameBytes)
        fileData.append(data)

        // Central directory entry
        centralDirectory.appendLE32(0x02014B50)
        centralDirectory.appendLE16(20)               // version made by
        centralDirectory.appendLE16(20)               // version needed
        centralDirectory.appendLE16(0)                // flags
        centralDirectory.appendLE16(0)                // method
        centralDirectory.appendLE16(0)                // mod time
        centralDirectory.appendLE16(0)                // mod date
        centralDirectory.appendLE32(crc)
        centralDirectory.appendLE32(size)
        centralDirectory.appendLE32(size)
        centralDirectory.appendLE16(UInt16(nameBytes.count))
        centralDirectory.appendLE16(0)                // extra field length
        centralDirectory.appendLE16(0)                // comment length
        centralDirectory.appendLE16(0)                // disk number
        centralDirectory.appendLE16(0)                // internal attributes
        centralDirectory.appendLE32(0)                // external attributes
        centralDirectory.appendLE32(offset)
        centralDirectory.append(nameBytes)

        entryCount += 1
    }

    func finish() -> Data {
        var out = fileData
        out.append(centralDirectory)
        // End of central directory record
        out.appendLE32(0x06054B50)
        out.appendLE16(0)                             // disk number
        out.appendLE16(0)                             // central directory disk
        out.appendLE16(entryCount)
        out.appendLE16(entryCount)
        out.appendLE32(UInt32(centralDirectory.count))
        out.appendLE32(UInt32(fileData.count))        // central directory offset
        out.appendLE16(0)                             // comment length
        return out
    }
}

private let crc32Table: [UInt32] = (0...255).map { i in
    var c = UInt32(i)
    for _ in 0..<8 {
        c = (c & 1) == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1
    }
    return c
}

private func crc32(_ data: Data) -> UInt32 {
    var crc: UInt32 = 0xFFFFFFFF
    for byte in data {
        crc = crc32Table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
    }
    return crc ^ 0xFFFFFFFF
}

private extension Data {
    mutating func appendLE16(_ v: UInt16) {
        append(UInt8(v & 0xFF))
        append(UInt8(v >> 8))
    }
    mutating func appendLE32(_ v: UInt32) {
        append(UInt8(v & 0xFF))
        append(UInt8((v >> 8) & 0xFF))
        append(UInt8((v >> 16) & 0xFF))
        append(UInt8((v >> 24) & 0xFF))
    }
}
