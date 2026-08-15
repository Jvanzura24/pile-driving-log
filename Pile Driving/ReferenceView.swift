import SwiftUI

struct ReferenceGuide {
    let agency: DOTAgency
    let sourceTitle: String
    let sectionTitle: String
    let url: URL
    let topics: [(num: String, title: String, note: String)]

    init(agency: DOTAgency) {
        self.agency = agency
        switch agency {
        case .scdot:
            sourceTitle = "2025 Standard Specifications"
            sectionTitle = "Section 711 - Driven Piles"
            url = URL(string: "https://www.scdot.org/business/standard-specifications.html")!
            topics = [
                ("711.1", "Description", "Scope of driven pile work covered by SCDOT structure specifications."),
                ("711.2", "Materials", "Pile materials, fabrication requirements, splices, points, caps, and related hardware."),
                ("711.3", "Construction", "Equipment approval, driving criteria, driving records, splicing, tolerances, and damaged-pile handling."),
                ("711.4", "Measurement", "Installed pile quantity measurement for payment."),
                ("711.5", "Payment", "Pay items and basis of payment for furnishing and driving piles.")
            ]
        case .gdot:
            sourceTitle = "2021 Standard Specifications and Supplements"
            sectionTitle = "Section 520 - Piling"
            url = URL(string: "https://www.dot.ga.gov/GDOT/pages/TheSource.aspx")!
            topics = [
                ("520", "Piling", "GDOT pile construction requirements, including test piles, production piles, driving resistance, and acceptance."),
                ("855", "Steel Pile Points", "Material references commonly cited with GDOT pile point requirements."),
                ("Plans", "Driving Objective", "Plan notes and special provisions commonly define driving objectives, waiting periods, and PDA testing.")
            ]
        case .tdot:
            sourceTitle = "2026 Standard Specifications"
            sectionTitle = "Section 606 - Piling"
            url = URL(string: "https://www.tn.gov/tdot/tdot-construction-division/transportation-construction-division-resources/2026-standard-specifications.html")!
            topics = [
                ("606", "Piling", "TDOT piling requirements, including driving equipment, bearing, practical refusal, cutoff, and acceptance."),
                ("Structures", "Foundation Design", "Bridge foundation guidance and plan notes establish required bearing values and driving criteria."),
                ("Special Provisions", "Project Requirements", "Letting-specific revisions can modify the standard pile requirements.")
            ]
        case .fdot:
            sourceTitle = "Standard Specifications Library"
            sectionTitle = "Section 455 - Structures Foundations"
            url = URL(string: "https://www.fdot.gov/specifications/standard-specification-library")!
            topics = [
                ("455", "Structures Foundations", "FDOT foundation requirements for piling, equipment, driving criteria, set checks, and acceptance."),
                ("CPAM 10.1B", "Piles", "Construction administration procedure for production pile lengths and driving criteria."),
                ("700-010-60", "Pile Driving Record", "Official workbook/form fields used for FDOT pile driving documentation.")
            ]
        case .ncdot:
            sourceTitle = "2024 Standard Specifications"
            sectionTitle = "Section 450 - Piles"
            url = URL(string: "https://connect.ncdot.gov/resources/Specifications/2024StandardSpecifications")!
            topics = [
                ("450", "Piles", "NCDOT pile materials, construction methods, driving, testing, cutoff, and acceptance."),
                ("450-3", "Construction Methods", "Pile installation requirements and field procedures."),
                ("Construction Manual", "Inspection Reference", "Field guidance for pile preparation, installation, and inspection checks.")
            ]
        case .vdot:
            sourceTitle = "Road and Bridge Specifications"
            sectionTitle = "Division IV - Bridges and Structures"
            url = URL(string: "https://vdot.virginia.gov/doing-business/technical-guidance-and-support/technical-guidance-documents/road-and-bridge-specifications/")!
            topics = [
                ("403", "Bearing Piles", "VDOT bridge specification area commonly used for bearing pile construction and acceptance."),
                ("412", "Concrete Piles", "Material and repair references that may apply to prestressed concrete pile work."),
                ("Plans", "Driving Criteria", "Project plans and structure notes define nominal resistance, lengths, and field documentation requirements.")
            ]
        }
    }
}

struct ReferenceView: View {
    let agency: DOTAgency
    var store: PileStore
    let onBack: () -> Void
    let onStartWalkthrough: () -> Void

    @State var newNote = ""
    @State var editingId: String?
    @State var editingText = ""
    @State var showSpec = false

