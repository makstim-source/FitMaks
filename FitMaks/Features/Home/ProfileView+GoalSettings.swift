import SwiftUI

// MARK: - Goal Settings Sheet & Components
extension ProfileView {

    var goalSettingsSheet: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color.appBackgroundStart, Color.appBackgroundMid, Color.appBackgroundEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        goalsPreviewCard
                        adaptiveCaloriesCard
                        goalAndGenderCard
                        activityCard
                        bodyMetricsCard
                        customGoalsCard
                    }
                    .padding()
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("Goals & Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        if let snap = goalSnapshot {
                            gender = snap.gender
                            age = snap.age
                            weight = snap.weight
                            height = snap.height
                            goal = snap.goal
                            activityLevel = snap.activityLevel
                            useCustomGoals = snap.useCustomGoals
                            customCalories = snap.customCalories
                            customProtein = snap.customProtein
                            macroRestriction = snap.macroRestriction
                            customFat = snap.customFat
                            customCarbs = snap.customCarbs
                            useAdaptiveCalories = snap.useAdaptiveCalories
                            adaptiveBaseCalories = snap.adaptiveBaseCalories
                            adaptiveWeekID = snap.adaptiveWeekID
                        }
                        isShowingGoalSettings = false
                    }
                    .foregroundColor(.appMuted)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        isShowingGoalSettings = false
                    }
                    .foregroundColor(.dataKcal)
                    .bold()
                }
            }
            .alert("Keep your own targets?", isPresented: $isAskingAboutCustomGoals) {
                Button("Keep \(Int(customCalories)) kcal · \(Int(customProtein)) g", role: .cancel) {
                    keepsCustomGoalsThisVisit = true
                }
                Button("Use the formula") {
                    useCustomGoals = false
                }
            } message: {
                Text("Your own targets are on, so this change does not move them. The formula would set \(Int(recommendedCalories)) kcal and \(Int(recommendedProtein)) g protein.")
            }
            .onAppear {
                keepsCustomGoalsThisVisit = false
                goalSnapshot = GoalSnapshot(
                    gender: gender, age: age, weight: weight, height: height,
                    goal: goal, activityLevel: activityLevel,
                    useCustomGoals: useCustomGoals,
                    customCalories: customCalories, customProtein: customProtein,
                    macroRestriction: macroRestriction,
                    customFat: customFat, customCarbs: customCarbs,
                    useAdaptiveCalories: useAdaptiveCalories,
                    adaptiveBaseCalories: adaptiveBaseCalories,
                    adaptiveWeekID: adaptiveWeekID
                )
            }
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
        .presentationDetents([.large])
    }

    // MARK: - Preview Card

    var goalsPreviewCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("LIVE TARGET")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.dataKcal)
                        .tracking(1)

                    Text("\(Int(selectedCalories)) kcal")
                        .font(.system(size: 34, weight: .black))
                        .foregroundColor(.appText)

                    Text("\(Int(selectedProtein))g protein")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(.dataProtein)
                }

                Spacer()

                Text(previewBadgeText)
                    .font(.caption)
                    .fontWeight(.heavy)
                    .foregroundColor(.appText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.appText.opacity(0.12)))
            }

            HStack(spacing: 10) {
                goalsPreviewMiniStat(title: "BMR", value: "\(Int(bmr))")
                goalsPreviewMiniStat(title: "Maintain", value: "\(Int(maintenanceCalories))")
                goalsPreviewMiniStat(title: "Week", value: "x\(String(format: "%.3g", selectedActivity.multiplier))")
            }

            Text(previewExplanation)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.appMuted)
                .lineSpacing(3)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(Color.appElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }

    // MARK: - Goal & Gender

    var goalAndGenderCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                sectionTitle("Goal")
                Spacer()
                liveTargetBadge
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                goalButton(title: "Cut", subtitle: "Lose fat", key: "Lose Weight")
                goalButton(title: "Recomp", subtitle: "Lean + muscle", key: "Recomp")
                goalButton(title: "Maintain", subtitle: "Hold shape", key: "Maintain")
                goalButton(title: "Build", subtitle: "Gain muscle", key: "Build Muscle")
            }

            Divider()
                .background(Color.appBorder)

            sectionTitle("Body formula")

            HStack(spacing: 10) {
                genderButton("Male")
                genderButton("Female")
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - Activity

    var activityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionTitle("Normal week")

                Spacer()

                liveTargetBadge
            }

            Text(isAdaptiveActive
                 ? "The adaptive target sets your calories now, from your diary and the scale. This only counts again if you turn it off."
                 : "Pick your normal week, not your best week. Calories update instantly.")
                .font(.caption2)
                .foregroundColor(.appMuted)

            VStack(spacing: 10) {
                ForEach(activityOptions) { option in
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            calculatorDidChange()
                            activityLevel = option.key
                        }
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(activityLevel == option.key ? Color.appText.opacity(0.14) : Color.appSurface)

                                Image(systemName: activityIcon(for: option.key))
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundColor(activityLevel == option.key ? .appText : .appMuted)
                            }
                            .frame(width: 38, height: 38)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(option.title)
                                    .font(.subheadline)
                                    .fontWeight(.heavy)
                                    .foregroundColor(.appText)

                                Text(option.subtitle)
                                    .font(.caption)
                                    .foregroundColor(.appMuted)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 3) {
                                Text("x\(String(format: "%.3g", option.multiplier))")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(activityLevel == option.key ? .appText : .appMuted)

                                Text("\(Int(caloriesForActivity(option.key))) kcal")
                                    .font(.caption2)
                                    .fontWeight(.heavy)
                                    .foregroundColor(activityLevel == option.key ? .appText : .appMuted)
                            }
                        }
                        .padding(13)
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(activityLevel == option.key ? Color.appText.opacity(0.10) : Color.appSurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(activityLevel == option.key ? Color.appText.opacity(0.26) : Color.appBorder, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - Body Metrics (in Goal Settings)

    var bodyMetricsCard: some View {
        VStack(spacing: 14) {
            HStack {
                sectionTitle("Your numbers")
                Spacer()
                liveTargetBadge
            }

            HStack {
                Text("Hold +/- for faster changes")
                    .font(.caption2)
                    .foregroundColor(.appMuted)
                Spacer()
            }

            MetricStepperCard(
                title: "Age",
                value: Binding(
                    get: { Double(age) },
                    set: {
                        calculatorDidChange()
                        age = Int($0.rounded())
                    }
                ),
                unit: "years",
                range: 10...100,
                step: 1,
                decimals: 0
            )

            MetricStepperCard(
                title: "Weight",
                value: Binding(
                    get: { weight },
                    set: {
                        calculatorDidChange()
                        weight = $0
                    }
                ),
                unit: "kg",
                range: 40...150,
                step: 0.5,
                decimals: 1
            )

            MetricStepperCard(
                title: "Height",
                value: Binding(
                    get: { height },
                    set: {
                        calculatorDidChange()
                        height = $0
                    }
                ),
                unit: "cm",
                range: 140...220,
                step: 1,
                decimals: 0
            )
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - Custom Goals

    var customGoalsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(isOn: $useCustomGoals) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Set custom goals")
                        .font(.headline)
                        .fontWeight(.heavy)
                        .foregroundColor(.appText)

                    Text("Override the recommendation if you already know your targets.")
                        .font(.caption)
                        .foregroundColor(.appMuted)
                }
            }
            .tint(.dataKcal)
            .onChange(of: useCustomGoals) { _, newValue in
                if newValue {
                    if customCalories == 0 {
                        customCalories = recommendedCalories
                    }
                    if customProtein == 0 {
                        customProtein = recommendedProtein
                    }
                }
            }

            if useCustomGoals {
                HStack(spacing: 12) {
                    if isAdaptiveActive {
                        computedGoalField(title: "Calories · adaptive", value: adaptiveBaseCalories, unit: "kcal", color: .dataKcal)
                    } else {
                        editableGoalField(title: "Calories", value: $customCalories, unit: "kcal", color: .dataKcal)
                    }
                    editableGoalField(title: "Protein", value: $customProtein, unit: "g", color: .dataProtein)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))

                macroRestrictionSection
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    var macroRestrictionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MACRO SPLIT")
                .font(.system(size: 10, weight: .heavy))
                .foregroundColor(.appMuted)
                .tracking(0.8)

            HStack(spacing: 6) {
                restrictionButton(title: "Auto", value: "none")
                restrictionButton(title: "Set Fat", value: "fat")
                restrictionButton(title: "Set Carbs", value: "carbs")
            }

            if macroRestriction != "none" {
                let proteinCal = customProtein * 4
                let remainingCal = max(0, macroCalories - proteinCal)

                if macroRestriction == "fat" {
                    HStack(spacing: 12) {
                        editableGoalField(title: "Fat", value: $customFat, unit: "g", color: .dataFat)
                        computedGoalField(title: "Carbs", value: autoCarbs, unit: "g", color: .dataCarbs)
                    }

                    macroCalorieSummary(
                        proteinCal: proteinCal,
                        fatCal: customFat * 9,
                        carbsCal: autoCarbs * 4,
                        remaining: remainingCal
                    )
                } else {
                    HStack(spacing: 12) {
                        computedGoalField(title: "Fat", value: autoFat, unit: "g", color: .dataFat)
                        editableGoalField(title: "Carbs", value: $customCarbs, unit: "g", color: .dataCarbs)
                    }

                    macroCalorieSummary(
                        proteinCal: proteinCal,
                        fatCal: autoFat * 9,
                        carbsCal: customCarbs * 4,
                        remaining: remainingCal
                    )
                }
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    /// the calories the macro split works from: the adaptive base when it is on, the custom calories otherwise
    var macroCalories: Double {
        isAdaptiveActive ? adaptiveBaseCalories : customCalories
    }

    var autoCarbs: Double {
        NutritionCalculator.macroTargets(calories: macroCalories, protein: customProtein, restriction: "fat", customFat: customFat).carbs
    }

    var autoFat: Double {
        NutritionCalculator.macroTargets(calories: macroCalories, protein: customProtein, restriction: "carbs", customCarbs: customCarbs).fat
    }

    // MARK: - Goal Settings Components

    func restrictionButton(title: String, value: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                // start a fixed macro from today's automatic split, so the home bars never jump to zero
                let auto = NutritionCalculator.macroTargets(calories: macroCalories, protein: customProtein)
                if value == "fat" && customFat <= 0 { customFat = auto.fat.rounded() }
                if value == "carbs" && customCarbs <= 0 { customCarbs = auto.carbs.rounded() }
                macroRestriction = value
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(macroRestriction == value ? .appText : .appMuted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    Capsule().fill(macroRestriction == value ? Color.appText.opacity(0.12) : Color.appElevated)
                )
                .overlay(Capsule().stroke(macroRestriction == value ? Color.appText.opacity(0.26) : Color.appBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    func computedGoalField(title: String, value: Double, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(color)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(Int(value.rounded()))")
                    .font(.title3)
                    .fontWeight(.heavy)
                    .foregroundColor(.appText)

                Text(unit)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.appMuted)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ForgeMetricPlate(tint: color, cornerRadius: 16))
    }

    func macroCalorieSummary(proteinCal: Double, fatCal: Double, carbsCal: Double, remaining: Double) -> some View {
        let total = proteinCal + fatCal + carbsCal
        let overflow = total > customCalories + 1

        let split = HStack(spacing: 0) {
            macroBar(label: "P", cal: proteinCal, total: customCalories, color: .dataProtein)
            macroBar(label: "F", cal: fatCal, total: customCalories, color: .dataFat)
            macroBar(label: "C", cal: carbsCal, total: customCalories, color: .dataCarbs)
        }
        .frame(height: 22)
        .clipShape(Capsule())

        // each macro glows in its own colour: a blurred copy of the split, without letters, lies under it
        let glow = HStack(spacing: 0) {
            macroBar(label: "P", cal: proteinCal, total: customCalories, color: .dataProtein, isGlow: true)
            macroBar(label: "F", cal: fatCal, total: customCalories, color: .dataFat, isGlow: true)
            macroBar(label: "C", cal: carbsCal, total: customCalories, color: .dataCarbs, isGlow: true)
        }
        .frame(height: 22)
        .clipShape(Capsule())
        .blur(radius: 7)
        .opacity(0.7)
        .allowsHitTesting(false)

        return split
            .background(glow)
            .overlay(
                HStack {
                    Spacer()
                    Text(overflow ? "over budget" : "\(Int(customCalories)) kcal")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(overflow ? .dataOver : .appText.opacity(0.7))
                        .padding(.trailing, 8)
                }
            )
    }

    func macroBar(label: String, cal: Double, total: Double, color: Color, isGlow: Bool = false) -> some View {
        let fraction = total > 0 ? max(0.05, cal / total) : 0.33
        return Rectangle()
            .fill(color.opacity(isGlow ? 1 : 0.55))
            .frame(maxWidth: .infinity)
            .frame(width: nil)
            .overlay(
                Text(label)
                    .font(.system(size: 9, weight: .black))
                    .foregroundColor(.appText)
                    .opacity(isGlow ? 0 : 1)
            )
            .layoutPriority(fraction)
    }

    var liveTargetBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 10, weight: .black))
                .foregroundColor(.dataKcal)

            Text("\(Int(selectedCalories)) kcal · \(Int(selectedProtein))g")
                .font(.caption2)
                .fontWeight(.heavy)
                .foregroundColor(.appText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.appText.opacity(0.08)))
    }

    func goalsPreviewMiniStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .heavy))
                .foregroundColor(.appMuted)
                .tracking(0.7)

            Text(value)
                .font(.system(size: 15, weight: .black))
                .foregroundColor(.appText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.appSurface))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
    }

    func caloriesForActivity(_ activityKey: String) -> Double {
        NutritionCalculator.recommendedCalories(
            gender: gender,
            age: age,
            weight: weight,
            height: height,
            activityLevel: activityKey,
            goal: goal
        )
    }

    /// Goal, activity and body numbers feed the formula. With own targets on they used to switch them off
    /// silently (a tap on "Recomp" turned 160 g of protein into 210 g); now the person is asked once per visit.
    func calculatorDidChange() {
        guard useCustomGoals, !keepsCustomGoalsThisVisit, !isAskingAboutCustomGoals else { return }
        isAskingAboutCustomGoals = true
    }

    func goalButton(title: String, subtitle: String, key: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                calculatorDidChange()
                goal = key
            }
        } label: {
            VStack(spacing: 5) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.heavy)
                Text(subtitle)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .opacity(0.7)
            }
            .foregroundColor(goal == key ? .appText : .appMuted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(goal == key ? Color.appText.opacity(0.12) : Color.appSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(goal == key ? Color.appText.opacity(0.26) : Color.appBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    func genderButton(_ value: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                calculatorDidChange()
                gender = value
            }
        } label: {
            Text(value)
                .font(.headline)
                .fontWeight(.heavy)
                .foregroundColor(gender == value ? .appText : .appMuted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(gender == value ? Color.appText.opacity(0.12) : Color.appSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(gender == value ? Color.appText.opacity(0.26) : Color.appBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    func editableGoalField(title: String, value: Binding<Double>, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(color)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                TextField("0", value: value, format: .number)
                    .keyboardType(.decimalPad)
                    .font(.title3)
                    .fontWeight(.heavy)
                    .foregroundColor(.appText)
                    .multilineTextAlignment(.leading)

                Text(unit)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.appMuted)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity)
        .background(ForgeMetricPlate(tint: color, cornerRadius: 16))
    }

    func activityIcon(for key: String) -> String {
        switch key {
        case "Sedentary":
            return "chair"
        case "Light":
            return "figure.walk"
        case "Moderate":
            return "figure.run"
        default:
            return "flame.fill"
        }
    }
}
