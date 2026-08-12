import Foundation

/* ---------------------------------------------------------------
   FDOT XLSX export — fills the official Form 700-010-60 workbook.

   The official template is bundled as FDOTForm70001060Template, an extracted
   XLSX package from FDOT's 70001060.xlsx. This exporter edits only the XML
   cells populated from the app, then writes the full package back to .xlsx.
------------------------------------------------------------------*/

enum FDOTXlsxExporter {
    private static let templateDirectory = "FDOTForm70001060Template"
    private static let templateExtension = "bundle"

    static func buildFormXlsx(_ pile: Pile) -> Data? {
        if let root = Bundle.main.url(forResource: templateDirectory, withExtension: templateExtension) {
            return buildFromTemplateDirectory(root, pile)
        }
        return buildFromFlattenedResources(pile)
            ?? Bundle.main.url(forResource: "70001060", withExtension: "xlsx")
                .flatMap { try? Data(contentsOf: $0) }
    }

    private static func buildFromTemplateDirectory(_ root: URL, _ pile: Pile) -> Data? {
        var zip = FDOTZipArchive()
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        for case let fileURL as URL in enumerator {
            guard (try? fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
            guard var data = try? Data(contentsOf: fileURL) else { continue }
            let relativePath = fileURL.path.replacingOccurrences(of: root.path + "/", with: "")
            data = filledData(data, relativePath: relativePath, pile: pile)
            zip.addFile(named: relativePath, data: data)
        }
        return zip.finish()
    }

    private static func buildFromFlattenedResources(_ pile: Pile) -> Data? {
        guard let resourceURL = Bundle.main.resourceURL,
              let files = try? FileManager.default.contentsOfDirectory(at: resourceURL, includingPropertiesForKeys: nil)
        else { return nil }

        var zip = FDOTZipArchive()
        var added = 0
        for fileURL in files {
            let name = fileURL.lastPathComponent
            guard let relativePath = relativePathForFlattenedResource(named: name),
                  var data = try? Data(contentsOf: fileURL)
            else { continue }
            data = filledData(data, relativePath: relativePath, pile: pile)
            zip.addFile(named: relativePath, data: data)
            added += 1
        }
        return added > 0 ? zip.finish() : nil
    }

    private static func filledData(_ data: Data, relativePath: String, pile: Pile) -> Data {
        var data = data
        if relativePath == "xl/worksheets/sheet1.xml", var xml = String(data: data, encoding: .utf8) {
            fillPageOne(&xml, pile)
            data = Data(xml.utf8)
        } else if let logPage = logPageIndex(for: relativePath), var xml = String(data: data, encoding: .utf8) {
            fillLogPage(&xml, pile, pageIndex: logPage)
            data = Data(xml.utf8)
        } else if relativePath == "xl/worksheets/sheet8.xml", var xml = String(data: data, encoding: .utf8) {
            fillReferenceInputs(&xml, pile)
            data = Data(xml.utf8)
        }
        return data
    }

    private static func relativePathForFlattenedResource(named name: String) -> String? {
        if name == "[Content_Types].xml" { return name }
        if name == ".rels" { return "_rels/.rels" }
        if name == "workbook.xml" { return "xl/workbook.xml" }
        if name == "workbook.xml.rels" { return "xl/_rels/workbook.xml.rels" }
        if ["styles.xml", "sharedStrings.xml", "calcChain.xml"].contains(name) { return "xl/\(name)" }
        if name == "theme1.xml" { return "xl/theme/theme1.xml" }
        if name == "app.xml" || name == "core.xml" { return "docProps/\(name)" }
        if name.hasPrefix("sheet"), name.hasSuffix(".xml.rels") { return "xl/worksheets/_rels/\(name)" }
        if name.hasPrefix("sheet"), name.hasSuffix(".xml") { return "xl/worksheets/\(name)" }
        if name.hasPrefix("drawing"), name.hasSuffix(".xml.rels") { return "xl/drawings/_rels/\(name)" }
        if name.hasPrefix("drawing"), name.hasSuffix(".xml") { return "xl/drawings/\(name)" }
        if name.hasPrefix("vmlDrawing"), name.hasSuffix(".vml") { return "xl/drawings/\(name)" }
        if name.hasPrefix("image"), name.hasSuffix(".png") { return "xl/media/\(name)" }
        if name.hasPrefix("chart"), name.hasSuffix(".xml") { return "xl/charts/\(name)" }
        if name.hasPrefix("printerSettings"), name.hasSuffix(".bin") { return "xl/printerSettings/\(name)" }
        if name.hasPrefix("comments"), name.hasSuffix(".xml") { return "xl/\(name)" }
        if name.hasPrefix("item"), name.hasSuffix(".xml.rels") { return "customXml/_rels/\(name)" }
        if name.hasPrefix("itemProps"), name.hasSuffix(".xml") { return "customXml/\(name)" }
        if name.hasPrefix("item"), name.hasSuffix(".xml") { return "customXml/\(name)" }
        return nil
    }

    private static func logPageIndex(for path: String) -> Int? {
        switch path {
        case "xl/worksheets/sheet2.xml": return 0
        case "xl/worksheets/sheet3.xml": return 1
        case "xl/worksheets/sheet4.xml": return 2
        case "xl/worksheets/sheet6.xml": return 3
        case "xl/worksheets/sheet7.xml": return 4
        default: return nil
        }
    }

    private static func fillPageOne(_ xml: inout String, _ pile: Pile) {
        let fd = pile.formData
        let ff = fd.fdot
        let location = ff.centerlinePierBentStation.isEmpty ? (fd.roadInfo.isEmpty ? pile.location : fd.roadInfo) : ff.centerlinePierBentStation
        let minTip = firstNonEmpty([
            fd.minSteelTipElevNA ? "" : fd.minSteelTipElev,
            fd.minConcreteTipElevNA ? "" : fd.minConcreteTipElev,
        ])
        let finalTip = firstNonEmpty([
            fd.finalElevSteelTipNA ? "" : fd.finalElevSteelTip,
            fd.finalElevConcreteTipNA ? "" : fd.finalElevConcreteTip,
        ])

        setTextCell(&xml, ref: "AE6", value: pile.structure)
        setTextCell(&xml, ref: "K9", value: fd.projectNumber)
        setTextCell(&xml, ref: "AC9", value: fd.date)
        setTextCell(&xml, ref: "AW9", value: location)
        setTextCell(&xml, ref: "K12", value: pile.pileType)
        setNumericOrTextCell(&xml, ref: "AE12", value: pile.pileLengthFt)
        setTextCell(&xml, ref: "AT12", value: pile.bridgeBent)
        setTextCell(&xml, ref: "BE12", value: pile.pileNumber)
        setTextCell(&xml, ref: "O15", value: hammerTypeText(pile.hammer))
        setTextCell(&xml, ref: "Z15", value: fd.serialNumber)
        setNumericOrTextCell(&xml, ref: "AO15", value: pile.hammer.ratedEnergyFtLb.isEmpty ? fd.energyPerBlow : pile.hammer.ratedEnergyFtLb)
        setNumericOrTextCell(&xml, ref: "BD15", value: fd.operatingRate)
        setNumericOrTextCell(&xml, ref: "H18", value: fd.templateElevNA ? "" : fd.templateElev)
        setNumericOrTextCell(&xml, ref: "AD18", value: minTip)
        setNumericOrTextCell(&xml, ref: "AZ18", value: fd.pileCutOffElevNA ? "" : fd.pileCutOffElev)
        setNumericOrTextCell(&xml, ref: "X21", value: ff.dc2Elevation)
        setNumericOrTextCell(&xml, ref: "K23", value: ff.dcMaxStroke)
        setNumericOrTextCell(&xml, ref: "Z23", value: ff.practicalRefusalMinStroke)
        setTextCell(&xml, ref: "F24", value: fd.drivingCriteria)
        setNumericOrTextCell(&xml, ref: "K29", value: ff.scourElevation)
        setTextCell(&xml, ref: "Z29", value: fd.pileCushionTypeThickness)
        setTextCell(&xml, ref: "AF33", value: ff.hammerCushion)

        setTextCell(&xml, ref: "B40", value: ff.activity.isEmpty ? "DRIVE Pile" : ff.activity)
        setTextCell(&xml, ref: "L40", value: fd.date)
        setTextCell(&xml, ref: "T40", value: fd.startTime)
        setTextCell(&xml, ref: "AB40", value: fd.stopTime)
        setTextCell(&xml, ref: "AJ40", value: ff.weather)
        setTextCell(&xml, ref: "AP40", value: ff.temperature)
        setTextCell(&xml, ref: "AU40", value: ff.activityNotes.isEmpty ? fd.additionalInfo : ff.activityNotes)

        setTextCell(&xml, ref: "O49", value: ff.payItemNumber)
        setTextCell(&xml, ref: "AQ49", value: ff.workOrderNumber)
        setTextCell(&xml, ref: "N54", value: ff.manufacturedBy.isEmpty ? fd.pileFabricator : ff.manufacturedBy)
        setTextCell(&xml, ref: "AG54", value: ff.manufacturerPileNumber)
        setTextCell(&xml, ref: "BB54", value: fd.datePileCast)
        setNumericOrTextCell(&xml, ref: "H57", value: ff.tbmBmElevation)
        setNumericOrTextCell(&xml, ref: "AD57", value: ff.tbmBmRodRead)
        setNumericOrTextCell(&xml, ref: "BB57", value: ff.hiElevation)
        setNumericOrTextCell(&xml, ref: "O60", value: fd.bottomElevPredrilledHoleNA ? "" : fd.bottomElevPredrilledHole)
        setNumericOrTextCell(&xml, ref: "AD60", value: ff.groundRodRead)
        setNumericOrTextCell(&xml, ref: "BB60", value: fd.originalGroundElevNA ? "" : fd.originalGroundElev)
        setNumericOrTextCell(&xml, ref: "O63", value: ff.preformedElevation)
        setNumericOrTextCell(&xml, ref: "AD63", value: ff.bottomExcavationRodRead)
        setNumericOrTextCell(&xml, ref: "BB63", value: ff.bottomExcavationElevation)
        setNumericOrTextCell(&xml, ref: "H66", value: ff.pileHeadRodRead)
        setNumericOrTextCell(&xml, ref: "AJ66", value: ff.pileHeadElevation.isEmpty ? (fd.pileCutOffElevNA ? "" : fd.pileCutOffElev) : ff.pileHeadElevation)
        setNumericOrTextCell(&xml, ref: "BB66", value: ff.pileTipElevation.isEmpty ? finalTip : ff.pileTipElevation)
        setNumericOrTextCell(&xml, ref: "U69", value: ff.soilPlugElevation)
        setNumericOrTextCell(&xml, ref: "BB69", value: ff.naturalGroundElevation)
        setTextCell(&xml, ref: "AB82", value: ff.plumbOrBatter.isEmpty ? "PLUMB" : ff.plumbOrBatter)
        setNumericOrTextCell(&xml, ref: "BO157", value: ff.batterVertical)
        setNumericOrTextCell(&xml, ref: "BS157", value: ff.batterHorizontal)
    }

    private static func fillReferenceInputs(_ xml: inout String, _ pile: Pile) {
        let fd = pile.formData
        setNumericOrTextCell(&xml, ref: "H17", value: fd.templateElevNA ? "" : fd.templateElev)
        setTextCell(&xml, ref: "AJ17", value: fd.fdot.referenceDescription)
    }

    private static func fillLogPage(_ xml: inout String, _ pile: Pile, pageIndex: Int) {
        let rowsPerPage = 99
        let start = pageIndex * rowsPerPage
        let end = min(start + rowsPerPage, pile.feet.count)
        guard start < end else { return }

        let panels = [
            (depth: "B", ref: "F", blows: "K", stroke: "N", notes: "R"),
            (depth: "V", ref: "Z", blows: "AE", stroke: "AH", notes: "AL"),
            (depth: "AP", ref: "AT", blows: "AY", stroke: "BB", notes: "BF"),
        ]
        let hasRef = !pile.formData.templateElevNA && !pile.formData.templateElev.isEmpty

        for footIndex in start..<end {
            let local = footIndex - start
            let panel = panels[local / 33]
            let row = 16 + (local % 33) * 2
            let foot = pile.feet[footIndex]
            let stats = Calc.footStats(hammer: pile.hammer, foot: foot)

            setNumericCell(&xml, ref: "\(panel.depth)\(row)", value: foot.footMark)
            setTextCell(&xml, ref: "\(panel.ref)\(row)", value: hasRef ? "1" : "-")
            setNumericCell(&xml, ref: "\(panel.blows)\(row)", value: Double(foot.blows.count))
            if let stroke = roundStrokeHalf(stats.avgStroke) {
                setNumericCell(&xml, ref: "\(panel.stroke)\(row)", value: stroke)
            }
            setTextCell(&xml, ref: "\(panel.notes)\(row)", value: foot.soilType)
        }
    }

    private static func firstNonEmpty(_ values: [String]) -> String {
        values.first { !$0.isEmpty } ?? ""
    }

    private static func setNumericOrTextCell(_ xml: inout String, ref: String, value: String) {
        if let number = Double(value.trimmingCharacters(in: .whitespacesAndNewlines)) {
            setNumericCell(&xml, ref: ref, value: number)
        } else {
            setTextCell(&xml, ref: ref, value: value)
        }
    }

    private static func setNumericCell(_ xml: inout String, ref: String, value: Double) {
        let text = value == value.rounded() ? String(Int(value)) : String(format: "%.3f", value)
        setCell(&xml, ref: ref, innerXML: "<v>\(text)</v>", type: nil)
    }

    private static func setTextCell(_ xml: inout String, ref: String, value: String) {
        guard !value.isEmpty else { return }
        let escaped = xmlEscape(value)
        setCell(&xml, ref: ref, innerXML: "<is><t>\(escaped)</t></is>", type: "inlineStr")
    }

    private static func setCell(_ xml: inout String, ref: String, innerXML: String, type: String?) {
        guard let start = xml.range(of: "<c r=\"\(ref)\"") else { return }
        guard let tagEnd = xml[start.lowerBound...].firstIndex(of: ">") else { return }
        let tagText = String(xml[start.lowerBound...tagEnd])
        let style = styleAttribute(from: tagText)
        let typeAttribute = type.map { " t=\"\($0)\"" } ?? ""
        let replacement = "<c r=\"\(ref)\"\(style)\(typeAttribute)>\(innerXML)</c>"

        if tagText.hasSuffix("/>") {
            xml.replaceSubrange(start.lowerBound...tagEnd, with: replacement)
        } else if let end = xml[tagEnd...].range(of: "</c>") {
            xml.replaceSubrange(start.lowerBound..<end.upperBound, with: replacement)
        }
    }

    private static func styleAttribute(from tag: String) -> String {
        guard let styleStart = tag.range(of: " s=\"") else { return "" }
        let valueStart = styleStart.upperBound
        guard let valueEnd = tag[valueStart...].firstIndex(of: "\"") else { return "" }
        return " s=\"\(tag[valueStart..<valueEnd])\""
    }
}

private func xmlEscape(_ value: String) -> String {
    value
        .replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
}

private struct FDOTZipArchive {
    private var fileData = Data()
    private var centralDirectory = Data()
    private var entryCount: UInt16 = 0

