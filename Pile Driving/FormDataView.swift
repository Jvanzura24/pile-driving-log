import SwiftUI

/// State DOT form details. Fields left blank print as empty on the exported form.
struct FormDataView: View {
    let pile: Pile
    let onCancel: () -> Void
    let onSave: (Pile) -> Void

    @State var fd: FormData
#if os(Android)
    @State var validationMessage = ""
#endif

    init(pile: Pile, onCancel: @escaping () -> Void, onSave: @escaping (Pile) -> Void) {
        self.pile = pile
        self.onCancel = onCancel
        self.onSave = onSave
        _fd = State(initialValue: pile.formData)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "\(pile.dotAgency.formTitle) Details") {
                Button("Cancel", action: onCancel)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                EmptyView()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("These map onto the selected \(pile.dotAgency.shortName) \(pile.dotAgency.formTitle). Fields left blank print as empty on the exported form.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.textFaint)
                        .padding(.bottom, 14)

                    detailSections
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
                PrimaryButton(title: "Save \(pile.dotAgency.formTitle) Details") {
#if os(Android)
                    if let field = invalidAndroidElevationField {
                        validationMessage = "\(field) must be a number or left blank."
                        return
                    }
                    validationMessage = ""
#endif
                    var p = pile
                    p.formData = fd
                    onSave(p)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Theme.bg)
            .overlay(alignment: .top) { Theme.line.frame(height: 1) }
        }
        .background(Theme.bg)
    }

    @ViewBuilder var detailSections: some View {
        switch pile.dotAgency {
        case .scdot:
            contractSection
            pileSection
            hammerCriteriaSection
            elevationsSection
            alignmentSection
            additionalSection
        case .gdot, .tdot:
            gdotProjectSection
            gdotHammerCriteriaSection
            gdotFoundationSection
            gdotInspectionSection
            additionalSection
        case .fdot:
            fdotProjectSection
            fdotDrivingCriteriaSection
            fdotPileDataSection
            fdotSurveyElevationSection
            fdotActivitySection
            additionalSection
        case .ncdot:
            ncdotProjectSection
            ncdotPileElevationSection
            ncdotHammerCushionSection
            ncdotSheetRemarksSection
            additionalSection
        case .vdot:
            vdotProjectSection
            vdotHammerCapacitySection
            vdotElevationReferenceSection
            vdotRefusalReboundSection
            additionalSection
        }
    }

    var contractSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Contract")
#if os(Android)
            LabeledField(label: "Date") {
                ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.date)
            }
            HStack(spacing: 10) {
                LabeledField(label: "Contract #") {
                    ThemedTextField(text: $fd.contractNumber)
                }
                LabeledField(label: "Project #") {
                    ThemedTextField(text: $fd.projectNumber)
                }
            }
#else
            HStack(spacing: 10) {
                LabeledField(label: "Date") {
                    ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.date)
                }
                LabeledField(label: "Contract #") {
                    ThemedTextField(text: $fd.contractNumber)
                }
                LabeledField(label: "Project #") {
                    ThemedTextField(text: $fd.projectNumber)
                }
            }
