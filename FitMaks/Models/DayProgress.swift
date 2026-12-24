import Foundation

enum AppRules {
    static let caloriePerfectToleranceRatio: Double = 0.03
    static let completionToleranceRatio: Double = 0.03
    static let weeklyStreakTarget: Double = 7
    /// a day only counts as "on target" when at least this share of the base calories was logged
    static let calorieFloorRatio: Double = 0.7

    /// Day rules changed on 12.12.2026 (version 1.5). Days before it keep the old rules, so past results and streaks
    /// do not change: an estimated workout bonus counted in full, no calorie floor, no step credit for cardio.
    static let rulesRevisionDate: Date = {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 12
        return Calendar.current.date(from: components) ?? .distantPast
    }()

    /// `nil` means "today's rules", for targets that are not tied to a day.
    static func usesRevisedRules(on date: Date?, calendar: Calendar = .current) -> Bool {
        guard let date else { return true }
        return calendar.startOfDay(for: date) >= rulesRevisionDate
    }

    static func calorieFloor(forBase baseCalories: Double) -> Double {
        max(baseCalories * calorieFloorRatio, 0)
    }

    static var calorieGraceLabel: String { "+3% calorie grace" }
    static var completionGraceLabel: String { "3% grace" }

    static func calorieGrace(for target: Double) -> Double {
        max(target * caloriePerfectToleranceRatio, 0)
    }

    static func caloriePerfectLimit(for target: Double) -> Double {
        target + calorieGrace(for: target)
    }

    static func completionMinimum(for target: Double) -> Double {
        max(target * (1 - completionToleranceRatio), 0)
    }
}

struct DayTargets: Equatable {
    let baseCalories: Double
    let baseProtein: Double
    let calorieBonus: Double
    let proteinBonus: Double
    let stepBonus: Double
    let steps: Double
    /// fewer logged calories than this do not count as a calorie win (0 under the old rules)
    var calorieFloor: Double = 0

    var calories: Double { baseCalories + calorieBonus }
    var protein: Double { baseProtein + proteinBonus }
}

struct DayProgress: Equatable, Identifiable {
    let date: Date
    let consumed: Double
    let target: Double
    let mode: DayMode
    let protein: Double
    let proteinTarget: Double
    let steps: Double
    let uploadedSteps: Double
    let stepBonus: Double
    let stepTarget: Double
    let hasFood: Bool
    var calorieFloor: Double = 0

    var id: Date { date }
    var countedSteps: Double { max(steps, uploadedSteps) }
    var effectiveSteps: Double { countedSteps + stepBonus }

    var calorieGraceLimit: Double {
        AppRules.caloriePerfectLimit(for: target)
    }

    var proteinMinimum: Double {
        AppRules.completionMinimum(for: proteinTarget)
    }

    var stepMinimum: Double {
        AppRules.completionMinimum(for: stepTarget)
    }

    var calorieWin: Bool {
        hasFood && consumed > 0 && consumed >= calorieFloor && consumed <= calorieGraceLimit
    }

    var proteinWin: Bool {
        hasFood && protein >= proteinMinimum
    }

    var stepWin: Bool {
        effectiveSteps >= stepMinimum
    }

    var isPerfect: Bool {
        calorieWin && proteinWin && stepWin
    }

    func isPastDay(relativeTo now: Date = Date(), calendar: Calendar = .current) -> Bool {
        date < calendar.startOfDay(for: now)
    }

    func isPerfectPastDay(relativeTo now: Date = Date(), calendar: Calendar = .current) -> Bool {
        isPastDay(relativeTo: now, calendar: calendar) && isPerfect
    }
}

/// What a calendar day says about its calories. A day that is not over yet gets no verdict until the limit is passed:
/// breakfast is not a failed day.
enum CalendarCalorieState: Equatable {
    /// nothing logged
    case empty
    /// food is there, but the day is still going on or has not come yet
    case open
    case onTarget
    case offTarget

    static func of(_ progress: DayProgress, now: Date = Date(), calendar: Calendar = .current) -> CalendarCalorieState {
        guard progress.hasFood else { return .empty }
        let today = calendar.startOfDay(for: now)
        let day = calendar.startOfDay(for: progress.date)
        guard day <= today else { return .open }
        if progress.calorieWin { return .onTarget }
        if day == today, progress.consumed <= progress.calorieGraceLimit { return .open }
        return .offTarget
    }
}

enum DayProgressEngine {
    static let defaultStepTarget: Double = 10_000
    static let gymStepBonus: Double = 5_000
    /// a logged cardio workout that leaves no steps behind (cycling, swimming, rowing) gets the same movement credit as the gym
    static let cardioStepBonus: Double = 5_000

