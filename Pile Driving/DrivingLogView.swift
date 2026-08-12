import SwiftUI

struct DrivingLogView: View {
    @Binding var pile: Pile
    let onPersist: (Pile) -> Void
    let onEditSetup: () -> Void
    let onEditFormData: () -> Void
    let onFinish: () -> Void
    let onBack: () -> Void

    @State private var flash = false
    @State private var pulse = false
    @State private var showSessions = false
    @State private var dragStart: Date?

    // MARK: - Derived values

    private var blows: [Blow] { pile.current.blows }

    private var activeSession: DriveSession? {
        if let last = pile.driveSessions.last, last.end == nil { return last }
        return nil
    }

    private var lastStrokeAndBpm: (strokeFt: Double?, bpm: Double?) {
        guard blows.count >= 2 else { return (nil, nil) }
        let interval = (blows[blows.count - 1].t - blows[blows.count - 2].t) / 1000
        let r = Calc.computeStroke(hammer: pile.hammer, intervalSec: interval)
        return (r.strokeFt, r.bpm)
    }

    private var avgStrokeCur: Double? {
        Calc.avgStroke(hammer: pile.hammer, blows: blows)
    }

    private var hasTemplateElev: Bool {
        !pile.formData.templateElevNA && Double(pile.formData.templateElev) != nil
    }

    private var currentElevation: Double? {
        guard hasTemplateElev, let t = Double(pile.formData.templateElev) else { return nil }
        return t - pile.current.footMark
    }

    private var matchedCriteriaRow: (blows: Double, strokeFt: Double)? {
        guard pile.criteria.type == .blowsPerFoot else { return nil }
        return Calc.matchCriteriaRow(table: pile.criteria.blowsPerFootTable, avgStroke: avgStrokeCur)
    }

    private var scaledCriteriaBlows: Double? {
        Calc.scaleBlowsToIncrement(matchedCriteriaRow?.blows, depthIncrement: pile.depthIncrement)
    }

    private var targetElev: Double? {
        guard pile.criteria.type == .tipElevation else { return nil }
        return Double(pile.criteria.tipElevationFt)
    }

    private var scaledRefusalBlows: Double? {
        Calc.scaleBlowsToIncrement(Double(pile.criteria.practicalRefusalBlowsPerFoot), depthIncrement: pile.depthIncrement)
    }

    private var refusalMet: Bool {
        if let r = scaledRefusalBlows { return Double(blows.count) >= r }
        return false
    }

    private var criteriaMet: Bool {
        guard !refusalMet else { return false }
        if let c = scaledCriteriaBlows, Double(blows.count) >= c { return true }
        if let t = targetElev, let e = currentElevation, e <= t { return true }
        return false
    }

    private var alertActive: Bool { refusalMet || criteriaMet }

    private var maxBlowsSeen: Int {
        max(4, pile.feet.map { $0.blows.count }.max() ?? 0, blows.count)
    }

    private var incLabel: String { incrementLabel(pile.depthIncrement) }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            header
            detailsBar
            sessionBar
            if !pile.driveSessions.isEmpty { sessionList }
            if alertActive { alertBanner } else { criteriaHint }

