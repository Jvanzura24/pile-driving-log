import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct SummaryView: View {
    @Binding var pile: Pile
    let onPersist: (Pile) -> Void
    let onEditFormData: () -> Void
    let onBack: () -> Void
    let onReopen: () -> Void

    @State var copied = false
    @State var shareItem: ShareItem?

    var csv: String { buildCsv(pile) }
    var totalBlows: Int { pile.feet.reduce(0) { $0 + $1.blows.count } }
    var totalDriveMs: Double {
        pile.driveSessions.reduce(0.0) { $0 + (($1.end ?? nowMs()) - $1.start) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Summary") {
                Button("‹ Piles", action: onBack)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                Button(pile.dotAgency.formTitle, action: onEditFormData)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.accent)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    titleBlock
                    if !pile.driveSessions.isEmpty { sessionsBlock }
                    blowLogBlock
                    exportBlock
                    csvPreview
                    reopenButton
                }
                .padding(.bottom, 40)
            }
            .platformScrollDismissesKeyboard()
        }
        .background(Theme.bg)
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .onAppear {
            #if DEBUG
            // Screenshot support: present the PDF share sheet automatically.
            if CommandLine.arguments.contains("-demoSharePdf") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { sharePdf() }
            }
            #endif
        }
    }

    var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(pile.structure) · Bent \(pile.bridgeBent) · Pile \(pile.pileNumber)")
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Theme.text)
            Text(pile.location)
                .font(.system(size: 13))
                .foregroundStyle(Theme.textDim)
            Text("\(pile.hammer.make) \(pile.hammer.model) · \(pile.hammer.type)")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textFaint)
                .padding(.top, 2)

            // See the matching HStack in DrivingLogView.swift: the flexible-width frame
            // has to sit on the direct child here, not inside ReadoutCard's own body, or
            // Skip's HStack won't detect these as equal-width and Android will render only
            // the first card at full width with the rest pushed off-screen.
            HStack(spacing: 10) {
                ReadoutCard(label: "Feet driven", value: "\(pile.feet.count)")
                    .frame(maxWidth: .infinity)
                ReadoutCard(label: "Total blows", value: "\(totalBlows)")
                    .frame(maxWidth: .infinity)
                ReadoutCard(label: "Final foot", value: pile.feet.last.map { fmt1($0.footMark) } ?? "—")
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 4)
    }

    var sessionsBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Driving sessions · total \(fmtDuration(totalDriveMs))")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
            VStack(spacing: 0) {
                ForEach(pile.driveSessions.indices, id: \.self) { i in
                    let s = pile.driveSessions[i]
                    HStack {
                        Text("\(fmtClock(s.start)) – \(s.end.map(fmtClock) ?? "—")")
                            .foregroundStyle(Theme.textDim)
                        Spacer()
                        Text(fmtDuration((s.end ?? nowMs()) - s.start))
                            .foregroundStyle(Theme.textFaint)
                    }
                    .font(.system(size: 12.5, design: .monospaced))
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .overlay(alignment: .top) {
                        if i > 0 { Theme.line.frame(height: 1) }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    var blowLogBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Blow log by foot")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
            Text("Soil type is optional and feeds the 700.15 pages 2-4 export — tap a cell to add it.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)

            VStack(spacing: 0) {
                HStack {
                    Text("FT").frame(maxWidth: .infinity, alignment: .leading)
                    Text("BLOWS").frame(maxWidth: .infinity)
                    Text("AVG STROKE").frame(maxWidth: .infinity)
                    Text("TIP ELEV").frame(maxWidth: .infinity)
                    Text("SOIL TYPE").frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.textFaint)
                .padding(.vertical, 8)
                .padding(.horizontal, 10)
                .background(Theme.surfaceRaised)

                if pile.feet.isEmpty {
                    Text("No feet recorded.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textFaint)
                        .frame(maxWidth: .infinity)
                        .padding(16)
                }

                ForEach(pile.feet.indices, id: \.self) { i in
                    footRow(i)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
    }

    func footRow(_ i: Int) -> some View {
        let f = pile.feet[i]
        let s = Calc.footStats(hammer: pile.hammer, foot: f)
        let elev = Calc.footElevation(pile: pile, footMark: f.footMark)
        return HStack {
            Text(fmt1(f.footMark))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(f.blows.count)")
                .foregroundStyle(Theme.accent)
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
            Text(s.avgStroke != nil ? "\(fmtStroke(s.avgStroke)) ft" : "—")
                .frame(maxWidth: .infinity)
            Text(elev.map { fmt1($0) } ?? "—")
                .foregroundStyle(Theme.textDim)
                .frame(maxWidth: .infinity)
            TextField("—", text: soilTypeBinding(i))
                .multilineTextAlignment(.trailing)
                .font(.system(size: 12.5, design: .monospaced))
                .tint(Theme.accent)
                .frame(maxWidth: .infinity)
        }
        .font(.system(size: 13.5, design: .monospaced))
        .foregroundStyle(Theme.text)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(i % 2 == 0 ? Color.white.opacity(0.015) : Color.clear)
        .overlay(alignment: .top) { Theme.line.frame(height: 1) }
    }

    func soilTypeBinding(_ i: Int) -> Binding<String> {
        Binding(
            get: { i < pile.feet.count ? pile.feet[i].soilType : "" },
            set: {
                guard i < pile.feet.count else { return }
                pile.feet[i].soilType = $0
                onPersist(pile)
            }
        )
    }

    var exportBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Export")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
                .padding(.bottom, 2)

            exportLabel("CSV")
            HStack(spacing: 8) {
                SmallActionButton(title: "Share / Save CSV…", accent: true) { shareCsv() }
                    .frame(maxWidth: .infinity)
                SmallActionButton(title: copied ? "Copied ✓" : "Copy CSV") { copyCsv() }
                    .frame(maxWidth: .infinity)
            }

            exportLabel("\(pile.dotAgency.shortName) \(pile.dotAgency.formTitle)").padding(.top, 8)
            HStack(spacing: 8) {
                SmallActionButton(title: "Share / Save PDF…", accent: true) { sharePdf() }
                    .frame(maxWidth: .infinity)
                if pile.dotAgency == .scdot || pile.dotAgency == .fdot {
                    SmallActionButton(title: "Share / Save Excel…", accent: true) { shareXlsx() }
                        .frame(maxWidth: .infinity)
                }
            }
            Text(exportHelpText)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.textFaint)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
    }

    func exportLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .platformKerning(0.5)
            .foregroundStyle(Theme.textFaint)
    }

    var exportHelpText: String {
        switch pile.dotAgency {
        case .scdot:
            return "Both generate Form 700.15's fields and blow log — PDF for printing, Excel (.xlsx) with the form on one sheet and the blow log on another. Blank fields export empty; fill in 700.15 Details first for a complete form."
        case .gdot:
            return "Generates a GDOT pile driving record PDF from the project fields and blow log. Blank fields export empty; fill in Pile Driving Record Details first for a complete form."
        case .tdot:
            return "Generates a TDOT pile driving record PDF using the GDOT-style layout with Tennessee DOT labeling. Blank fields export empty; fill in Pile Driving Record Details first for a complete form."
        case .fdot:
            return "Generates FDOT Form 700-010-60 from the official Excel workbook template. The PDF button remains available for quick printing, but Excel is the corrected FDOT form export."
        case .ncdot:
            return "Generates the NCDOT Pile Driving Data Form PDF from the North Carolina-specific details and blow log. Blank fields export empty; fill in Pile Driving Data Form Details first for a complete form."
        case .vdot:
            return "Generates the VDOT Form C-1 Pile Driving Record PDF from the Virginia-specific details and blow log. Blank fields export empty; fill in Form C-1 Details first for a complete form."
        }
    }

    var csvPreview: some View {
        ScrollView {
            Text(csv)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundStyle(Theme.textDim)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
        }
        .frame(height: 120)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }

    var reopenButton: some View {
        Button("Reopen pile to keep driving", action: onReopen)
            .buttonStyle(.plain)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Theme.textDim)
            .frame(maxWidth: .infinity)
            .padding(14)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
            .padding(.horizontal, 20)
            .padding(.top, 16)
    }

    // MARK: - Export actions

    func presentShare(url: URL, mimeType: String) {
        #if os(Android)
        AndroidShare.shareFile(url: url, mimeType: mimeType)
        #else
        shareItem = ShareItem(url: url)
        #endif
    }

    func shareCsv() {
        guard let data = csv.data(using: .utf8),
              let url = writeTempExport(data: data, filename: "\(exportBaseName(pile)).csv")
        else { return }
        presentShare(url: url, mimeType: "text/csv")
    }

    func copyCsv() {
        PlatformSupport.copyToClipboard(csv)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
    }

    func sharePdf() {
        let data: Data
        switch pile.dotAgency {
        case .scdot:
            // Fill the official fillable SCDOT form; fall back to the drawn
            // replica if the bundled blank is unavailable.
            data = FormPDFExporter.buildFormPDF(pile) ?? PDFExporter.buildFormPDF(pile)
        case .gdot:
            data = GDOTPDFExporter.buildPileDrivingRecordPDF(pile)
        case .tdot:
            data = TDOTPDFExporter.buildPileDrivingRecordPDF(pile)
        case .fdot:
            data = FDOTPDFExporter.buildPileDrivingLogPDF(pile)
        case .ncdot:
            data = NCDOTPDFExporter.buildPileDrivingDataFormPDF(pile)
        case .vdot:
            data = VDOTPDFExporter.buildPileDrivingRecordPDF(pile)
        }
        guard let url = writeTempExport(data: data, filename: "\(exportBaseName(pile))-\(pile.dotAgency.shortName.lowercased()).pdf") else { return }
        #if os(Android)
        if AndroidPdfInterstitial.showBeforeSharing(url: url) { return }
        #endif
        presentShare(url: url, mimeType: "application/pdf")
    }

    func shareXlsx() {
        let data: Data
        switch pile.dotAgency {
        case .scdot:
            data = XlsxExporter.buildFormXlsx(pile)
        case .fdot:
            guard let fdotData = FDOTXlsxExporter.buildFormXlsx(pile) else { return }
            data = fdotData
        case .gdot, .tdot, .ncdot, .vdot:
            return
        }
        guard let url = writeTempExport(data: data, filename: "\(exportBaseName(pile))-\(pile.dotAgency.shortName.lowercased()).xlsx") else { return }
        presentShare(url: url, mimeType: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    }
}
