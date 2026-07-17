import SwiftUI

/// SCDOT Form 700.15 (Rev. 12/2024) details. Fields left blank print as
/// empty on the exported form.
struct FormDataView: View {
    let pile: Pile
    let onCancel: () -> Void
    let onSave: (Pile) -> Void

    @State private var fd: FormData

    init(pile: Pile, onCancel: @escaping () -> Void, onSave: @escaping (Pile) -> Void) {
        self.pile = pile
        self.onCancel = onCancel
        self.onSave = onSave
        _fd = State(initialValue: pile.formData)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "700.15 Details") {
                Button("Cancel", action: onCancel)
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textDim)
            } right: {
                EmptyView()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("These map onto SCDOT Form 700.15 (Rev. 12/2024). Fields left blank print as empty on the exported form.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.textFaint)
                        .padding(.bottom, 14)

                    contractSection
                    pileSection
                    hammerCriteriaSection
                    elevationsSection
                    alignmentSection
                    additionalSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.bg)
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Save 700.15 Details") {
                var p = pile
                p.formData = fd
                onSave(p)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Theme.bg)
            .overlay(alignment: .top) { Theme.line.frame(height: 1) }
        }
    }

    private var contractSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Contract")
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

    private var pileSection: some View {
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

    private var hammerCriteriaSection: some View {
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

    private var elevationsSection: some View {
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

    private var alignmentSection: some View {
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

    private var additionalSection: some View {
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
}
