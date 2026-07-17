import SwiftUI

private let scdotSpecURL = URL(string: "https://www.scdot.org/content/dam/scdot-legacy/business/pdf/2025_SCDOT_Standard_Specifications.pdf")!

/// General orientation to how Section 711 (Driven Piles) of the SCDOT 2025
/// Standard Specifications is organized — topic labels only, in plain
/// language, NOT the regulatory text itself. Numeric criteria, tolerances,
/// and exact requirements are intentionally omitted here; always confirm the
/// current wording in the official specification or with the RCE.
private let section711Topics: [(num: String, title: String, note: String)] = [
    ("711.1", "Description",
     "Scope of the section — furnishing and driving piles of the types covered (steel, precast/prestressed concrete, timber, etc.)."),
    ("711.2", "Materials",
     "Material and fabrication requirements by pile type, along with associated hardware (splices, points, caps)."),
    ("711.3", "Construction",
     "Equipment approval, pile driving equipment data submittals, preparation for driving, driving criteria and pile driving records, splicing, tolerances for location/alignment, handling defective or damaged piles, and related field procedures."),
    ("711.4", "Measurement",
     "How installed pile quantities are measured for payment, typically broken out by pile type/size."),
    ("711.5", "Payment",
     "Pay items and basis of payment for furnishing and driving piles, again typically broken out by pile type/size."),
]

struct ReferenceView: View {
    @ObservedObject var store: PileStore
    let onBack: () -> Void

    @State private var newNote = ""
    @State private var editingId: String?
    @State private var editingText = ""
    @State private var showSpec = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "SCDOT §711 Reference") {
                Button("‹ Back", action: onBack)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                EmptyView()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("2025 STANDARD SPECIFICATIONS")
                        .font(.system(size: 13, weight: .heavy))
                        .kerning(0.5)
                        .foregroundStyle(Theme.accent)
                    Text("Section 711 — Driven Piles")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(Theme.text)
                        .padding(.top, 2)

                    Text("The outline below is a general orientation to how Section 711 is organized, in plain language — it is not the spec text itself and omits exact numeric criteria, tolerances, and requirements. Always confirm current wording in the official document and check for project-specific special provisions with the RCE.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.warn)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: 0x3A2A1F))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.warn))
                        .padding(.top, 14)

                    PrimaryButton(title: "Open Official SCDOT Spec (PDF) ↗") {
                        showSpec = true
                    }
                    .padding(.top, 14)

                    Text("Opens scdot.org — Section 711 is in Division 700. Requires a network connection; with no signal, this link won't load until you're back online.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textFaint)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)

                    notesSection
                    outlineSection

                    Text("Full title: South Carolina Department of Transportation, 2025 Standard Specifications for Highway Construction, Division 700 (Structures), Section 711 (Driven Piles). This screen is reachable from the 📖 button on any screen in the app.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textFaint)
                        .padding(.top, 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.bg)
        .sheet(isPresented: $showSpec) {
            SafariView(url: scdotSpecURL)
                .ignoresSafeArea()
        }
    }

    // MARK: - Criteria & tolerances notes

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Criteria & Tolerances")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
                .padding(.top, 24)
            Text("A quick-reference list you maintain yourself from the current Section 711 — numeric criteria and project special provisions change, and this app can't verify them for you. The seeded item below is a direct citation; add or correct the rest from your own copy of the spec.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
                .padding(.bottom, 2)

            if store.specNotes.isEmpty {
                Text("No items yet — add one below.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textFaint)
                    .padding(.vertical, 8)
            }

            ForEach(store.specNotes) { note in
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

    private func noteCard(_ note: SpecNote) -> some View {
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

    private func addNote() {
        let text = newNote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        store.specNotes.append(SpecNote(text: text))
        store.saveSpecNotes()
        newNote = ""
    }

    private func saveEdit() {
        let text = editingText.trimmingCharacters(in: .whitespacesAndNewlines)
        defer { editingId = nil }
        guard !text.isEmpty, let id = editingId,
              let i = store.specNotes.firstIndex(where: { $0.id == id }) else { return }
        store.specNotes[i].text = text
        store.saveSpecNotes()
    }

    private func deleteNote(_ id: String) {
        store.specNotes.removeAll { $0.id == id }
        store.saveSpecNotes()
    }

    // MARK: - Section outline

    private var outlineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Section outline")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.textDim)
                .padding(.top, 24)
            ForEach(section711Topics, id: \.num) { t in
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
