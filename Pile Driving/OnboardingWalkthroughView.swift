import SwiftUI

private enum WalkthroughVisual {
    case newPile
    case criteria
    case driving
    case details
    case export
    case references
}

private struct WalkthroughStep {
    let symbolName: String
    let title: String
    let message: String
    let visual: WalkthroughVisual
}

struct OnboardingWalkthroughView: View {
    let onFinish: () -> Void

    @State private var stepIndex = 0

    private let steps = [
        WalkthroughStep(
            symbolName: "plus.circle.fill",
            title: "Start a pile record",
            message: "Tap New Pile, choose the DOT or state, then enter the project, structure, pile number, pile size, and starting foot mark before you begin driving.",
            visual: .newPile
        ),
        WalkthroughStep(
            symbolName: "hammer.fill",
            title: "Set driving criteria",
            message: "Enter the hammer setup and required driving criteria. The driving log uses these values for live stroke estimates, tip elevation, and refusal alerts.",
            visual: .criteria
        ),
        WalkthroughStep(
            symbolName: "number.square.fill",
            title: "Record each foot",
            message: "On the driving screen, tap once for every hammer blow. Swipe when you reach the next foot mark; the swipe advances the log but does not count as a blow. The time between your blow taps is what the app uses to calculate stroke height.",
            visual: .driving
        ),
        WalkthroughStep(
            symbolName: "doc.text.fill",
            title: "Complete agency form data",
            message: "Open Details from the driving log or summary to fill the agency-specific form fields needed for the final report.",
            visual: .details
        ),
        WalkthroughStep(
            symbolName: "square.and.arrow.up.fill",
            title: "Finish and export",
            message: "When driving is complete, finish the pile, review the summary, then export or share the available PDF and workbook reports.",
            visual: .export
        ),
        WalkthroughStep(
            symbolName: "book.fill",
            title: "Use references anytime",
            message: "Tap the book button to open the DOT reference screen, keep your own criteria notes, or replay this walkthrough from the help button.",
            visual: .references
        )
    ]

