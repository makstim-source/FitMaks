import SwiftUI

enum DailyGoalBreakdownSection {
    case calories
    case protein
    case steps
    case carbs
    case fat

    var title: String {
        switch self {
        case .calories:
            return "Calories"
        case .protein:
            return "Protein"
        case .steps:
            return "Steps"
        case .carbs:
            return "Carbs"
        case .fat:
            return "Fat"
        }
    }
}

struct DailyCalorieBreakdownSheet: View {
    var entries: [FoodEntry]
    var selectedDate: Date
    var section: DailyGoalBreakdownSection
    var dayMode: DayMode
    var trainingCalories: Double
    var baseCalories: Double
    var calorieBonus: Double
    var targetCalories: Double
    var consumedCalories: Double
    var baseProtein: Double
    var proteinBonus: Double
    var targetProtein: Double
    var consumedProtein: Double
    var baseCarbs: Double
    var targetCarbs: Double
    var consumedCarbs: Double
    var targetFat: Double
    var consumedFat: Double
    var actualSteps: Double
    var uploadedSteps: Double
    var stepBonus: Double
    var targetSteps: Double
    /// fewer logged calories than this don't count as on target (0 for days under the rules before 1.5)
    var calorieFloor: Double = 0

    @Environment(\.dismiss) private var dismiss

    private var usesRevisedRules: Bool { AppRules.usesRevisedRules(on: selectedDate) }

    private var estimatedBurn: Double { DayProgressEngine.estimatedWorkoutBurn(for: dayMode) }

