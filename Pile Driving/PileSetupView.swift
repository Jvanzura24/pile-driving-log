import SwiftUI

struct PileSetupView: View {
    @State var form: Pile
    let isEdit: Bool
    let onCancel: () -> Void
    let onAgencyChange: (DOTAgency) -> Void
    let onSave: (Pile) -> Void

    @State var presetMfr = ""
    @State var presetModel = ""
#if os(Android)
    @State var validationMessage = ""
#endif

    init(
        pile: Pile,
        onCancel: @escaping () -> Void,
        onAgencyChange: @escaping (DOTAgency) -> Void = { _ in },
        onSave: @escaping (Pile) -> Void
    ) {
        _form = State(initialValue: pile)
        isEdit = !pile.feet.isEmpty || !pile.current.blows.isEmpty
        self.onCancel = onCancel
        self.onAgencyChange = onAgencyChange
        self.onSave = onSave
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: isEdit ? "Edit Pile" : "New Pile") {
                Button("Cancel", action: onCancel)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                EmptyView()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    projectSection
                    criteriaSection
                    hammerSection
                    strokeSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .platformScrollDismissesKeyboard()

            VStack(spacing: 8) {
#if os(Android)
                if !validationMessage.isEmpty {
                    Text(validationMessage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.warn)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
#endif
                PrimaryButton(title: isEdit ? "Save Changes" : "Start Driving Log") {
#if os(Android)
                    if let field = invalidAndroidNumericField {
                        validationMessage = "\(field) must be a number or left blank."
                        return
                    }
                    validationMessage = ""
#endif
                    onSave(form)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Theme.bg)
            .overlay(alignment: .top) { Theme.line.frame(height: 1) }
        }
        .background(Theme.bg)
    }

#if os(Android)
    var invalidAndroidNumericField: String? {
        let fields: [(String, String)] = [
            ("Pile length", form.pileLengthFt),
            ("Template elevation", form.formData.templateElev),
            ("Tip elevation", form.criteria.tipElevationFt),
        ]
        return fields.first { !$0.1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && Double($0.1.trimmingCharacters(in: .whitespacesAndNewlines)) == nil }?.0
    }
#endif

    // MARK: - Project

    var agencySelection: Binding<String> {
        Binding(
            get: { form.dotAgency.rawValue },
            set: {
                let previousDefault = form.dotAgency.practicalRefusalBlowsPerFoot
                let agency = DOTAgency(rawValue: $0) ?? .scdot
                form.agency = agency
                if form.criteria.practicalRefusalBlowsPerFoot.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    form.criteria.practicalRefusalBlowsPerFoot == previousDefault {
                    form.criteria.practicalRefusalBlowsPerFoot = agency.practicalRefusalBlowsPerFoot
                }
                onAgencyChange(agency)
            }
        )
    }

    var projectSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Project")
            LabeledField(label: "DOT / State") {
                ThemedPicker(
                    options: DOTAgency.allCases.map(\.rawValue),
                    labels: DOTAgency.allCases.map(\.displayName),
                    selection: agencySelection
                )
            }
            LabeledField(label: "Location") {
                ThemedTextField(placeholder: "e.g. SR-9 over Cedar Creek", text: $form.location)
            }
            LabeledField(label: "Structure") {
                ThemedTextField(placeholder: "e.g. Bridge 42", text: $form.structure)
            }
            HStack(spacing: 10) {
                LabeledField(label: "Bridge Bent") {
                    ThemedTextField(placeholder: "e.g. 3", text: $form.bridgeBent)
                }
                LabeledField(label: "Pile Number") {
                    ThemedTextField(placeholder: "e.g. P-7", text: $form.pileNumber)
                }
            }
            LabeledField(label: "Contractor") {
                ThemedTextField(placeholder: "e.g. ABC Construction Co.", text: $form.contractor)
            }
            LabeledField(label: "Pile type / size") {
                ThemedTextField(placeholder: "e.g. HP14x73, 18in square PSC", text: $form.pileType)
            }
            LabeledField(label: "Pile length, excluding point (ft)") {
                ThemedTextField(text: $form.pileLengthFt, keyboard: .decimalPad)
            }
            Text("Design load, resistance, cushion, elevations, and other \(form.dotAgency.shortName) \(form.dotAgency.formTitle) fields are on the details screen — reachable from the driving log or summary screen.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
                .padding(.bottom, 4)

            HStack(spacing: 10) {
                LabeledField(label: "Starting foot mark") {
                    ThemedNumberField(value: $form.startingFootMark, disabled: isEdit)
                }
                LabeledField(label: "Depth increment (ft)") {
                    ThemedNumberField(value: $form.depthIncrement)
                }
            }

            NAField(label: "Template elevation (ft)", text: $form.formData.templateElev, na: $form.formData.templateElevNA, numeric: true, signed: true)

            Text("Foot mark tracks cumulative depth driven, starting from the value above. Template elevation carries over to the driving screen as a live reference and populates the selected DOT form's tip-elevation columns automatically — it can also be set or changed from the driving screen. You can switch between 1 ft, 6 in, and 2 in depth increments mid-drive.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
                .padding(.bottom, 4)
        }
    }

    // MARK: - Driving criteria

    var criteriaSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Driving Criteria & Refusal")
            Text("The driving screen flashes red when either of these is reached, so you know to stop.")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.textFaint)
                .padding(.bottom, 10)