    private var currentStep: WalkthroughStep { steps[stepIndex] }
    private var isLastStep: Bool { stepIndex == steps.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Skip") { onFinish() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.textDim)
                Spacer()
                Text("Walkthrough")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text("\(stepIndex + 1)/\(steps.count)")
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.textDim)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 14)
            .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }

            ScrollView {
                VStack(spacing: 22) {
                    WalkthroughMockScreen(visual: currentStep.visual)
                        .id(stepIndex)
                        .transition(.opacity)

                    VStack(spacing: 10) {
                        Label {
                            Text(currentStep.title)
                                .font(.system(size: 24, weight: .heavy))
                                .foregroundStyle(Theme.text)
                        } icon: {
                            Image(systemName: currentStep.symbolName)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        .multilineTextAlignment(.center)

                        Text(currentStep.message)
                            .font(.system(size: 16))
                            .lineSpacing(4)
                            .foregroundStyle(Theme.textDim)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 410)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 18)
            }

            HStack(spacing: 8) {
                ForEach(steps.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == stepIndex ? Theme.accent : Theme.line)
                        .frame(width: index == stepIndex ? 26 : 8, height: 8)
                        .animation(.easeInOut(duration: 0.2), value: stepIndex)
                }
            }
            .padding(.bottom, 22)

            HStack(spacing: 12) {
                Button {
                    guard stepIndex > 0 else { return }
                    stepIndex -= 1
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(stepIndex == 0 ? Theme.textFaint : Theme.text)
                        .frame(width: 52, height: 52)
                        .background(Theme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
                }
                .buttonStyle(.plain)
                .disabled(stepIndex == 0)
                .accessibilityLabel("Previous walkthrough step")

                PrimaryButton(title: isLastStep ? "Start Using App" : "Next") {
                    if isLastStep {
                        onFinish()
                    } else {
                        stepIndex += 1
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.bg.ignoresSafeArea())
    }
}

private struct WalkthroughMockScreen: View {
    let visual: WalkthroughVisual

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Theme.bg)
            RoundedRectangle(cornerRadius: 18)
                .stroke(Theme.line, lineWidth: 1)

            VStack(spacing: 0) {
                mockHeader
                ZStack {
                    mockContent
                        .opacity(0.74)
                    calloutLayer
                }
            }
            .padding(12)

            headerCalloutLayer
        }
        .frame(maxWidth: 390)
        .frame(height: 250)
        .shadow(color: .black.opacity(0.28), radius: 14, y: 8)
    }

    @ViewBuilder private var mockHeader: some View {
        if visual == .newPile || visual == .references {
            EmptyView()
        } else {
            HStack {
                Text(leftHeaderText)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textDim)
                    .frame(width: 58, alignment: .leading)
                Spacer()
                Text(headerTitle)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(rightHeaderText)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(rightHeaderText.isEmpty ? Theme.textDim : Theme.accent)
                    .frame(width: 58, alignment: .trailing)
            }
            .padding(.bottom, 9)
            .overlay(alignment: .bottom) { Theme.line.frame(height: 1).offset(y: 4) }
        }
    }

    private var headerTitle: String {
        switch visual {
        case .newPile, .references:
            return "Pile Driving"
        case .criteria:
            return "New Pile"
        case .driving:
            return "Bridge 42 · Bent 3"
        case .details, .export:
            return "Summary"
        }
    }

    private var leftHeaderText: String {
        switch visual {
        case .newPile, .references:
            return "FIELD LOG"
        case .criteria:
            return "Cancel"
        case .driving, .details, .export:
            return "‹ Piles"
        }
    }

    private var rightHeaderText: String {
        switch visual {
        case .criteria, .newPile, .references:
            return ""
        case .driving:
            return "Edit"
        case .details, .export:
            return "700.15"
        }
    }

    @ViewBuilder private var mockContent: some View {
        switch visual {
        case .newPile:
            VStack(alignment: .leading, spacing: 9) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("FIELD LOG")
                        .font(.system(size: 8, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(Theme.accent)
                    Text("Pile Driving")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(Theme.text)
                }
                mockButton("+  New Pile", filled: true)
                mockPileCard()
                Spacer()
                Text("Saved on this device")
                    .font(.system(size: 8))
                    .foregroundStyle(Theme.textFaint)
                    .frame(maxWidth: .infinity)
            }
        case .criteria:
            VStack(alignment: .leading, spacing: 7) {
                mockSectionTitle("Project")
                mockField(label: "DOT / STATE", value: "SCDOT")
                HStack(spacing: 7) {
                    mockField(label: "BRIDGE BENT", value: "3")
                    mockField(label: "PILE NUMBER", value: "P-7")
                }
                mockSectionTitle("Driving Criteria & Refusal")
                Text("The driving screen flashes red when either of these is reached.")
                    .font(.system(size: 8))
                    .foregroundStyle(Theme.textFaint)
                HStack(spacing: 6) {
                    mockSegment("None", active: false)
                    mockSegment("Blows/ft", active: true)
                    mockSegment("Tip elevation", active: false)
                }
                mockField(label: "PRACTICAL REFUSAL", value: "60")
                Spacer()
            }
        case .driving:
            VStack(spacing: 6) {
                Text("700.15 Details")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                    .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
                HStack(spacing: 8) {
                    depthGauge
                    VStack(spacing: 7) {
                        HStack {
                            miniReadoutLarge(label: "FOOT MARK", value: "12.0", accent: true)
                            Spacer()
                            miniReadoutLarge(label: "BLOWS", value: "8", accent: false)
                        }
                        HStack(spacing: 6) {
                            mockReadout("Last stroke", "3.1 ft")
                            mockReadout("Blow rate", "72 bpm")
                            mockReadout("Avg stroke", "3.0 ft")
                        }
                        VStack(spacing: 3) {
                            Text("TAP FOR BLOW")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(Theme.text)
                            Text("swipe ↑ next foot · swipe ↓ undo foot")
                                .font(.system(size: 8))
                                .foregroundStyle(Theme.textFaint)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 62)
                        .background(Theme.surfaceRaised)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                        HStack(spacing: 6) {
                            mockButton("Undo blow", filled: false)
                            mockButton("Next foot ▸", filled: true)
                        }
                    }
                }
            }
        case .details:
            VStack(alignment: .leading, spacing: 8) {
                Text("Bridge 42 · Bent 3 · Pile P-7")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Theme.text)
                Text("SR-9 over Cedar Creek")
                    .font(.system(size: 9))
                    .foregroundStyle(Theme.textDim)
                HStack(spacing: 6) {
                    mockReadout("Feet driven", "12")
                    mockReadout("Total blows", "124")
                    mockReadout("Final foot", "12.0")
                }
                mockSectionTitle("Blow log by foot")
                mockBlowTable()
                Spacer()
            }
        case .export:
            VStack(alignment: .leading, spacing: 8) {
                Text("Export")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textDim)
                mockSectionTitle("CSV")
                HStack(spacing: 7) {
                    mockButton("Share / Save CSV...", filled: true)
                    mockButton("Copy CSV", filled: false)
                }
                mockSectionTitle("SCDOT 700.15")
                HStack(spacing: 8) {
                    mockButton("Share / Save PDF...", filled: true)
                    mockButton("Share / Save Excel...", filled: true)
                }
                Text("Fill in 700.15 Details first for a complete form.")
                    .font(.system(size: 8.5))
                    .foregroundStyle(Theme.textFaint)
                mockCsvPreview
                Spacer()
            }
        case .references:
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 9) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("FIELD LOG")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Theme.accent)
                        Text("Pile Driving")
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundStyle(Theme.text)
                    }
                    mockButton("+  New Pile", filled: true)
                    mockPileCard()
                    Spacer()
                }
                Text("📖")
                    .font(.system(size: 18))
                    .frame(width: 42, height: 42)
                    .background(Theme.surfaceRaised)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Theme.accent))
                    .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
                    .padding(.trailing, 4)
                    .padding(.bottom, 4)
            }
        }
    }

    @ViewBuilder private var calloutLayer: some View {
        switch visual {
        case .newPile:
            VStack {
                callout(label: "Tap New Pile", arrow: "arrow.up", arrowPosition: .top)
                    .padding(.top, 72)
                Spacer()
            }
        case .criteria:
            VStack(alignment: .leading) {
                Spacer().frame(height: 106)
                callout(label: "Set criteria", arrow: "arrow.down.left")
                    .padding(.leading, 116)
                Spacer()
            }
        case .driving:
            VStack(spacing: 10) {
                callout(label: "Tap every blow", arrow: "arrow.down")
                Spacer()
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up")
                    Text("Swipe for foot mark")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.accentText)
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(Theme.accent)
                .clipShape(Capsule())
                .padding(.bottom, 12)
            }
            .padding(.top, 42)
        case .details:
            EmptyView()
        case .export:
            EmptyView()
        case .references:
            VStack(alignment: .trailing) {
                Spacer()
                callout(label: "Tap book", arrow: "arrow.down.right", arrowPosition: .trailing)
                    .offset(x: 54)
                    .padding(.bottom, 18)
            }
        }
    }

    @ViewBuilder private var headerCalloutLayer: some View {
        if visual == .details {
            VStack(alignment: .trailing) {
                HStack {
                    Spacer()
                    callout(label: "Tap Details", arrow: "arrow.up.right", arrowPosition: .top)
                        .padding(.trailing, 18)
                }
                .padding(.top, 34)
                Spacer()
            }
            .padding(12)
        }
    }

    private enum CalloutArrowPosition {
        case top
        case bottom
        case trailing
    }

    private func callout(
        label: String,
        arrow: String,
        arrowPosition: CalloutArrowPosition = .bottom
    ) -> some View {
        Group {
            switch arrowPosition {
            case .top:
                VStack(spacing: 5) {
                    calloutArrow(arrow)
                    calloutLabel(label)
                }
            case .bottom:
                VStack(spacing: 5) {
                    calloutLabel(label)
                    calloutArrow(arrow)
                }
            case .trailing:
                HStack(spacing: 6) {
                    calloutLabel(label)
                    calloutArrow(arrow)
                }
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
    }

    private func calloutLabel(_ label: String) -> some View {
        Text(label)
            .font(.system(size: 13, weight: .heavy))
            .foregroundStyle(Theme.accentText)
            .padding(.vertical, 7)
            .padding(.horizontal, 11)
            .background(Theme.accent)
            .clipShape(Capsule())
    }

    private func calloutArrow(_ arrow: String) -> some View {
        Image(systemName: arrow)
            .font(.system(size: 22, weight: .heavy))
            .foregroundStyle(Theme.accent)
    }

    private func mockSectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .heavy))
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func mockField(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 7.5, weight: .bold))
                .foregroundStyle(Theme.textFaint)
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 7)
                .padding(.horizontal, 8)
                .background(Theme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line))
        }
    }

    private func mockButton(_ title: String, filled: Bool) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(filled ? Theme.accentText : Theme.text)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(filled ? Theme.accent : Theme.surfaceRaised)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(filled ? Theme.accent : Theme.line))
    }

    private func mockSegment(_ title: String, active: Bool) -> some View {
        Text(title)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(active ? Theme.accent : Theme.textDim)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(active ? Theme.accent.opacity(0.12) : Theme.surfaceRaised)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? Theme.accent : Theme.line))
    }

    private func mockReadout(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(Theme.textFaint)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundStyle(Theme.text)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(Theme.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func miniReadoutLarge(label: String, value: String, accent: Bool) -> some View {
        VStack(alignment: accent ? .leading : .trailing, spacing: 0) {
            Text(label)
                .font(.system(size: 7.5, weight: .bold))
                .foregroundStyle(Theme.textFaint)
            Text(value)
                .font(.system(size: 23, weight: .bold, design: .monospaced))
                .foregroundStyle(accent ? Theme.accent : Theme.text)
        }
    }

    private var depthGauge: some View {
        VStack(spacing: 4) {
            ForEach(0..<8, id: \.self) { index in
                HStack(spacing: 3) {
                    Text("\(12 - index)")
                        .font(.system(size: 7, design: .monospaced))
                        .foregroundStyle(Theme.textFaint)
                        .frame(width: 12, alignment: .trailing)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(index < 5 ? Theme.accent.opacity(0.65) : Theme.line)
                        .frame(width: CGFloat(10 + min(index, 5) * 4), height: 6)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(width: 48, height: 170, alignment: .top)
        .padding(6)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
    }

    private func mockPileCard() -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bridge 42 · Bent 3")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.text)
                    Text("Pile P-7")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.textDim)
                    Text("SR-9 over Cedar Creek")
                        .font(.system(size: 8))
                        .foregroundStyle(Theme.textFaint)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("IN PROGRESS")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(Theme.accent)
                        .padding(.vertical, 2)
                        .padding(.horizontal, 5)
                        .background(Theme.accent.opacity(0.15))
                        .clipShape(Capsule())
                    Text("12 ft logged")
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundStyle(Theme.textDim)
                }
            }
        }
        .padding(10)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
    }

    private func mockBlowTable() -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("FT")
                Spacer()
                Text("BLOWS")
                Spacer()
                Text("AVG STROKE")
            }
            .font(.system(size: 7.5, weight: .bold))
            .foregroundStyle(Theme.textFaint)
            .padding(7)
            .background(Theme.surfaceRaised)
            ForEach([("10.0", "11", "3.0 ft"), ("11.0", "9", "3.1 ft")], id: \.0) { row in
                HStack {
                    Text(row.0)
                    Spacer()
                    Text(row.1).foregroundStyle(Theme.accent).fontWeight(.bold)
                    Spacer()
                    Text(row.2)
                }
                .font(.system(size: 8.5, design: .monospaced))
                .foregroundStyle(Theme.text)
                .padding(.vertical, 6)
                .padding(.horizontal, 7)
                .overlay(alignment: .top) { Theme.line.frame(height: 1) }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Theme.line))
    }

    private var mockCsvPreview: some View {
        Text("foot,blows,avg stroke,tip elev\n10,11,3.0,42.5\n11,9,3.1,41.5")
            .font(.system(size: 7.5, design: .monospaced))
            .foregroundStyle(Theme.textDim)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line))
    }
}

#Preview {
    OnboardingWalkthroughView(onFinish: {})
        .preferredColorScheme(.dark)
}
