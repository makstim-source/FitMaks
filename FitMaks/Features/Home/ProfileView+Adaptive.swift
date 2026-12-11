import SwiftUI

// MARK: - Adaptive calorie target in Goals & Data
extension ProfileView {
    var previewBadgeText: String {
        if isAdaptiveActive { return "ADAPTIVE" }
        return useCustomGoals ? "CUSTOM" : goalBadgeText
    }

    var previewBadgeColor: Color {
        if isAdaptiveActive { return .neonGreen }
        return useCustomGoals ? neonPurple : goalBadgeColor
    }

    var previewExplanation: String {
        if isAdaptiveActive {
            return "Adaptive target: set from your diary and your weigh-ins, \(adjustmentText) for your goal. Training days add their workout bonus on top."
        }
        if useAdaptiveCalories {
            let source = useCustomGoals ? "your custom calories set" : "the formula sets"
            return "The adaptive target is still learning. Until it has enough data, \(source) the base."
        }
        if useCustomGoals {
            return "Custom goals are on, so ShapeForge will use your manual calorie and protein targets."
        }
        return "\(selectedActivity.title) · \(adjustmentText) · \(proteinDetail)"
    }

    var adaptiveCaloriesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(isOn: $useAdaptiveCalories) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Adaptive target")
                        .font(.headline)
                        .fontWeight(.heavy)
                        .foregroundColor(.appText)

                    Text("Learns your real burn from what you log and what the scale says. Updates once a week, by up to 200 kcal.")
                        .font(.caption)
                        .foregroundColor(.appMuted)
                }
            }
            .tint(neonPurple)
            .accessibilityIdentifier("adaptiveCaloriesToggle")
            .onChange(of: useAdaptiveCalories) { _, isOn in
                if !isOn {
                    adaptiveBaseCalories = 0
                    adaptiveWeekID = ""
                }
            }

            if useAdaptiveCalories, let estimate = adaptiveEstimate {
                if estimate.isReady {
                    HStack(spacing: 10) {
                        goalsPreviewMiniStat(title: "Burn/day", value: "\(Int(estimate.dailySpend.rounded()))")
                        goalsPreviewMiniStat(title: "Weight/wk", value: signedKilograms(estimate.weeklyWeightChangeKg))
                        goalsPreviewMiniStat(title: "Aim", value: "\(Int(estimate.suggestedBase))")
                    }

                    Text(adaptiveReadyText(estimate))
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.appMuted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 8) {
                        adaptiveRequirementRow(
                            title: "Weigh-ins",
                            have: estimate.weighInDays,
                            need: AdaptiveCalories.minWeighIns
                        )
                        adaptiveRequirementRow(
                            title: "Spread over",
                            have: estimate.weighInSpanDays,
                            need: AdaptiveCalories.minWeighInSpanDays,
                            unit: "days"
                        )
                        adaptiveRequirementRow(
                            title: "Fully logged days",
                            have: estimate.loggedDays,
                            need: AdaptiveCalories.minLoggedDays
                        )
                    }

                    Text("Weigh in every few mornings, before breakfast. All of it counts from the last 4 weeks. Until there is enough, the base stays at \(Int(selectedCalories)) kcal.")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.appMuted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    func adaptiveReadyText(_ estimate: AdaptiveCalories.Estimate) -> String {
        let reading = "Last 4 weeks: \(Int(estimate.averageIntake.rounded())) kcal logged a day, weight \(signedKilograms(estimate.weeklyWeightChangeKg)) kg a week, so you burn about \(Int(estimate.dailySpend.rounded())) kcal a day, workouts included."
        guard isAdaptiveActive else {
            return reading
        }
        let gap = estimate.suggestedBase - adaptiveBaseCalories
        if abs(gap) < 10 {
            return "\(reading) Your base of \(Int(adaptiveBaseCalories)) kcal matches it."
        }
        return "\(reading) Base \(Int(adaptiveBaseCalories)) kcal now, moving toward \(Int(estimate.suggestedBase)) by up to \(Int(AdaptiveCalories.maxWeeklyStep)) kcal a week."
    }

    /// "2 of 4" while short of what the estimate needs, just the count once there
    func adaptiveRequirementRow(title: String, have: Int, need: Int, unit: String = "") -> some View {
        let isDone = have >= need
        let count = isDone ? "\(have)" : "\(have) of \(need)"
        let value = unit.isEmpty ? count : "\(count) \(unit)"
        return HStack(spacing: 10) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle.dashed")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(isDone ? .neonGreen : .appMuted)

            Text(title)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.appText)

            Spacer()

            Text(value)
                .font(.subheadline)
                .fontWeight(.heavy)
                .foregroundColor(isDone ? .appText : .appMuted)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.appSurface))
    }

    func signedKilograms(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == 0 { return "0.00" }
        return String(format: "%+.2f", rounded)
    }
}