    mutating func addFile(named name: String, data: Data) {
        let nameBytes = Data(name.utf8)
        let crc = fdotCRC32(data)
        let size = UInt32(data.count)
        let offset = UInt32(fileData.count)

        fileData.appendFDOTLE32(0x04034B50)
        fileData.appendFDOTLE16(20)
        fileData.appendFDOTLE16(0)
        fileData.appendFDOTLE16(0)
        fileData.appendFDOTLE16(0)
        fileData.appendFDOTLE16(0)
        fileData.appendFDOTLE32(crc)
        fileData.appendFDOTLE32(size)
        fileData.appendFDOTLE32(size)
        fileData.appendFDOTLE16(UInt16(nameBytes.count))
        fileData.appendFDOTLE16(0)
        fileData.append(nameBytes)
        fileData.append(data)

        centralDirectory.appendFDOTLE32(0x02014B50)
        centralDirectory.appendFDOTLE16(20)
        centralDirectory.appendFDOTLE16(20)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE32(crc)
        centralDirectory.appendFDOTLE32(size)
        centralDirectory.appendFDOTLE32(size)
        centralDirectory.appendFDOTLE16(UInt16(nameBytes.count))
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE16(0)
        centralDirectory.appendFDOTLE32(0)
        centralDirectory.appendFDOTLE32(offset)
        centralDirectory.append(nameBytes)

        entryCount += 1
    }

    func finish() -> Data {
        var out = fileData
        out.append(centralDirectory)
        out.appendFDOTLE32(0x06054B50)
        out.appendFDOTLE16(0)
        out.appendFDOTLE16(0)
        out.appendFDOTLE16(entryCount)
        out.appendFDOTLE16(entryCount)
        out.appendFDOTLE32(UInt32(centralDirectory.count))
        out.appendFDOTLE32(UInt32(fileData.count))
        out.appendFDOTLE16(0)
        return out
    }
}

private let fdotCRC32Table: [UInt32] = (0...255).map { i in
    var c = UInt32(i)
    for _ in 0..<8 {
        c = (c & 1) == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1
    }
    return c
}

private func fdotCRC32(_ data: Data) -> UInt32 {
    var crc: UInt32 = 0xFFFFFFFF
    for byte in data {
        crc = fdotCRC32Table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
    }
    return crc ^ 0xFFFFFFFF
}

private extension Data {
    mutating func appendFDOTLE16(_ value: UInt16) {
        append(UInt8(value & 0xFF))
        append(UInt8(value >> 8))
    }

    mutating func appendFDOTLE32(_ value: UInt32) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 24) & 0xFF))
    }
}
