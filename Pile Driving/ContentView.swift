import SwiftUI

/* ---------------------------------------------------------------
   PILE DRIVING LOG
   A field tool for recording pile driving blow counts by depth,
   with hammer-stroke estimation from blow-rate timing.
   Data is saved locally on this device.
------------------------------------------------------------------*/

enum Screen: Equatable {
    case list, setup, log, formData, summary, reference
    #if DEBUG
    case pdfPreview   // screenshot support only — see jumpToDemoScreen()
    #endif
}

struct ContentView: View {
    @StateObject private var store = PileStore()
    @AppStorage("hasSeenOnboardingWalkthrough") private var hasSeenOnboardingWalkthrough = false
    @State private var screen: Screen = .list
    @State private var preReferenceScreen: Screen = .list
    @State private var pile: Pile?
    @State private var errorMessage = ""
    @State private var showOnboardingWalkthrough = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Theme.bg.ignoresSafeArea()
            content
            if screen != .reference {
                referenceButton
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accent)
        .sheet(isPresented: $showOnboardingWalkthrough) {
            OnboardingWalkthroughView {
                hasSeenOnboardingWalkthrough = true
                showOnboardingWalkthrough = false
            }
            .interactiveDismissDisabled()
        }
        .onAppear {
            #if DEBUG
            jumpToDemoScreen()
            if CommandLine.arguments.contains("-demoScreen") { return }
            #endif
            if !hasSeenOnboardingWalkthrough {
                showOnboardingWalkthrough = true
            }
        }
    }

    #if DEBUG
    /// Screenshot support: "-demoScreen driving|summary|formData|reference"
    /// jumps straight to that screen using the seeded demo piles.
    private func jumpToDemoScreen() {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-demoScreen"), i + 1 < args.count else { return }
        let target = args[i + 1]
        let pileId = target == "driving" ? "demo-a" : "demo-b"
        if let p = store.loadPile(id: pileId) { pile = p }
        switch target {
        case "driving": screen = .log
        case "summary": screen = .summary
        case "formData": screen = .formData
        case "reference": screen = .reference
        case "pdf": screen = .pdfPreview
        default: break
        }
    }
    #endif

    @ViewBuilder private var content: some View {
        switch screen {
        case .list:
            PileListView(store: store, error: errorMessage, onOpen: openPile) {
                pile = Pile()
                errorMessage = ""
                screen = .setup
            }

        case .setup:
            if let p = pile {
                PileSetupView(
                    pile: p,
                    onCancel: {
                        screen = (p.feet.isEmpty && p.current.blows.isEmpty) ? .list : .log
                    },
                    onAgencyChange: { agency in
                        pile?.agency = agency
                    },
                    onSave: { saved in
                        var s = saved
                        if s.current.startTime == nil && s.feet.isEmpty {
                            s.current.footMark = s.startingFootMark
                        }
                        pile = s
                        store.save(s)
                        screen = .log
                    }
                )
            }

        case .log:
            if pile != nil {
                DrivingLogView(
                    pile: pileBinding,
                    onPersist: { store.save($0) },
                    onEditSetup: { screen = .setup },
                    onEditFormData: { screen = .formData },
                    onFinish: {
                        guard var f = pile else { return }
                        // Close any running drive session so finishing the
                        // pile also records the stop time.
                        if let lastIdx = f.driveSessions.indices.last, f.driveSessions[lastIdx].end == nil {
                            let now = nowMs()
                            f.driveSessions[lastIdx].end = now
                            f.formData.stopTime = toTimeInputValue(now)
                        }
                        f.finished = true
                        pile = f
                        store.save(f)
                        screen = .summary
                    },
                    onBack: { screen = .list }
                )
            }

        case .formData:
            if let p = pile {
                FormDataView(
                    pile: p,
                    onCancel: { screen = p.finished ? .summary : .log },
                    onSave: { saved in
                        pile = saved
                        store.save(saved)
                        screen = saved.finished ? .summary : .log
                    }
                )
            }

        case .summary:
            if pile != nil {
                SummaryView(
                    pile: pileBinding,
                    onPersist: { store.save($0) },
                    onEditFormData: { screen = .formData },
                    onBack: { screen = .list },
                    onReopen: {
                        guard var f = pile else { return }
                        f.finished = false
                        pile = f
                        store.save(f)
                        screen = .log
                    }
                )
            }

        case .reference:
            ReferenceView(
                agency: pile?.dotAgency ?? .scdot,
                store: store,
                onBack: { screen = preReferenceScreen },
                onStartWalkthrough: { showOnboardingWalkthrough = true }
            )

        #if DEBUG
        case .pdfPreview:
            if let p = pile {
                DemoPDFScreen(pile: p, onBack: { screen = .summary })
            }
        #endif
        }
    }

    private var pileBinding: Binding<Pile> {
        Binding(
            get: { pile ?? Pile() },
            set: { pile = $0 }
        )
    }

    private func openPile(_ id: String) {
        errorMessage = ""
        guard let p = store.loadPile(id: id) else {
            errorMessage = "Couldn't load that pile record."
            return
        }
        pile = p
        screen = p.finished ? .summary : .log
    }

    private var referenceButton: some View {
        Button {
            preReferenceScreen = screen
            screen = .reference
        } label: {
            Text("📖")
                .font(.system(size: 20))
                .frame(width: 48, height: 48)
                .background(Theme.surfaceRaised)
                .clipShape(Circle())
                .overlay(Circle().stroke(Theme.accent))
                .shadow(color: .black.opacity(0.4), radius: 7, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\((pile?.dotAgency ?? .scdot).shortName) reference")
        .padding(.trailing, 18)
        .padding(.bottom, 84)
    }
}

#Preview {
    ContentView()
}