    var guide: ReferenceGuide { ReferenceGuide(agency: agency) }
    var notes: [SpecNote] { store.specNotes(for: agency) }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "\(agency.shortName) Reference") {
                Button("‹ Back", action: onBack)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                Button(action: onStartWalkthrough) {
                    // "questionmark.circle" isn't in Skip's SF Symbol -> Material icon
                    // table and fell back to a warning-triangle icon on Android.
                    Text("❓")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Replay app walkthrough")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(guide.sourceTitle.uppercased())
                        .font(.system(size: 13, weight: .heavy))
                        .platformKerning(0.5)
                        .foregroundStyle(Theme.accent)
                    Text(guide.sectionTitle)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(Theme.text)
                        .padding(.top, 2)

                    Text("The outline below is a general orientation to how this \(agency.shortName) reference is organized, in plain language. It is not the spec text itself and omits exact numeric criteria, tolerances, and requirements. Always confirm current wording in the official document and check for project-specific special provisions with the RCE.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.warn)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.hex(0x3A2A1F))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.warn))
                        .padding(.top, 14)

                    practicalRefusalSection

                    PrimaryButton(title: "Open Official \(agency.shortName) Reference ↗") {
                        showSpec = true
                    }
                    .padding(.top, 14)

                    Text("Opens the official \(agency.shortName) reference page. Requires a network connection; with no signal, this link won't load until you're back online.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textFaint)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)

                    notesSection
                    outlineSection

                    Text("Reference: \(agency.displayName), \(guide.sourceTitle), \(guide.sectionTitle). This screen is reachable from the reference button on any screen in the app.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textFaint)
                        .padding(.top, 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 40)
            }
            .platformScrollDismissesKeyboard()
        }
        .background(Theme.bg)
        .sheet(isPresented: $showSpec) {
            SafariView(url: guide.url)
                .ignoresSafeArea()
        }
    }

    // MARK: - Criteria & tolerances notes

    var practicalRefusalSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Practical Refusal")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
            Text(agency.practicalRefusalDescription)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
            Text("Driving alert default: \(agency.practicalRefusalBlowsPerFoot) blows per foot.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
        .padding(.top, 14)
    }

    var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Criteria & Tolerances")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
                .padding(.top, 24)
            Text("A quick-reference list you maintain yourself from the current \(agency.shortName) reference. Numeric criteria and project special provisions change, and this app can't verify them for you.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
                .padding(.bottom, 2)

            if notes.isEmpty {
                Text("No items yet — add one below.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textFaint)
                    .padding(.vertical, 8)
            }

            ForEach(notes) { note in
                noteCard(note)
            }

            HStack(spacing: 8) {
                ThemedTextField(placeholder: "e.g. Splice: 4 ft additional pay", text: $newNote)
                Button("Add") { addNote() }
                    .buttonStyle(.plain)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.accentText)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 16)
                    .background(Theme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(.top, 4)
        }
    }

    func noteCard(_ note: SpecNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if editingId == note.id {
                TextEditor(text: $editingText)
                    .frame(height: 70)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.text)
                    .tint(Theme.accent)
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .background(Theme.surfaceRaised)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                HStack(spacing: 8) {
                    Button("Save") { saveEdit() }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.accentText)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(Theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Button("Cancel") { editingId = nil }
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textDim)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line))
                }
                .buttonStyle(.plain)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(Theme.accent)
                    Text(note.text)
                        .font(.system(size: 13.5))
                        .foregroundStyle(Theme.text)
                    Spacer()
                    HStack(spacing: 6) {
                        Button("Edit") {
                            editingId = note.id
                            editingText = note.text
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textFaint)
                        Button("×") { deleteNote(note.id) }
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.textFaint)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
    }

    func addNote() {
        let text = newNote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        store.addSpecNote(text, for: agency)
        newNote = ""
    }

    func saveEdit() {
        let text = editingText.trimmingCharacters(in: .whitespacesAndNewlines)
        defer { editingId = nil }
        guard !text.isEmpty, let id = editingId else { return }
        store.updateSpecNote(id: id, text: text, for: agency)
    }

    func deleteNote(_ id: String) {
        store.deleteSpecNote(id: id, for: agency)
    }

    // MARK: - Section outline

    var outlineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Section outline")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
                .padding(.top, 24)
            ForEach(guide.topics, id: \.num) { t in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(t.num)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.accent)
                        Text(t.title)
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(Theme.text)
                    }
                    Text(t.note)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.textDim)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
            }
        }
    }
}