    private var modeName: String {
        switch dayMode {
        case .cardio: return "cardio"
        case .gym: return "strength"
        case .cardioGym: return "cardio + strength"
        case .chill: return "rest"
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 6) {
                            Text(DateFormatter.shortDate.string(from: selectedDate))
                                .font(.headline)
                                .foregroundColor(.appText)

                            Text(dayMode.rawValue)
                                .font(.caption.bold())
                                .foregroundColor(.appMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 20).fill(Color.appElevated))

                        switch section {
                        case .calories:
                            caloriesSection
                        case .protein:
                            proteinSection
                        case .steps:
                            stepsSection
                        case .carbs:
                            carbsSection
                        case .fat:
                            fatSection
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(section.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.appText)
                    .bold()
                }
            }
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
    }

    var caloriesSection: some View {
        VStack(spacing: 16) {
            goalCard(
                title: "CALORIES",
                unit: "kcal",
                base: baseCalories,
                bonus: calorieBonus,
                target: targetCalories,
                consumed: consumedCalories,
                accentColor: .dataKcal,
                isMinimumGoal: false,
                minimum: calorieFloor
            )

            VStack(alignment: .leading, spacing: 6) {
                if dayMode != .chill {
                    if trainingCalories > 0 {
                        Text("Workout burned \(Int(trainingCalories)) kcal. ShapeForge counts 70% of it (+\(Int(calorieBonus.rounded())) kcal): watches tend to overestimate burn, and part of that time would have burned calories anyway.")
                    } else if usesRevisedRules {
                        Text("No workout logged for this day, so ShapeForge assumes a typical \(modeName) session of \(Int(estimatedBurn)) kcal and counts 70% of it, the same as a logged one. Add the workout screenshot to count the real burn.")
                    } else {
                        Text("No workout was logged for this day, so it used a typical \(modeName) session of \(Int(estimatedBurn)) kcal in full, as the rules before 12 Dec 2026 did.")
                    }
                }

                if calorieFloor > 0 {
                    Text("The day counts as on target from \(Int(calorieFloor.rounded())) kcal logged, 70% of your base, so a half-logged day is not a win.")
                }
            }
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.appMuted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)

            foodEntriesSection(title: "Food calories")
        }
    }

    var proteinSection: some View {
        VStack(spacing: 16) {
            goalCard(
                title: "PROTEIN",
                unit: "g",
                base: baseProtein,
                bonus: proteinBonus,
                target: targetProtein,
                consumed: consumedProtein,
                accentColor: .dataProtein,
                isMinimumGoal: true
            )

            foodEntriesSection(title: "Protein sources")
        }
    }

    var stepsSection: some View {
        VStack(spacing: 16) {
            stepsGoalCard
        }
    }

    var carbsSection: some View {
        let fuelBonus = max(targetCarbs - baseCarbs, 0)
        let burnZone = max(min(baseCarbs * 0.7, targetCarbs), 0)
        let isOver = consumedCarbs > targetCarbs
        let valueColor: Color = isOver ? .dataOver : .appText
        let statusText: String = isOver ? "\(Int(consumedCarbs - targetCarbs)) g over cap" : "\(Int(max(targetCarbs - consumedCarbs, 0))) g room left"

        return VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("CARBS")
                        .font(.caption.bold())
                        .foregroundColor(.dataCarbs)

                    Spacer()

                    Text(statusText)
                        .font(.caption.bold())
                        .foregroundColor(isOver ? .dataOver : .appMuted)
                }

                VStack(spacing: 10) {
                    goalRow("Rest-day base", value: baseCarbs, unit: "g", color: .appText)
                    goalRow("Low-burn zone", value: burnZone, unit: "g", color: .appText)
                    goalRow("\(dayMode.rawValue) fuel room", value: fuelBonus, unit: "g", color: fuelBonus > 0 ? .appText : .appMuted, prefix: fuelBonus > 0 ? "+" : "")
                    Divider().background(Color.appBorder)
                    goalRow("Today cap", value: targetCarbs, unit: "g", color: .dataCarbs)
                    goalRow("Logged", value: consumedCarbs, unit: "g", color: valueColor)
                    goalRow(isOver ? "Over cap" : "Room left", value: abs(targetCarbs - consumedCarbs), unit: "g", color: valueColor)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Carbs work as a fuel ceiling, not a target you must finish.")
                    Text("On chill days, staying closer to the base keeps the day lighter. On cardio days, the cap expands so training can use more carbs without making the whole day feel wrong.")

                    VStack(alignment: .leading, spacing: 8) {
                        legendRow(title: "Low", detail: "lighter day", description: "Good for a rest day when you want to keep carbs very low.")
                        legendRow(title: "Base", detail: "inside base", description: "You are inside your normal carb range for a regular day.")
                        if fuelBonus > 0 {
                            legendRow(title: "Fuel", detail: "using bonus", description: "You are using extra carbs unlocked by training.")
                        }
                        legendRow(title: "Over", detail: "past cap", description: "You went above today's carb limit.", isOver: true)
                    }
                }
                .font(.caption)
                .foregroundColor(.appMuted)
                .lineSpacing(3)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.appSurface))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isOver ? Color.dataOver.opacity(0.35) : Color.appBorder, lineWidth: 1)
            )

            foodEntriesSection(title: "Carb sources")
        }
    }

    var fatSection: some View {
        let lowerBound = max(targetFat * 0.85, targetFat - 8)
        let upperBound = max(targetFat * 1.15, lowerBound + 6)
        let isAbove = consumedFat > upperBound
        let valueColor: Color = isAbove ? .dataOver : .appText
        let statusText: String
        if consumedFat < lowerBound {
            statusText = "\(Int(lowerBound - consumedFat)) g below zone"
        } else if consumedFat > upperBound {
            statusText = "\(Int(consumedFat - upperBound)) g above zone"
        } else {
            statusText = "inside support zone"
        }

        return VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("FAT")
                        .font(.caption.bold())
                        .foregroundColor(.dataFat)

                    Spacer()

                    Text(statusText)
                        .font(.caption.bold())
                        .foregroundColor(isAbove ? .dataOver : .appMuted)
                }

                VStack(spacing: 10) {
                    goalRow("Support floor", value: lowerBound, unit: "g", color: .appText)
                    goalRow("Comfort ceiling", value: upperBound, unit: "g", color: .appText)
                    Divider().background(Color.appBorder)
                    goalRow("Center target", value: targetFat, unit: "g", color: .dataFat)
                    goalRow("Logged", value: consumedFat, unit: "g", color: valueColor)
                    goalRow(consumedFat < lowerBound ? "Still needed" : (consumedFat > upperBound ? "Above zone" : "Buffer left"), value: consumedFat < lowerBound ? (lowerBound - consumedFat) : (consumedFat > upperBound ? (consumedFat - upperBound) : (upperBound - consumedFat)), unit: "g", color: valueColor)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Fat is shown as a comfort zone, not a race to max out.")
                    Text("Too low means the day may be under-fueled. Too high usually means calories are getting dense fast. The sweet spot is the highlighted zone on the bar.")

                    VStack(alignment: .leading, spacing: 8) {
                        legendRow(title: "Low", detail: "Below Floor", description: "Fat is a bit too low for a well-supported day.")
                        legendRow(title: "In range", detail: "Support Zone", description: "This is the sweet spot for a balanced day.")
                        legendRow(title: "High", detail: "Above Zone", description: "Fat is getting dense and can push calories up fast.", isOver: true)
                    }
                }
                .font(.caption)
                .foregroundColor(.appMuted)
                .lineSpacing(3)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.appSurface))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isAbove ? Color.dataOver.opacity(0.35) : Color.appBorder, lineWidth: 1)
            )

            foodEntriesSection(title: "Fat sources")
        }
    }

    func goalCard(title: String, unit: String, base: Double, bonus: Double, target: Double, consumed: Double, accentColor: Color, isMinimumGoal: Bool, minimum: Double = 0) -> some View {
        let remaining = target - consumed
        // over a limit is the only state with a colour; a protein goal (a minimum) is never "over"
        let isOverLimit = !isMinimumGoal && remaining < 0
        let valueColor: Color = isOverLimit ? .dataOver : .appText
        let statusText = statusText(remaining: remaining, unit: unit, isMinimumGoal: isMinimumGoal)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.caption.bold())
                    .foregroundColor(accentColor)

                Spacer()

                Text(statusText)
                    .font(.caption.bold())
                    .foregroundColor(isOverLimit ? .dataOver : .appMuted)
            }

            VStack(spacing: 10) {
                goalRow("Base goal", value: base, unit: unit, color: .appText)
                goalRow("\(dayMode.rawValue) bonus", value: bonus, unit: unit, color: bonus > 0 ? .appText : .appMuted, prefix: bonus > 0 ? "+" : "")
                Divider().background(Color.appBorder)
                goalRow("Today target", value: target, unit: unit, color: accentColor)
                if minimum > 0 {
                    goalRow("Minimum to count", value: minimum, unit: unit, color: consumed >= minimum ? .appMuted : .appText)
                }
                goalRow("Logged", value: consumed, unit: unit, color: valueColor)
                goalRow(statusRowTitle(remaining: remaining, isMinimumGoal: isMinimumGoal), value: abs(remaining), unit: unit, color: valueColor)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.appSurface))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(isOverLimit ? Color.dataOver.opacity(0.35) : Color.appBorder, lineWidth: 1)
        )
    }

    var stepsGoalCard: some View {
        let countedBaseSteps = max(actualSteps, uploadedSteps)
        let effectiveSteps = countedBaseSteps + stepBonus
        let minimumSteps = AppRules.completionMinimum(for: targetSteps)
        let missingSteps = max(minimumSteps - effectiveSteps, 0)
        let isClosed = missingSteps <= 0
        let statusText = isClosed ? "steps closed" : "\(Int(missingSteps)) steps short"

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("STEPS")
                    .font(.caption.bold())
                    .foregroundColor(.dataSteps)

                Spacer()

                Text(statusText)
                    .font(.caption.bold())
                    .foregroundColor(.appMuted)
            }

            VStack(spacing: 10) {
                goalRow("Health steps", value: actualSteps, unit: "steps", color: .appText)
                goalRow("Uploaded workout steps", value: uploadedSteps, unit: "steps", color: uploadedSteps > 0 ? .appText : .appMuted)
                goalRow("Best available base", value: countedBaseSteps, unit: "steps", color: .appText)
                goalRow("\(dayMode.rawValue) credit", value: stepBonus, unit: "steps", color: stepBonus > 0 ? .appText : .appMuted, prefix: stepBonus > 0 ? "+" : "")
                Divider().background(Color.appBorder)
                goalRow("Counted steps", value: effectiveSteps, unit: "steps", color: .appText)
                goalRow("Daily target", value: targetSteps, unit: "steps", color: .dataSteps)
                goalRow("3% grace minimum", value: minimumSteps, unit: "steps", color: .appMuted)
                goalRow("Still needed", value: missingSteps, unit: "steps", color: missingSteps > 0 ? .appText : .appMuted)
            }

            if stepBonus > 0 && dayMode == .cardio {
                Text("Cardio whose screenshot shows no steps (bike, swim, row, court sports without a step count) adds a 5k step credit, the same as the gym.")
                    .font(.caption)
                    .foregroundColor(.appMuted)
                    .lineSpacing(3)
            } else if stepBonus > 0 {
                Text("Gym adds a 5k step credit, so a strength day can still close the 10k movement goal without pretending you walked more.")
                    .font(.caption)
                    .foregroundColor(.appMuted)
                    .lineSpacing(3)
            }

            if uploadedSteps > actualSteps {
                Text("Workout screenshots act as provisional steps while Apple Health catches up. When Health later shows a higher number, ShapeForge uses that instead so the day is not double-counted.")
                    .font(.caption)
                    .foregroundColor(.appMuted)
                    .lineSpacing(3)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.appSurface))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }

    func statusText(remaining: Double, unit: String, isMinimumGoal: Bool) -> String {
        if isMinimumGoal {
            return remaining > 0 ? "\(Int(remaining)) \(unit) short" : "\(Int(abs(remaining))) \(unit) over target"
        }

        return remaining < 0 ? "\(Int(abs(remaining))) \(unit) over" : "\(Int(remaining)) \(unit) left"
    }

    func statusRowTitle(remaining: Double, isMinimumGoal: Bool) -> String {
        if isMinimumGoal {
            return remaining > 0 ? "Missing" : "Above target"
        }

        return remaining < 0 ? "Over" : "Left"
    }

    func goalRow(_ title: String, value: Double, unit: String, color: Color, prefix: String = "") -> some View {
        HStack {
            Text(title)
                .foregroundColor(.appMuted)

            Spacer()

            Text("\(prefix)\(Int(value)) \(unit)")
                .bold()
                .foregroundColor(color)
        }
        .font(.subheadline)
    }

    /// zone legend: zones are neutral, only "over" is red
    func legendRow(title: String, detail: String, description: String, isOver: Bool = false) -> some View {
        return HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(.caption2)
                .fontWeight(.black)
                .foregroundColor(isOver ? .dataOver : .appText)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(isOver ? Color.dataOver.opacity(0.14) : Color.appText.opacity(0.10)))
                .lineLimit(1)
                .frame(width: 90, alignment: .center)

            VStack(alignment: .leading, spacing: 3) {
                Text(detail)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.appText)

                Text(description)
                    .font(.caption2)
                    .foregroundColor(.appMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isOver ? Color.dataOver.opacity(0.18) : Color.appBorder, lineWidth: 1)
                )
        )
    }

    var emptyFoodState: some View {
        VStack(spacing: 12) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 42))
                .foregroundColor(.appMuted.opacity(0.5))

            Text("No food entries for this day")
                .font(.subheadline.bold())
                .foregroundColor(.appText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.appSurface))
    }

    func foodEntriesSection(title: String) -> some View {
        Group {
            if entries.isEmpty {
                emptyFoodState
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(title)
                        .font(.caption.bold())
                        .foregroundColor(.appMuted)

                    ForEach(entries.sorted { ($0.createdAt ?? $0.date) > ($1.createdAt ?? $1.date) }) { entry in
                        foodEntryCard(entry)
                    }
                }
            }
        }
    }

    func foodEntryCard(_ entry: FoodEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if let image = entry.uiImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.name)
                        .font(.subheadline)
                        .bold()
                        .foregroundColor(.appText)

                    Text("\(Int(entry.calories)) kcal • \(Int(entry.protein))g protein • \(Int(entry.carbs))g carbs • \(Int(entry.fat))g fat")
                        .font(.caption)
                        .foregroundColor(.appMuted)
                }

                Spacer()
            }

            let ingredients = fillMissingMacros(parseIngredientBreakdown(entry.ingredients), totalCarbs: entry.carbs, totalFat: entry.fat)
            let showCF = ingredients.contains { (Double($0.carbs) ?? 0) > 0 || (Double($0.fat) ?? 0) > 0 }
            if !ingredients.isEmpty {
                VStack(spacing: 6) {
                    ForEach(ingredients.prefix(4)) { ingredient in
                        HStack(spacing: 6) {
                            Text(ingredient.name)
                                .foregroundColor(.appText)
                                .lineLimit(1)
                                .layoutPriority(1)

                            Spacer(minLength: 4)

                            ingredientMacroLabel(ingredient, showCF: showCF)
                                .layoutPriority(2)
                        }
                        .font(.caption)
                    }
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.appSurface))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }

    private func ingredientMacroLabel(_ ing: ParsedIng, showCF: Bool) -> some View {
        return HStack(spacing: 4) {
            Text("\(ing.kcal) kcal")
                .foregroundColor(.dataKcal)
            Text("P \(ing.prot)g")
                .foregroundColor(.dataProtein)
            if showCF {
                Text("C \(ing.carbs)g")
                    .foregroundColor(.dataCarbs)
                Text("F \(ing.fat)g")
                    .foregroundColor(.dataFat)
            }
        }
        .font(.system(size: 10, weight: .heavy))
        .lineLimit(1)
        .fixedSize()
    }
}