            HStack(spacing: 0) {
                DepthGauge(
                    feet: pile.feet,
                    currentFootMark: pile.current.footMark,
                    currentBlowCount: blows.count,
                    maxBlows: maxBlowsSeen
                )
                VStack(spacing: 0) {
                    readout
                    tapZone
                    HStack(spacing: 8) {
                        SmallActionButton(title: "Undo blow", disabled: blows.isEmpty) { undoBlow() }
                        SmallActionButton(title: "Next foot ▸", accent: true, disabled: blows.isEmpty) { nextFoot() }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
                    footer
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
        .background(Theme.bg)
        .onAppear { startPulse() }
    }

    private var header: some View {
        HStack {
            Button("‹ Piles", action: onBack)
                .font(.system(size: 15))
                .foregroundStyle(Theme.textDim)
                .frame(minWidth: 54, alignment: .leading)
            Spacer()
            VStack(spacing: 1) {
                Text("\(pile.structure.isEmpty ? "—" : pile.structure) · Bent \(pile.bridgeBent.isEmpty ? "—" : pile.bridgeBent)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text("Pile \(pile.pileNumber.isEmpty ? "—" : pile.pileNumber)")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textDim)
            }
            Spacer()
            Button("Edit", action: onEditSetup)
                .font(.system(size: 15))
                .foregroundStyle(Theme.textDim)
                .frame(minWidth: 54, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }

    private var detailsBar: some View {
        Button("\(pile.dotAgency.formTitle) Details", action: onEditFormData)
            .font(.system(size: 12.5, weight: .bold))
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }

    private var sessionBar: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(activeSession != nil ? Theme.alertRed : Theme.textFaint)
                        .frame(width: 8, height: 8)
                        .opacity(activeSession != nil && pulse ? 0.35 : 1)
                    Text(sessionStatusText)
                        .font(.system(size: 12.5, design: .monospaced))
                        .foregroundStyle(activeSession != nil ? Theme.text : Theme.textFaint)
                }
                Spacer()
                Button {
                    toggleDriveSession()
                } label: {
                    Text(activeSession != nil ? "STOP" : "START")
                        .font(.system(size: 13, weight: .heavy))
                        .kerning(0.5)
                        .foregroundStyle(.white)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .background(activeSession != nil ? Theme.alertDark : Theme.good)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
        }
    }

    private var sessionStatusText: String {
        if let active = activeSession {
            return "Driving · \(fmtDuration(nowMs() - active.start))"
        }
        if !pile.driveSessions.isEmpty {
            let n = pile.driveSessions.count
            return "Stopped · \(n) session\(n > 1 ? "s" : "") logged"
        }
        return "Not started"
    }

    private var sessionList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { showSessions.toggle() }
            } label: {
                Text("\(showSessions ? "Hide" : "View") \(pile.driveSessions.count) session\(pile.driveSessions.count > 1 ? "s" : "")")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.textFaint)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)

            if showSessions {
                VStack(spacing: 0) {
                    ForEach(pile.driveSessions.indices, id: \.self) { i in
                        let s = pile.driveSessions[i]
                        HStack {
                            Text("\(fmtClock(s.start)) – \(s.end.map(fmtClock) ?? "now")")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(Theme.textDim)
                            Text("(\(fmtDuration((s.end ?? nowMs()) - s.start)))")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(Theme.textFaint)
                            Spacer()
                            Button {
                                pile.driveSessions.remove(at: i)
                                save()
                            } label: {
                                Text("×").font(.system(size: 16)).foregroundStyle(Theme.textFaint).padding(.horizontal, 4)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }

    private var alertBanner: some View {
        Text(alertText)
            .font(.system(size: 14, weight: .heavy))
            .kerning(0.5)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(pulse ? Theme.alertDarker : Theme.alertDark)
    }

    private var alertText: String {
        if refusalMet {
            return "⚠ PRACTICAL REFUSAL — \(fmtBlowsThreshold(scaledRefusalBlows)) blows in \(incLabel)"
        }
        if pile.criteria.type == .tipElevation {
            return "⚠ DRIVING CRITERIA — tip elevation \(fmt3(targetElev)) ft reached"
        }
        return "⚠ DRIVING CRITERIA — \(fmtBlowsThreshold(scaledCriteriaBlows)) blows in \(incLabel)"
    }

    @ViewBuilder private var criteriaHint: some View {
        let showsCriteria = pile.criteria.type == .blowsPerFoot || pile.criteria.type == .tipElevation
        if showsCriteria || scaledRefusalBlows != nil {
            VStack(spacing: 2) {
                if pile.criteria.type == .blowsPerFoot {
                    Text(matchedCriteriaRow != nil
                         ? "Target: \(fmtBlowsThreshold(scaledCriteriaBlows)) blows in \(incLabel) @ \(fmt1(matchedCriteriaRow?.strokeFt))' stroke (current row)"
                         : "No criteria row matched yet — driving below the lowest listed stroke")
                }
                if pile.criteria.type == .tipElevation {
                    Text(targetElev != nil
                         ? "Target: tip elevation \(fmt3(targetElev)) ft"
                         : "No target tip elevation set")
                }
                if let r = scaledRefusalBlows {
                    Text("Refusal: \(fmtBlowsThreshold(r)) blows in \(incLabel)")
                }
            }
            .font(.system(size: 11.5))
            .foregroundStyle(Theme.textFaint)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Readout

    private var readout: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("FOOT MARK")
                        .font(.system(size: 11, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(Theme.textFaint)
                    Text(fmt1(pile.current.footMark))
                        .font(.system(size: 34, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.accent)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("BLOWS")
                        .font(.system(size: 11, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(Theme.textFaint)
                    Text("\(blows.count)")
                        .font(.system(size: 34, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.text)
                }
            }

            HStack(spacing: 10) {
                ReadoutCard(label: "Last stroke", value: lastStrokeAndBpm.strokeFt.map { "\(fmt1($0)) ft" } ?? "—")
                ReadoutCard(label: "Blow rate", value: lastStrokeAndBpm.bpm.map { "\(fmt0($0)) bpm" } ?? "—")
                ReadoutCard(label: "Avg stroke", value: avgStrokeCur != nil ? "\(fmtStroke(avgStrokeCur)) ft" : "—")
            }
            .padding(.top, 14)

            VStack(alignment: .leading, spacing: 6) {
                Text("DEPTH INCREMENT")
                    .font(.system(size: 10, weight: .bold))
                    .kerning(0.5)
                    .foregroundStyle(Theme.textFaint)
                HStack(spacing: 8) {
                    ForEach(incrementPresets, id: \.label) { opt in
                        let active = abs(pile.depthIncrement - opt.value) < 0.001
                        Button {
                            pile.depthIncrement = opt.value
                            save()
                        } label: {
                            Text(opt.label)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(active ? Theme.accent : Theme.textDim)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(active ? Theme.accent.opacity(0.12) : Theme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? Theme.accent : Theme.line))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.top, 12)

            HStack(alignment: .bottom, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("TEMPLATE ELEV (FT)")
                        .font(.system(size: 10, weight: .bold))
                        .kerning(0.5)
                        .foregroundStyle(Theme.textFaint)
                    TextField("e.g. 42.50", text: templateElevBinding)
                        .keyboardType(.numbersAndPunctuation)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.text)
                        .tint(Theme.accent)
                        .padding(.vertical, 9)
                        .padding(.horizontal, 10)
                        .background(Theme.surfaceRaised)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                }
                if hasTemplateElev {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("TIP ELEVATION")
                            .font(.system(size: 10, weight: .bold))
                            .kerning(0.5)
                            .foregroundStyle(Theme.textFaint)
                        Text("\(fmt3(currentElevation)) ft")
                            .font(.system(size: 17, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.good)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 10)
                            .background(Theme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                    }
                }
            }
            .padding(.top, 12)
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 8)
    }

    private var templateElevBinding: Binding<String> {
        Binding(
            get: { pile.formData.templateElevNA ? "" : pile.formData.templateElev },
            set: {
                pile.formData.templateElev = $0
                pile.formData.templateElevNA = false
                save()
            }
        )
    }

    // MARK: - Tap zone

    private var tapZone: some View {
        VStack(spacing: 6) {
            Text(alertActive ? (refusalMet ? "PRACTICAL REFUSAL" : "CRITERIA REACHED") : "TAP FOR BLOW")
                .font(.system(size: 15, weight: .heavy))
                .kerning(1)
                .foregroundStyle(Theme.text)
            Text("swipe ↑ next foot · swipe ↓ undo foot")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.textFaint)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(minHeight: 140)
        .background(flash ? Theme.accent : Theme.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(alertActive ? Theme.alertRed.opacity(pulse ? 0.35 : 1) : Theme.line,
                        lineWidth: alertActive ? 2 : 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if dragStart == nil { dragStart = Date() }
                }
                .onEnded { value in
                    let dt = Date().timeIntervalSince(dragStart ?? Date())
                    dragStart = nil
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dy) > 55 && abs(dy) > abs(dx) * 1.4 {
                        if dy < 0 { nextFoot() } else { undoFoot() }
                    } else if dt < 0.5 && abs(dx) < 25 && abs(dy) < 25 {
                        registerBlow()
                    }
                }
        )
    }

    private var footer: some View {
        HStack {
            Text("\(pile.feet.count) ft recorded")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
            Spacer()
            Button("Finish pile", action: finishPile)
                .buttonStyle(.plain)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.good)
                .padding(.vertical, 8)
                .padding(.horizontal, 14)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .overlay(alignment: .top) { Theme.line.frame(height: 1) }
    }

    // MARK: - Actions

    private func save() { onPersist(pile) }

    private func startPulse() {
        pulse = false
        withAnimation(.easeInOut(duration: 0.425).repeatForever(autoreverses: true)) {
            pulse = true
        }
    }

    private func registerBlow() {
        startDriveSessionIfNeeded()
        if pile.current.startTime == nil { pile.current.startTime = nowMs() }
        pile.current.blows.append(Blow(t: nowMs()))
        save()
        flash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
            withAnimation(.easeOut(duration: 0.26)) { flash = false }
        }
    }

    private func undoBlow() {
        guard !pile.current.blows.isEmpty else { return }
        pile.current.blows.removeLast()
        if pile.current.blows.isEmpty { pile.current.startTime = nil }
        save()
    }

    private func nextFoot() {
        guard !pile.current.blows.isEmpty else { return }
        pile.feet.append(FootRecord(
            footMark: pile.current.footMark,
            blows: pile.current.blows,
            startTime: pile.current.startTime,
            endTime: nowMs(),
            soilType: ""
        ))
        let inc = pile.depthIncrement != 0 ? pile.depthIncrement : 1
        pile.current = CurrentFoot(footMark: pile.current.footMark + inc, blows: [], startTime: nil)
        save()
    }

    private func undoFoot() {
        guard let last = pile.feet.popLast() else { return }
        pile.current = CurrentFoot(footMark: last.footMark, blows: last.blows, startTime: last.startTime)
        save()
    }

    /// Finishing the pile also stops a still-running drive session so the
    /// stop time is recorded automatically.
    private func finishPile() {
        if let lastIdx = pile.driveSessions.indices.last, pile.driveSessions[lastIdx].end == nil {
            let now = nowMs()
            pile.driveSessions[lastIdx].end = now
            pile.formData.stopTime = toTimeInputValue(now)
            save()
        }
        onFinish()
    }

    /// Auto-start the drive timer on the first blow if it isn't already
    /// running, mirroring the manual Start button (also resumes after a pause).
    private func startDriveSessionIfNeeded() {
        guard activeSession == nil else { return }
        let now = nowMs()
        pile.driveSessions.append(DriveSession(start: now, end: nil))
        if pile.formData.startTime.isEmpty {
            pile.formData.startTime = toTimeInputValue(now)
        }
    }

    private func toggleDriveSession() {
        let now = nowMs()
        if let lastIdx = pile.driveSessions.indices.last, pile.driveSessions[lastIdx].end == nil {
            pile.driveSessions[lastIdx].end = now
            pile.formData.stopTime = toTimeInputValue(now)
        } else {
            pile.driveSessions.append(DriveSession(start: now, end: nil))
            if pile.formData.startTime.isEmpty {
                pile.formData.startTime = toTimeInputValue(now)
            }
        }
        save()
    }
}

// MARK: - Depth gauge

/// Signature element: a vertical strip chart like a real pile driving log,
/// each foot rendered as a tick shaded by blow-count density.
struct DepthGauge: View {
    let feet: [FootRecord]
    let currentFootMark: Double
    let currentBlowCount: Int
    let maxBlows: Int

    private func shade(_ count: Int) -> Color {
        let t = min(1.0, Double(count) / Double(max(1, maxBlows)))
        // interpolate from surface color to accent
        let r = (0x23 + (0xFF - 0x23) * t) / 255
        let g = (0x2A + (0x7A - 0x2A) * t) / 255
        let b = (0x31 + (0x1A - 0x31) * t) / 255
        return Color(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("FT")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Theme.textFaint)
                .padding(.top, 10)
                .padding(.bottom, 4)
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(feet.indices, id: \.self) { i in
                            gaugeRow(footMark: feet[i].footMark, count: feet[i].blows.count, live: false)
                        }
                        gaugeRow(footMark: currentFootMark, count: currentBlowCount, live: true)
                            .id("live")
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 6)
                }
                .onAppear { proxy.scrollTo("live", anchor: .bottom) }
                .onChange(of: feet.count) { proxy.scrollTo("live", anchor: .bottom) }
                .onChange(of: currentBlowCount) { proxy.scrollTo("live", anchor: .bottom) }
            }
        }
        .frame(width: 56)
        .overlay(alignment: .trailing) { Theme.line.frame(width: 1) }
    }

    private func gaugeRow(footMark: Double, count: Int, live: Bool) -> some View {
        HStack(spacing: 4) {
            Text(fmt0(footMark))
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(Theme.textFaint)
                .frame(width: 18, alignment: .trailing)
            RoundedRectangle(cornerRadius: 3)
                .fill(shade(count))
                .frame(height: live ? 14 : 10)
                .overlay(
                    live ? RoundedRectangle(cornerRadius: 3).stroke(Theme.accent, lineWidth: 1) : nil
                )
        }
        .padding(.vertical, 3)
        .opacity(live ? 1 : 0.85)
    }
}