#endif
            HStack(alignment: .top, spacing: 10) {
                LabeledField(label: "Road #") {
                    ThemedTextField(text: $fd.roadNumber)
                }
                LabeledField(label: "Road Info") {
                    ThemedTextField(text: $fd.roadInfo)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

#if os(Android)
    var invalidAndroidElevationField: String? {
        var fields: [(String, String)] = [
            ("Template elevation", fd.templateElev),
            ("Water elevation", fd.waterElev),
            ("Minimum concrete tip elevation", fd.minConcreteTipElev),
            ("Minimum steel tip elevation", fd.minSteelTipElev),
            ("Pile cut-off elevation", fd.pileCutOffElev),
            ("Original ground elevation", fd.originalGroundElev),
            ("Final concrete tip elevation", fd.finalElevConcreteTip),
            ("Final steel tip elevation", fd.finalElevSteelTip),
            ("Bottom predrilled-hole elevation", fd.bottomElevPredrilledHole),
        ]
        switch pile.dotAgency {
        case .gdot:
            fields += [("Plan tip elevation", fd.gdot.planTipElevation), ("Final tip elevation", fd.gdot.finalTipElevation), ("Pile head elevation", fd.gdot.pileHeadElevation), ("Ground elevation", fd.gdot.groundElevation)]
        case .tdot:
            fields += [("Plan tip elevation", fd.tdot.planTipElevation), ("Final tip elevation", fd.tdot.finalTipElevation), ("Pile head elevation", fd.tdot.pileHeadElevation), ("Ground elevation", fd.tdot.groundElevation)]
        case .fdot:
            fields += [("DC2 elevation", fd.fdot.dc2Elevation), ("Scour elevation", fd.fdot.scourElevation), ("TBM/BM elevation", fd.fdot.tbmBmElevation), ("HI elevation", fd.fdot.hiElevation), ("Preformed elevation", fd.fdot.preformedElevation), ("Bottom excavation elevation", fd.fdot.bottomExcavationElevation), ("Pile head elevation", fd.fdot.pileHeadElevation), ("Pile tip elevation", fd.fdot.pileTipElevation), ("Soil plug elevation", fd.fdot.soilPlugElevation), ("Natural ground elevation", fd.fdot.naturalGroundElevation)]
        case .ncdot:
            fields += [("Jetting elevation", fd.ncdot.jettingElevation)]
        case .vdot:
            fields += [("Reference elevation", fd.vdot.referenceElevation), ("Cutoff elevation", fd.vdot.cutoffElevation), ("Ground elevation", fd.vdot.groundElevation), ("Actual tip elevation", fd.vdot.actualTipElevation), ("Plan tip elevation", fd.vdot.planTipElevation), ("Prebored/jetted elevation", fd.vdot.preboredJettedElevation)]
        case .scdot:
            break
        }
        return fields.first {
            let value = $0.1.trimmingCharacters(in: .whitespacesAndNewlines)
            return !value.isEmpty && Double(value) == nil
        }?.0
    }
#endif

    var pileSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Pile")
            LabeledField(label: "Pile point exposed length/size") {
                ThemedTextField(text: $fd.pilePointExposedLengthSize)
            }
            LabeledField(label: "Pile material (determines Steel/Concrete tip-elev column)") {
                ThemedPicker(options: ["", "Steel", "Concrete"], labels: ["—", "Steel", "Concrete"], selection: $fd.pileMaterial)
            }
            LabeledField(label: "Pile fabricator") {
                ThemedTextField(text: $fd.pileFabricator)
            }
            LabeledField(label: "Date pile cast") {
                ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.datePileCast)
            }
        }
    }

    var hammerCriteriaSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Hammer & Driving Criteria")
            HStack(spacing: 10) {
                LabeledField(label: "Serial #") {
                    ThemedTextField(text: $fd.serialNumber)
                }
                LabeledField(label: "Energy / blow") {
                    ThemedTextField(text: $fd.energyPerBlow, keyboard: .decimalPad)
                }
            }
            LabeledField(label: "Operating rate") {
                ThemedTextField(text: $fd.operatingRate, keyboard: .decimalPad)
            }
            HStack(spacing: 10) {
                LabeledField(label: "Factored design load (tons)") {
                    ThemedTextField(text: $fd.factoredDesignLoadTons, keyboard: .decimalPad)
                }
                LabeledField(label: "Resistance factor") {
                    ThemedTextField(text: $fd.resistanceFactor, keyboard: .decimalPad)
                }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Nominal resistance (tons)") {
                    ThemedTextField(text: $fd.nominalResistanceTons, keyboard: .decimalPad)
                }
                LabeledField(label: "Required driving resistance (tons)") {
                    ThemedTextField(text: $fd.requiredDrivingResistanceTons, keyboard: .decimalPad)
                }
            }
            LabeledField(label: "Driving criteria") {
                ThemedTextField(text: $fd.drivingCriteria)
            }
            LabeledField(label: "Achieved driving resistance (tons)") {
                ThemedTextField(text: $fd.achievedDrivingResistanceTons, keyboard: .decimalPad)
            }
            LabeledField(label: "Pile cushion type & thickness") {
                ThemedTextField(text: $fd.pileCushionTypeThickness)
            }
            LabeledField(label: "Blow log far-right column") {
                ThemedPicker(
                    options: ["Stroke", "Pressure"],
                    labels: ["Stroke", "Pressure"],
                    selection: $fd.logMeasurement
                )
            }
            HStack(spacing: 10) {
                LabeledField(label: "Required min. penetration (ft)") {
                    ThemedTextField(text: $fd.requiredMinPenetration, keyboard: .decimalPad)
                }
                LabeledField(label: "Actual penetration (ft)") {
                    ThemedTextField(text: $fd.actualPenetration, keyboard: .decimalPad)
                }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Start time") {
                    ThemedTextField(placeholder: "HH:MM", text: $fd.startTime)
                }
                LabeledField(label: "Stop time") {
                    ThemedTextField(placeholder: "HH:MM", text: $fd.stopTime)
                }
            }
        }
    }

    var elevationsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Elevations")
            NAField(label: "Template Elev.", text: $fd.templateElev, na: $fd.templateElevNA, numeric: true, signed: true)
            NAField(label: "Water Elev", text: $fd.waterElev, na: $fd.waterElevNA, numeric: true, signed: true)
            NAField(label: "Min. Concrete Tip Elev.", text: $fd.minConcreteTipElev, na: $fd.minConcreteTipElevNA, numeric: true, signed: true)
            NAField(label: "Min. Steel Tip Elev", text: $fd.minSteelTipElev, na: $fd.minSteelTipElevNA, numeric: true, signed: true)
            NAField(label: "Pile Cut-Off Elev", text: $fd.pileCutOffElev, na: $fd.pileCutOffElevNA, numeric: true, signed: true)
            NAField(label: "Original Ground Elev", text: $fd.originalGroundElev, na: $fd.originalGroundElevNA, numeric: true, signed: true)
            NAField(label: "Final Elev. Concrete Tip", text: $fd.finalElevConcreteTip, na: $fd.finalElevConcreteTipNA, numeric: true, signed: true)
            NAField(label: "Final Elev. Steel Tip", text: $fd.finalElevSteelTip, na: $fd.finalElevSteelTipNA, numeric: true, signed: true)
            NAField(label: "PG Hose Length", text: $fd.pgHoseLength, na: $fd.pgHoseLengthNA, numeric: true)
            NAField(label: "Pile Cut-Off", text: $fd.pileCutOff, na: $fd.pileCutOffNA, numeric: true)
            NAField(label: "Elev. Existing Bridge Deck", text: $fd.elevExistingBridgeDeck, na: $fd.elevExistingBridgeDeckNA, numeric: true, signed: true)
            NAField(label: "Pile Rebound", text: $fd.pileRebound, na: $fd.pileReboundNA, numeric: true)
        }
    }

    var alignmentSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Alignment & Splices")
            NAField(label: "Pile Vertical Alignment", text: $fd.pileVerticalAlignment, na: $fd.pileVerticalAlignmentNA)
            NAField(label: "Pile Variance from Plan", text: $fd.pileVarianceFromPlan, na: $fd.pileVarianceFromPlanNA)
            NAField(label: "Concrete Build-Up / Splice", text: $fd.concreteBuildUpSplice, na: $fd.concreteBuildUpSpliceNA)
            NAField(label: "Concrete Pay Length", text: $fd.concretePayLength, na: $fd.concretePayLengthNA, numeric: true)
            NAField(label: "# of Steel Splices", text: $fd.numSteelSplices, na: $fd.numSteelSplicesNA, numeric: true)
            NAField(label: "Steel Pay Length", text: $fd.steelPayLength, na: $fd.steelPayLengthNA, numeric: true)
            NAField(label: "Bottom Elev Predrilled Hole", text: $fd.bottomElevPredrilledHole, na: $fd.bottomElevPredrilledHoleNA, numeric: true, signed: true)

            VStack(alignment: .leading, spacing: 6) {
                FieldLabel("Reinforced Pile Tip")
                HStack(spacing: 8) {
                    ThemedPicker(
                        options: ["", "Yes", "No"],
                        labels: ["—", "Yes", "No"],
                        selection: $fd.reinforcedPileTip,
                        disabled: fd.reinforcedPileTipNA
                    )
                    NACheckbox(na: $fd.reinforcedPileTipNA)
                }
            }
            .padding(.bottom, 12)
        }
    }

    var additionalSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Additional Info")
            TextEditor(text: $fd.additionalInfo)
                .frame(height: 90)
                .font(.system(size: 16))
                .foregroundStyle(Theme.text)
                .tint(Theme.accent)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Theme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
        }
    }

    // MARK: - GDOT / TDOT

    var gdotLikeAgencyName: String { pile.dotAgency.shortName }

    func gdotLikeField(_ keyPath: WritableKeyPath<GDOTFormData, String>) -> Binding<String> {
        Binding(
            get: {
                if pile.dotAgency == .tdot {
                    return fd.tdot[keyPath: keyPath]
                }
                return fd.gdot[keyPath: keyPath]
            },
            set: { value in
                if pile.dotAgency == .tdot {
                    fd.tdot[keyPath: keyPath] = value
                } else {
                    fd.gdot[keyPath: keyPath] = value
                }
            }
        )
    }

    var vdotInspectorBinding: Binding<String> {
        Binding(
            get: { fd.vdot.inspector.isEmpty ? fd.gdot.inspector : fd.vdot.inspector },
            set: { fd.vdot.inspector = $0 }
        )
    }

    var gdotProjectSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("\(gdotLikeAgencyName) Project")
            HStack(spacing: 10) {
                LabeledField(label: "Date") { ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.date) }
                LabeledField(label: "Project #") { ThemedTextField(text: $fd.projectNumber) }
                LabeledField(label: "Contract #") { ThemedTextField(text: $fd.contractNumber) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "County / Route") { ThemedTextField(text: gdotLikeField(\.countyRoute)) }
                LabeledField(label: "Station") { ThemedTextField(text: gdotLikeField(\.station)) }
            }
            LabeledField(label: "Inspector") { ThemedTextField(text: gdotLikeField(\.inspector)) }
        }
    }

    var gdotHammerCriteriaSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("\(gdotLikeAgencyName) Hammer & Criteria")
            HStack(spacing: 10) {
                LabeledField(label: "Serial #") { ThemedTextField(text: $fd.serialNumber) }
                LabeledField(label: "Energy / blow") { ThemedTextField(text: $fd.energyPerBlow, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Required resistance") { ThemedTextField(text: $fd.requiredDrivingResistanceTons, keyboard: .decimalPad) }
                LabeledField(label: "Achieved resistance") { ThemedTextField(text: $fd.achievedDrivingResistanceTons, keyboard: .decimalPad) }
            }
            LabeledField(label: "Driving criteria") { ThemedTextField(text: $fd.drivingCriteria) }
            LabeledField(label: "Hammer cushion") { ThemedTextField(text: gdotLikeField(\.hammerCushion)) }
        }
    }

    var gdotFoundationSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("\(gdotLikeAgencyName) Foundation")
            HStack(spacing: 10) {
                LabeledField(label: "Footing") { ThemedTextField(text: gdotLikeField(\.footing)) }
                LabeledField(label: "Pay item #") { ThemedTextField(text: gdotLikeField(\.payItemNumber)) }
                LabeledField(label: "Work order #") { ThemedTextField(text: gdotLikeField(\.workOrderNumber)) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Plan tip elev.") { ThemedTextField(text: gdotLikeField(\.planTipElevation), keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Final tip elev.") { ThemedTextField(text: gdotLikeField(\.finalTipElevation), keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Pile head elev.") { ThemedTextField(text: gdotLikeField(\.pileHeadElevation), keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Ground elev.") { ThemedTextField(text: gdotLikeField(\.groundElevation), keyboard: .numbersAndPunctuation) }
            }
            LabeledField(label: "Predrill / preform method") { ThemedTextField(text: gdotLikeField(\.predrillMethod)) }
        }
    }

    var gdotInspectionSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("\(gdotLikeAgencyName) Inspection")
            HStack(spacing: 10) {
                LabeledField(label: "Weather") { ThemedTextField(text: gdotLikeField(\.weather)) }
                LabeledField(label: "Temperature") { ThemedTextField(text: gdotLikeField(\.temperature), keyboard: .decimalPad) }
            }
            LabeledField(label: "Project engineer") { ThemedTextField(text: gdotLikeField(\.projectEngineer)) }
            multilineField(title: "\(gdotLikeAgencyName) remarks", text: gdotLikeField(\.remarks))
        }
    }

    // MARK: - FDOT

    var fdotProjectSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("FDOT Project")
            HStack(spacing: 10) {
                LabeledField(label: "Date") { ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.date) }
                LabeledField(label: "Project #") { ThemedTextField(text: $fd.projectNumber) }
                LabeledField(label: "Contract #") { ThemedTextField(text: $fd.contractNumber) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Roadway") { ThemedTextField(text: $fd.roadNumber) }
                LabeledField(label: "C/L pier/bent station") { ThemedTextField(text: $fd.fdot.centerlinePierBentStation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Subcontractor") { ThemedTextField(text: $fd.fdot.subcontractor) }
                LabeledField(label: "Pile material") { ThemedPicker(options: ["", "Steel", "Concrete"], labels: ["—", "Steel", "Concrete"], selection: $fd.pileMaterial) }
            }
        }
    }

    var fdotDrivingCriteriaSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("FDOT Driving Criteria")
            HStack(spacing: 10) {
                LabeledField(label: "DC2 elev.") { ThemedTextField(text: $fd.fdot.dc2Elevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "DC max stroke") { ThemedTextField(text: $fd.fdot.dcMaxStroke, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Min stroke req'd for PR") { ThemedTextField(text: $fd.fdot.practicalRefusalMinStroke, keyboard: .decimalPad) }
                LabeledField(label: "Scour elev.") { ThemedTextField(text: $fd.fdot.scourElevation, keyboard: .numbersAndPunctuation) }
            }
            LabeledField(label: "Driving criteria notes") { ThemedTextField(text: $fd.drivingCriteria) }
            HStack(spacing: 10) {
                LabeledField(label: "Pile cushion thickness/material") { ThemedTextField(text: $fd.pileCushionTypeThickness) }
                LabeledField(label: "Hammer cushion thickness/material") { ThemedTextField(text: $fd.fdot.hammerCushion) }
            }
        }
    }

    var fdotPileDataSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("FDOT Pile Data")
            HStack(spacing: 10) {
                LabeledField(label: "Pay item #") { ThemedTextField(text: $fd.fdot.payItemNumber) }
                LabeledField(label: "Work order #") { ThemedTextField(text: $fd.fdot.workOrderNumber) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Manufactured by") { ThemedTextField(text: $fd.fdot.manufacturedBy) }
                LabeledField(label: "MFR's pile #") { ThemedTextField(text: $fd.fdot.manufacturerPileNumber) }
            }
            LabeledField(label: "Date cast") { ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.datePileCast) }
        }
    }

    var fdotSurveyElevationSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("FDOT Survey & Elevations")
            HStack(spacing: 10) {
                LabeledField(label: "REF elev.") { ThemedTextField(text: $fd.templateElev, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "REF description") { ThemedTextField(text: $fd.fdot.referenceDescription) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Min tip elev.") { ThemedTextField(text: fdotMinTipBinding, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Pile cutoff elev.") { ThemedTextField(text: $fd.pileCutOffElev, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "TBM/BM elev.") { ThemedTextField(text: $fd.fdot.tbmBmElevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "TBM/BM rod read") { ThemedTextField(text: $fd.fdot.tbmBmRodRead, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "H.I. elev.") { ThemedTextField(text: $fd.fdot.hiElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Pre-drilled elev.") { ThemedTextField(text: $fd.bottomElevPredrilledHole, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Preformed elev.") { ThemedTextField(text: $fd.fdot.preformedElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Ground rod read") { ThemedTextField(text: $fd.fdot.groundRodRead, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Ground elev.") { ThemedTextField(text: $fd.originalGroundElev, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Bottom excav. rod read") { ThemedTextField(text: $fd.fdot.bottomExcavationRodRead, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Bottom excav. elev.") { ThemedTextField(text: $fd.fdot.bottomExcavationElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Pile head rod read") { ThemedTextField(text: $fd.fdot.pileHeadRodRead, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Pile head elev.") { ThemedTextField(text: $fd.fdot.pileHeadElevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Pile tip elev.") { ThemedTextField(text: $fd.fdot.pileTipElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Soil plug elev.") { ThemedTextField(text: $fd.fdot.soilPlugElevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Natural ground elev.") { ThemedTextField(text: $fd.fdot.naturalGroundElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Plumb / batter") { ThemedPicker(options: ["PLUMB", "BATTER"], selection: $fd.fdot.plumbOrBatter) }
                LabeledField(label: "Batter vertical") { ThemedTextField(text: $fd.fdot.batterVertical, keyboard: .decimalPad) }
                LabeledField(label: "Batter horizontal") { ThemedTextField(text: $fd.fdot.batterHorizontal, keyboard: .decimalPad) }
            }
        }
    }

    var fdotActivitySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("FDOT Activity")
            HStack(spacing: 10) {
                LabeledField(label: "Pile activity") { ThemedTextField(text: $fd.fdot.activity) }
                LabeledField(label: "Start time") { ThemedTextField(placeholder: "HH:MM", text: $fd.startTime) }
                LabeledField(label: "Stop time") { ThemedTextField(placeholder: "HH:MM", text: $fd.stopTime) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Weather") { ThemedTextField(text: $fd.fdot.weather) }
                LabeledField(label: "Temp F") { ThemedTextField(text: $fd.fdot.temperature, keyboard: .decimalPad) }
            }
            multilineField(title: "Pile activity notes", text: $fd.fdot.activityNotes)
        }
    }

    // MARK: - NCDOT

    var ncdotProjectSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("NCDOT Project")
            HStack(spacing: 10) {
                LabeledField(label: "Personnel") { ThemedTextField(text: $fd.ncdot.personnel) }
                LabeledField(label: "Description") { ThemedTextField(text: $fd.ncdot.description) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Structure No.") { ThemedTextField(text: structureBinding) }
                LabeledField(label: "Project No.") { ThemedTextField(text: $fd.projectNumber) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Station") { ThemedTextField(text: $fd.ncdot.station) }
                LabeledField(label: "TIP No.") { ThemedTextField(text: $fd.ncdot.tipNumber) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Initial drive date") { ThemedTextField(placeholder: "YYYY-MM-DD", text: ncdotInitialDriveDateBinding) }
                LabeledField(label: "Restrike / redrive date") { ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.ncdot.restrikeRedriveDate) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "County") { ThemedTextField(text: $fd.ncdot.county) }
                LabeledField(label: "Bent No.") { ThemedTextField(text: bridgeBentBinding) }
                LabeledField(label: "Pile No.") { ThemedTextField(text: pileNumberBinding) }
            }
        }
    }

    var ncdotPileElevationSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("NCDOT Pile & Elevations")
            HStack(spacing: 10) {
                LabeledField(label: "Pile length") { ThemedTextField(text: pileLengthBinding, keyboard: .decimalPad) }
                LabeledField(label: "Pile type") { ThemedTextField(text: pileTypeBinding) }
            }
            LabeledField(label: "Required driving resistance") { ThemedTextField(text: $fd.requiredDrivingResistanceTons, keyboard: .decimalPad) }
            HStack(spacing: 10) {
                LabeledField(label: "Reference elevation") { ThemedTextField(text: $fd.templateElev, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Pile cut-off elevation") { ThemedTextField(text: $fd.pileCutOffElev, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Jetting elevation") { ThemedTextField(text: $fd.ncdot.jettingElevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Ground elevation") { ThemedTextField(text: $fd.originalGroundElev, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Final tip elevation") { ThemedTextField(text: ncdotFinalTipBinding, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Embedded length") { ThemedTextField(text: $fd.ncdot.embeddedLength, keyboard: .decimalPad) }
            }
        }
    }

    var ncdotHammerCushionSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("NCDOT Hammer & Cushions")
            HStack(spacing: 10) {
                LabeledField(label: "Hammer manufacturer/model") { ThemedTextField(text: hammerMakeModelBinding) }
                LabeledField(label: "Helmet weight") { ThemedTextField(text: $fd.ncdot.helmetWeight, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Hammer cushion material") { ThemedTextField(text: $fd.ncdot.hammerCushionMaterial) }
                LabeledField(label: "Hammer cushion area") { ThemedTextField(text: $fd.ncdot.hammerCushionArea, keyboard: .decimalPad) }
                LabeledField(label: "Hammer cushion thickness") { ThemedTextField(text: $fd.ncdot.hammerCushionThickness, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Pile cushion material") { ThemedTextField(text: $fd.ncdot.pileCushionMaterial) }
                LabeledField(label: "Pile cushion area") { ThemedTextField(text: $fd.ncdot.pileCushionArea, keyboard: .decimalPad) }
                LabeledField(label: "Pile cushion thickness") { ThemedTextField(text: $fd.ncdot.pileCushionThickness, keyboard: .decimalPad) }
            }
        }
    }

    var ncdotSheetRemarksSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("NCDOT Sheet & Remarks")
            HStack(spacing: 10) {
                LabeledField(label: "Sheet No.") { ThemedTextField(text: $fd.ncdot.sheetNumber, keyboard: .numberPad) }
                LabeledField(label: "Of sheets") { ThemedTextField(text: $fd.ncdot.sheetCount, keyboard: .numberPad) }
            }
            multilineField(title: "NCDOT remarks", text: $fd.ncdot.remarks)
        }
    }

    // MARK: - VDOT

    var vdotProjectSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("VDOT Project")
            HStack(spacing: 10) {
                LabeledField(label: "Project") { ThemedTextField(text: $fd.projectNumber) }
                LabeledField(label: "Date") { ThemedTextField(placeholder: "YYYY-MM-DD", text: $fd.date) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "General contractor") { ThemedTextField(text: contractorBinding) }
                LabeledField(label: "Pile driving contractor") { ThemedTextField(text: $fd.vdot.pileDrivingContractor) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Pile No.") { ThemedTextField(text: pileNumberBinding) }
                LabeledField(label: "Pile type / size") { ThemedTextField(text: pileTypeBinding) }
                LabeledField(label: "Substructure unit") { ThemedTextField(text: $fd.vdot.substructureUnit) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Nearest boring No.") { ThemedTextField(text: $fd.vdot.nearestBoringNumber) }
                LabeledField(label: "Inspector") { ThemedTextField(text: vdotInspectorBinding) }
                LabeledField(label: "Telephone No.") { ThemedTextField(text: $fd.vdot.telephoneNumber) }
            }
        }
    }

    var vdotHammerCapacitySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("VDOT Hammer & Capacity")
            HStack(spacing: 10) {
                LabeledField(label: "Bearing capacity required") { ThemedTextField(text: $fd.vdot.bearingCapacityRequired, keyboard: .decimalPad) }
                LabeledField(label: "Req'd pile capacity (design)") { ThemedTextField(text: $fd.vdot.designPileCapacity, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Type of hammer") { ThemedTextField(text: hammerMakeModelBinding) }
                LabeledField(label: "Manuf. rated energy") { ThemedTextField(text: $fd.energyPerBlow, keyboard: .decimalPad) }
                LabeledField(label: "Ram weight") { ThemedTextField(text: ramWeightBinding, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Begin driving time") { ThemedTextField(placeholder: "HH:MM", text: $fd.startTime) }
                LabeledField(label: "End driving time") { ThemedTextField(placeholder: "HH:MM", text: $fd.stopTime) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Str. range") { ThemedTextField(text: $fd.vdot.structureRange) }
                LabeledField(label: "Pile cushion type/thickness") { ThemedTextField(text: $fd.pileCushionTypeThickness) }
                LabeledField(label: "Pay length") { ThemedTextField(text: $fd.vdot.payLength, keyboard: .decimalPad) }
            }
        }
    }

    var vdotElevationReferenceSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("VDOT Elevations & Reference")
            HStack(spacing: 10) {
                LabeledField(label: "Blow counts referenced from") { ThemedTextField(text: $fd.vdot.blowCountsReferencedFrom) }
                LabeledField(label: "Ref. elev.") { ThemedTextField(text: $fd.vdot.referenceElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Cutoff elev.") { ThemedTextField(text: $fd.vdot.cutoffElevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Ground elev.") { ThemedTextField(text: $fd.vdot.groundElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Total pile length") { ThemedTextField(text: $fd.vdot.totalPileLength, keyboard: .decimalPad) }
                LabeledField(label: "Pay length") { ThemedTextField(text: $fd.vdot.payLength, keyboard: .decimalPad) }
                LabeledField(label: "Depth / penetration") { ThemedTextField(text: $fd.vdot.depthPenetration, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Actual tip elev.") { ThemedTextField(text: $fd.vdot.actualTipElevation, keyboard: .numbersAndPunctuation) }
                LabeledField(label: "Plan tip elev.") { ThemedTextField(text: $fd.vdot.planTipElevation, keyboard: .numbersAndPunctuation) }
            }
        }
    }

    var vdotRefusalReboundSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("VDOT Refusal & Rebound")
            HStack(spacing: 10) {
                LabeledField(label: "Required blow count") { ThemedTextField(text: $fd.vdot.requiredBlowCount, keyboard: .decimalPad) }
                LabeledField(label: "Stroke") { ThemedTextField(text: $fd.vdot.requiredStroke, keyboard: .decimalPad) }
                LabeledField(label: "Blows bearing (bpf)") { ThemedTextField(text: $fd.vdot.requiredBearingBPF, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Practical refusal (bpf)") { ThemedTextField(text: $fd.vdot.practicalRefusalBPF, keyboard: .decimalPad) }
                LabeledField(label: "Absolute refusal (bpf)") { ThemedTextField(text: $fd.vdot.absoluteRefusalBPF, keyboard: .decimalPad) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Check one") { ThemedPicker(options: ["Vert.", "Bat."], selection: $fd.vdot.verticalOrBatter) }
                LabeledField(label: "Batter ratio") { ThemedTextField(text: $fd.vdot.batterRatio) }
                LabeledField(label: "Prebored / jetted to elev.") { ThemedTextField(text: $fd.vdot.preboredJettedElevation, keyboard: .numbersAndPunctuation) }
            }
            HStack(spacing: 10) {
                LabeledField(label: "Rebound noted (in.)") { ThemedTextField(text: $fd.vdot.reboundInches, keyboard: .decimalPad) }
                LabeledField(label: "At depth (ft)") { ThemedTextField(text: $fd.vdot.reboundDepth, keyboard: .decimalPad) }
            }
            multilineField(title: "Calculations / comments", text: $fd.vdot.calculationsComments)
        }
    }

    var ncdotInitialDriveDateBinding: Binding<String> {
        Binding(
            get: { fd.ncdot.initialDriveDate.isEmpty ? fd.date : fd.ncdot.initialDriveDate },
            set: { fd.ncdot.initialDriveDate = $0 }
        )
    }

    var ncdotFinalTipBinding: Binding<String> {
        Binding(
            get: { fd.finalElevSteelTip.isEmpty ? fd.finalElevConcreteTip : fd.finalElevSteelTip },
            set: {
                if fd.pileMaterial == "Concrete" {
                    fd.finalElevConcreteTip = $0
                } else {
                    fd.finalElevSteelTip = $0
                }
            }
        )
    }

    var structureBinding: Binding<String> { readOnlyPileBinding(pile.structure) }
    var bridgeBentBinding: Binding<String> { readOnlyPileBinding(pile.bridgeBent) }
    var pileNumberBinding: Binding<String> { readOnlyPileBinding(pile.pileNumber) }
    var pileLengthBinding: Binding<String> { readOnlyPileBinding(pile.pileLengthFt) }
    var pileTypeBinding: Binding<String> { readOnlyPileBinding(pile.pileType) }
    var contractorBinding: Binding<String> { readOnlyPileBinding(pile.contractor) }
    var hammerMakeModelBinding: Binding<String> { readOnlyPileBinding(hammerTypeText(pile.hammer)) }
    var ramWeightBinding: Binding<String> { readOnlyPileBinding(pile.hammer.ramWeightLb) }

    func readOnlyPileBinding(_ value: String) -> Binding<String> {
        Binding(get: { value }, set: { _ in })
    }

    var fdotMinTipBinding: Binding<String> {
        Binding(
            get: { fd.minSteelTipElev.isEmpty ? fd.minConcreteTipElev : fd.minSteelTipElev },
            set: {
                if fd.pileMaterial == "Concrete" {
                    fd.minConcreteTipElev = $0
                } else {
                    fd.minSteelTipElev = $0
                }
            }
        )
    }

    func multilineField(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(title)
            TextEditor(text: text)
                .frame(height: 90)
                .font(.system(size: 16))
                .foregroundStyle(Theme.text)
                .tint(Theme.accent)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Theme.surfaceRaised)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
        }
        .padding(.bottom, 14)
    }
}