    /// `date` picks the rules (see AppRules.rulesRevisionDate); `uploadedSteps` are steps read from the day's workout
    /// screenshots, which decide whether cardio needs a step credit.
    static func targets(
        baseCalories: Double,
        baseProtein: Double,
        mode: DayMode,
        trainingCalories: Double = 0,
        uploadedSteps: Double = 0,
        activityLevel: String = "Moderate",
        stepTarget: Double = defaultStepTarget,
        date: Date? = nil
    ) -> DayTargets {
        let revised = AppRules.usesRevisedRules(on: date)
        let bonuses = bonuses(
            for: mode,
            trainingCalories: trainingCalories,
            uploadedSteps: uploadedSteps,
            baseProtein: baseProtein,
            revised: revised
        )

        return DayTargets(
            baseCalories: baseCalories,
            baseProtein: baseProtein,
            calorieBonus: bonuses.calories,
            proteinBonus: bonuses.protein,
            stepBonus: bonuses.steps,
            steps: stepTarget,
            calorieFloor: revised ? AppRules.calorieFloor(forBase: baseCalories) : 0
        )
    }

    static func progress(
        date: Date,
        foodEntries: [FoodEntry],
        trainingCalories: Double = 0,
        mode: DayMode,
        baseCalories: Double,
        baseProtein: Double,
        steps: Double,
        uploadedSteps: Double = 0,
        activityLevel: String = "Moderate",
        stepTarget: Double = defaultStepTarget
    ) -> DayProgress {
        let consumed = foodEntries.reduce(0) { $0 + $1.calories }
        let protein = foodEntries.reduce(0) { $0 + $1.protein }

        return progress(
            date: date,
            consumedCalories: consumed,
            consumedProtein: protein,
            hasFood: !foodEntries.isEmpty,
            mode: mode,
            trainingCalories: trainingCalories,
            baseCalories: baseCalories,
            baseProtein: baseProtein,
            steps: steps,
            uploadedSteps: uploadedSteps,
            activityLevel: activityLevel,
            stepTarget: stepTarget
        )
    }

    static func progress(
        date: Date,
        consumedCalories: Double,
        consumedProtein: Double,
        hasFood: Bool,
        mode: DayMode,
        trainingCalories: Double = 0,
        baseCalories: Double,
        baseProtein: Double,
        steps: Double,
        uploadedSteps: Double = 0,
        activityLevel: String = "Moderate",
        stepTarget: Double = defaultStepTarget
    ) -> DayProgress {
        let targets = targets(
            baseCalories: baseCalories,
            baseProtein: baseProtein,
            mode: mode,
            trainingCalories: trainingCalories,
            uploadedSteps: uploadedSteps,
            activityLevel: activityLevel,
            stepTarget: stepTarget,
            date: date
        )

        return DayProgress(
            date: date,
            consumed: consumedCalories,
            target: targets.calories,
            mode: mode,
            protein: consumedProtein,
            proteinTarget: targets.protein,
            steps: steps,
            uploadedSteps: uploadedSteps,
            stepBonus: targets.stepBonus,
            stepTarget: targets.steps,
            hasFood: hasFood,
            calorieFloor: targets.calorieFloor
        )
    }

    static func currentPerfectStreak(
        in days: [DayProgress],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        var count = 0

        for day in days.sorted(by: { $0.date > $1.date }) {
            if calendar.isDate(day.date, inSameDayAs: now) && !day.isPerfect {
                continue
            }

            if day.isPerfect {
                count += 1
            } else {
                break
            }
        }

        return count
    }

    static func bestPerfectStreak(
        in days: [DayProgress],
        skipIncompleteToday: Bool = false,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        var best = 0
        var current = 0

        for day in days.sorted(by: { $0.date < $1.date }) {
            if skipIncompleteToday && calendar.isDate(day.date, inSameDayAs: now) && !day.isPerfect {
                continue
            }

            if day.isPerfect {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
        }

        return best
    }

    static let workoutCalorieCreditRatio: Double = 0.7

    /// what a workout that was not logged is assumed to burn
    static func estimatedWorkoutBurn(for mode: DayMode) -> Double {
        switch mode {
        case .chill: return 0
        case .cardio: return 500
        case .gym: return 300
        case .cardioGym: return 600
        }
    }

    private static func bonuses(
        for mode: DayMode,
        trainingCalories: Double = 0,
        uploadedSteps: Double = 0,
        baseProtein: Double = 0,
        revised: Bool = true
    ) -> (calories: Double, protein: Double, steps: Double) {
        guard mode != .chill else { return (0, 0, 0) }

        // A logged workout is credited at 70% of its burn. Since 1.5 an estimated one is credited the same way,
        // so not logging a workout never earns more than logging it.
        let calorieBonus: Double
        if trainingCalories > 0 {
            calorieBonus = trainingCalories * workoutCalorieCreditRatio
        } else {
            calorieBonus = estimatedWorkoutBurn(for: mode) * (revised ? workoutCalorieCreditRatio : 1)
        }

        switch mode {
        case .chill:
            return (0, 0, 0)
        case .cardio:
            // Only a cardio workout that was actually logged and left no steps (bike, padel, swimming) earns the
            // movement credit. Picking the Cardio mode alone never adds steps.
            let stepCredit = revised && trainingCalories > 0 && uploadedSteps <= 0 ? cardioStepBonus : 0
            return (calorieBonus, baseProtein * 0.05, stepCredit)
        case .gym:
            return (calorieBonus, baseProtein * 0.10, gymStepBonus)
        case .cardioGym:
            return (calorieBonus, baseProtein * 0.12, gymStepBonus)
        }
    }
}