            LabeledField(label: "Driving criteria") {
                HStack(spacing: 8) {
                    criteriaTypeButton(.none, "None")
                    criteriaTypeButton(.blowsPerFoot, "Blows/ft")
                    criteriaTypeButton(.tipElevation, "Tip elevation")
                }
            }

            if form.criteria.type == .blowsPerFoot {
                VStack(alignment: .leading, spacing: 8) {
                    FieldLabel("Stop at (blows/ft by stroke height)")
                    Text("Add a row for each stroke-height bracket, e.g. 50 blows/ft @ 7.5' stroke, 45 @ 8.0', etc. The driving screen matches your live average stroke to the closest row at or below it and checks blows against that row.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.textFaint)
                    ForEach($form.criteria.blowsPerFootTable) { $row in
                        HStack(spacing: 8) {
                            ThemedTextField(placeholder: "Blows/ft", text: $row.blows, keyboard: .decimalPad)
                            ThemedTextField(placeholder: "Stroke (ft)", text: $row.strokeFt, keyboard: .decimalPad)
                            Button {
                                form.criteria.blowsPerFootTable.removeAll { $0.id == row.id }
                            } label: {
                                Text("×").font(.system(size: 20)).foregroundStyle(Theme.textFaint).padding(4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    addRowButton("+ Add row") {
                        form.criteria.blowsPerFootTable.append(CriteriaRow())
                    }
                }
                .padding(.bottom, 12)
            }

            if form.criteria.type == .tipElevation {
                LabeledField(label: "Stop at tip elevation (ft)") {
                    ThemedTextField(placeholder: "e.g. 12.500", text: $form.criteria.tipElevationFt, keyboard: .numbersAndPunctuation)
                }
                Text("Requires a template elevation (above) to compute live tip elevation while driving.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textFaint)
                    .padding(.bottom, 4)
            }

            LabeledField(label: "Practical refusal (blows per foot)") {
                ThemedTextField(placeholder: "e.g. 60", text: $form.criteria.practicalRefusalBlowsPerFoot, keyboard: .decimalPad)
            }
            Text(form.dotAgency.practicalRefusalDescription)
                .font(.system(size: 12))
                .foregroundStyle(Theme.textFaint)
                .padding(.bottom, 4)
        }
    }

    func criteriaTypeButton(_ type: CriteriaType, _ label: String) -> some View {
        let active = form.criteria.type == type
        return Button {
            form.criteria.type = type
        } label: {
            Text(label)
                .font(.system(size: 13.5, weight: .bold))
                .foregroundStyle(active ? Theme.accent : Theme.textDim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .padding(.horizontal, 6)
                .background(active ? Theme.accent.opacity(0.12) : Theme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? Theme.accent : Theme.line))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Hammer

    var hammerSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Hammer")

            VStack(alignment: .leading, spacing: 10) {
                Text("Pick a catalog hammer to auto-fill ram weight and rated energy, or leave as \"Custom\" and enter your own below.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.textDim)
                HStack(spacing: 8) {
                    ThemedPicker(
                        options: [""] + HammerDatabase.manufacturers,
                        labels: ["Custom / other"] + HammerDatabase.manufacturers,
                        selection: $presetMfr,
                        placeholder: "Custom / other"
                    )
                    ThemedPicker(
                        options: (HammerDatabase.byManufacturer[presetMfr] ?? []).map(\.model),
                        selection: $presetModel,
                        placeholder: presetMfr.isEmpty ? "—" : "Select model…",
                        disabled: presetMfr.isEmpty
                    )
                }
                if !presetModel.isEmpty {
                    Text("Values from published \(presetMfr) literature — confirm against this hammer's data plate; actual energy varies with fuel setting and condition.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textFaint)
                }
            }
            .padding(12)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
            .padding(.bottom, 16)
            .onChange(of: presetMfr) {
                presetModel = ""
            }
            .onChange(of: presetModel) {
                applyPreset()
            }

            LabeledField(label: "Hammer type") {
                ThemedPicker(options: hammerTypes, selection: $form.hammer.type)
            }
            HStack(spacing: 10) {
                LabeledField(label: "Make") {
                    ThemedTextField(placeholder: "e.g. Delmag", text: $form.hammer.make)
                }
                LabeledField(label: "Model") {
                    ThemedTextField(placeholder: "e.g. D19-42", text: $form.hammer.model)
                }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Ram weight (lb)") {
                    ThemedTextField(text: $form.hammer.ramWeightLb, keyboard: .decimalPad)
                }
                LabeledField(label: "Rated energy (ft-lb)") {
                    ThemedTextField(text: $form.hammer.ratedEnergyFtLb, keyboard: .decimalPad)
                }
            }
        }
    }

    func applyPreset() {
        guard !presetModel.isEmpty,
              let entry = HammerDatabase.byManufacturer[presetMfr]?.first(where: { $0.model == presetModel })
        else { return }
        form.hammer.make = presetMfr
        form.hammer.model = entry.model
        form.hammer.type = entry.type
        form.hammer.ramWeightLb = entry.ramWeightLb.map { String(Int($0)) } ?? ""
        form.hammer.ratedEnergyFtLb = String(Int(entry.ratedEnergyFtLb))
    }

    // MARK: - Stroke calculation

    var strokeSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Stroke calculation")
            HStack(spacing: 8) {
                methodButton(.formula, "Formula")
                methodButton(.table, "Manufacturer table")
            }
            .padding(.bottom, 14)

            if form.hammer.method == .formula {
                LabeledField(label: "Coefficient k  (stroke = k × t²)") {
                    ThemedTextField(text: $form.hammer.k, keyboard: .decimalPad)
                }
                Text("Default k = 4.025 is the free-fall estimate (stroke = g·t²⁄8, g = 32.2 ft/s²): the ram is assumed to free-fall up and back down between blows. Adjust k if your hammer's actual stroke behavior differs.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.textFaint)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Enter points from the manufacturer's blows-per-minute → stroke chart. Values are linearly interpolated.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.textFaint)
                    ForEach($form.hammer.table) { $row in
                        HStack(spacing: 8) {
                            ThemedTextField(placeholder: "BPM", text: $row.bpm, keyboard: .decimalPad)
                            ThemedTextField(placeholder: "Stroke (ft)", text: $row.strokeFt, keyboard: .decimalPad)
                            Button {
                                form.hammer.table.removeAll { $0.id == row.id }
                            } label: {
                                Text("×").font(.system(size: 20)).foregroundStyle(Theme.textFaint).padding(4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    addRowButton("+ Add point") {
                        form.hammer.table.append(HammerTableRow())
                    }
                }
            }
        }
    }

    func methodButton(_ method: StrokeMethod, _ label: String) -> some View {
        let active = form.hammer.method == method
        return Button {
            form.hammer.method = method
        } label: {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(active ? Theme.accent : Theme.textDim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .padding(.horizontal, 8)
                .background(active ? Theme.accent.opacity(0.12) : Theme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? Theme.accent : Theme.line))
        }
        .buttonStyle(.plain)
    }

    func addRowButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textDim)
                .frame(maxWidth: .infinity)
                .padding(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [4]))
                )
        }
        .buttonStyle(.plain)
    }
}
