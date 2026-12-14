//
//  RulesRevisionTests.swift
//  FitMaksTests
//
//  Day rules from 12.12.2026 (1.5): estimated workout bonus at 70%, a calorie floor, a step credit for cardio
//  without steps; custom macros on the home bars; the adaptive calorie target; duplicate workouts; weigh-ins.
//

import Foundation
import Testing
@testable import FitMaks

struct RulesRevisionTests {
    private let calendar = Calendar.current

    private func day(_ year: Int, _ month: Int, _ dayOfMonth: Int, hour: Int = 12) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: dayOfMonth, hour: hour)))
    }

    // MARK: - Rules revision date

    @Test func rulesRevisionStartsOnTwelfthOfDecember() throws {
        #expect(AppRules.usesRevisedRules(on: try day(2026, 12, 12, hour: 0)))
        #expect(!AppRules.usesRevisedRules(on: try day(2026, 12, 11, hour: 23)))
        #expect(AppRules.usesRevisedRules(on: nil))
    }

    @Test func revisedRulesCreditEstimatedWorkoutAtSeventyPercent() throws {
        let date = try day(2026, 12, 12)
        let cardio = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, date: date)
        let gym = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .gym, date: date)
        let both = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardioGym, date: date)

        #expect(abs(cardio.calorieBonus - 350) < 0.001)
        #expect(abs(gym.calorieBonus - 210) < 0.001)
        #expect(abs(both.calorieBonus - 420) < 0.001)
        #expect(cardio.protein == 180 + 180 * 0.05)
    }

    @Test func cardioModeAloneNeverAddsSteps() throws {
        let date = try day(2026, 12, 12)
        let modeOnly = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, date: date)
        let logged = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, trainingCalories: 500, date: date)

        #expect(modeOnly.stepBonus == 0)
        #expect(logged.stepBonus == DayProgressEngine.cardioStepBonus)
    }

    @Test func loggedWorkoutNeverEarnsLessThanAnEstimate() throws {
        let date = try day(2026, 12, 12)
        let estimated = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, date: date)
        let logged = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, trainingCalories: 600, date: date)

        #expect(logged.calorieBonus > estimated.calorieBonus)
    }

    @Test func legacyDaysKeepTheirOldTargets() throws {
        let date = try day(2026, 12, 11)
        let cardio = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, date: date)
        let both = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardioGym, date: date)

        #expect(cardio.calories == 2_500)
        #expect(cardio.stepBonus == 0)
        #expect(cardio.calorieFloor == 0)
        #expect(both.calories == 2_600)
    }

    @Test func revisedCardioGetsStepCreditOnlyWithoutUploadedSteps() throws {
        let date = try day(2026, 12, 12)
        let noSteps = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, trainingCalories: 900, date: date)
        let withSteps = DayProgressEngine.targets(baseCalories: 2_000, baseProtein: 180, mode: .cardio, trainingCalories: 900, uploadedSteps: 3_000, date: date)

        #expect(noSteps.stepBonus == DayProgressEngine.cardioStepBonus)
        #expect(withSteps.stepBonus == 0)

        let progress = DayProgressEngine.progress(
            date: date,
            consumedCalories: 2_400,
            consumedProtein: 190,
            hasFood: true,
            mode: .cardio,
            trainingCalories: 900,
            baseCalories: 2_000,
            baseProtein: 180,
            steps: 4_800
        )
        #expect(progress.effectiveSteps == 9_800)
        #expect(progress.stepWin)
    }

    @Test func calorieFloorBlocksHalfLoggedDays() throws {
        let date = try day(2026, 12, 14)
        func progress(_ consumed: Double, on date: Date) -> DayProgress {
            DayProgressEngine.progress(
                date: date,
                consumedCalories: consumed,
                consumedProtein: 180,
                hasFood: true,
                mode: .chill,
                baseCalories: 2_000,
                baseProtein: 180,
                steps: 10_000
            )
        }

        #expect(progress(1_400, on: date).calorieFloor == 1_400)
        #expect(!progress(1_399, on: date).calorieWin)
        #expect(progress(1_400, on: date).calorieWin)
        #expect(!progress(1_399, on: date).isPerfect)
        #expect(progress(900, on: try day(2026, 12, 11)).calorieWin)
    }

    // MARK: - Macro split

    @Test func macroTargetsSplitWhatProteinLeaves() {
        let macros = NutritionCalculator.macroTargets(calories: 2_000, protein: 150)
        #expect(abs(macros.carbs - 192.5) < 0.001)
        #expect(abs(macros.fat - 70) < 0.001)
    }

    @Test func fixedFatStaysAndCarbsTakeTheBonus() {
        let base = NutritionCalculator.macroTargets(calories: 2_000, protein: 150, restriction: "fat", customFat: 60)
        let trainingDay = NutritionCalculator.macroTargets(calories: 2_500, protein: 150, restriction: "fat", customFat: 60)

        #expect(base.fat == 60)
        #expect(abs(base.carbs - 215) < 0.001)
        #expect(trainingDay.fat == 60)
        #expect(abs(trainingDay.carbs - 340) < 0.001)
    }

    @Test func fixedCarbsStayAndFatTakesTheRest() {
        let macros = NutritionCalculator.macroTargets(calories: 2_000, protein: 150, restriction: "carbs", customCarbs: 150)
        #expect(macros.carbs == 150)
        #expect(abs(macros.fat - 800.0 / 9) < 0.001)
    }

    @Test func fixedMacroNeverGoesPastTheCalories() {
        let macros = NutritionCalculator.macroTargets(calories: 2_000, protein: 150, restriction: "fat", customFat: 300)
        #expect(abs(macros.fat - 1_400.0 / 9) < 0.001)
        #expect(abs(macros.carbs) < 0.001)
    }

    @Test func emptyFixedMacroFallsBackToAutomaticSplit() {
        let macros = NutritionCalculator.macroTargets(calories: 2_000, protein: 150, restriction: "fat", customFat: 0)
        #expect(abs(macros.fat - 70) < 0.001)
    }

    // MARK: - Adaptive calories

    private func adaptiveInputs(
        today: Date,
        intake: Double = 2_200,
        bonus: Double = 300,
        loggedDays: Int = 28,
        startKg: Double = 87,
        kgOver28Days: Double = 0.4,
        weighInEvery: Int = 4
    ) throws -> (days: [AdaptiveCalories.DayInput], weighIns: [AdaptiveCalories.WeighIn]) {
        let todayStart = calendar.startOfDay(for: today)
        let days = try (1...28).map { back -> AdaptiveCalories.DayInput in
            let date = try #require(calendar.date(byAdding: .day, value: -back, to: todayStart))
            return AdaptiveCalories.DayInput(
                date: date,
                intake: back <= loggedDays ? intake : 0,
                baseCalories: 2_000,
                calorieBonus: bonus
            )
        }
        let weighIns = try stride(from: 0, through: 28, by: weighInEvery).map { offset -> AdaptiveCalories.WeighIn in
            let date = try #require(calendar.date(byAdding: .day, value: offset - 28, to: todayStart))
            let morning = try #require(calendar.date(byAdding: .hour, value: 8, to: date))
            return AdaptiveCalories.WeighIn(date: morning, kg: startKg + kgOver28Days * Double(offset) / 28)
        }
        return (days, weighIns)
    }

    @Test func adaptiveEstimateReadsSpendFromWeightTrend() throws {
        let today = try day(2026, 12, 14, hour: 9)
        let input = try adaptiveInputs(today: today)
        let estimate = AdaptiveCalories.estimate(days: input.days, weighIns: input.weighIns, goal: "Recomp", gender: "Male", today: today)

        #expect(estimate.isReady)
        #expect(estimate.loggedDays == 28)
        #expect(estimate.weighInDays == 8)
        #expect(estimate.weighInSpanDays == 28)
        #expect(abs(estimate.weeklyWeightChangeKg - 0.1) < 0.0001)
        // 0.4 kg in 28 days = 110 kcal a day above spend
        #expect(abs(estimate.dailySpend - 2_090) < 0.5)
        // spend 2090 - workout bonus 300 - recomp 200
        #expect(estimate.suggestedBase == 1_590)
    }

    @Test func adaptiveEstimateNeverGoesBelowTheFloor() throws {
        let today = try day(2026, 12, 14, hour: 9)
        let input = try adaptiveInputs(today: today, intake: 1_800, bonus: 400, kgOver28Days: 1)
        let estimate = AdaptiveCalories.estimate(days: input.days, weighIns: input.weighIns, goal: "Lose Weight", gender: "Male", today: today)
        #expect(estimate.suggestedBase == 1_500)
    }

    @Test func adaptiveEstimateWaitsForWeighIns() throws {
        let today = try day(2026, 12, 14, hour: 9)
        let input = try adaptiveInputs(today: today, weighInEvery: 10)
        let estimate = AdaptiveCalories.estimate(days: input.days, weighIns: input.weighIns, goal: "Recomp", gender: "Male", today: today)
        #expect(estimate.status == .needsWeighIns(have: 3))
        #expect(!estimate.isReady)
    }

    @Test func adaptiveEstimateWaitsForWeighInsSpreadOverTenDays() throws {
        let today = try day(2026, 12, 14, hour: 9)
        let input = try adaptiveInputs(today: today, weighInEvery: 1)
        let lastFive = Array(input.weighIns.suffix(5))
        let estimate = AdaptiveCalories.estimate(days: input.days, weighIns: lastFive, goal: "Recomp", gender: "Male", today: today)
        #expect(estimate.status == .needsLongerSpan(days: 4))
    }

    @Test func adaptiveEstimateWaitsForLoggedDaysAndSkipsHalfLoggedOnes() throws {
        let today = try day(2026, 12, 14, hour: 9)
        let input = try adaptiveInputs(today: today, loggedDays: 13)
        let estimate = AdaptiveCalories.estimate(days: input.days, weighIns: input.weighIns, goal: "Recomp", gender: "Male", today: today)
        #expect(estimate.status == .needsLoggedDays(have: 13))

        let halfLogged = input.days.map {
            AdaptiveCalories.DayInput(date: $0.date, intake: $0.intake > 0 ? $0.intake : 900, baseCalories: 2_000, calorieBonus: 300)
        }
        let stillWaiting = AdaptiveCalories.estimate(days: halfLogged, weighIns: input.weighIns, goal: "Recomp", gender: "Male", today: today)
        #expect(stillWaiting.loggedDays == 13)
    }

    @Test func adaptiveBaseMovesAtMostTwoHundredAWeek() {
        #expect(AdaptiveCalories.nextBase(current: 2_100, suggested: 1_590) == 1_900)
        #expect(AdaptiveCalories.nextBase(current: 1_900, suggested: 2_250) == 2_100)
        #expect(AdaptiveCalories.nextBase(current: 2_100, suggested: 2_030) == 2_030)
    }

    @Test func adaptiveWeekIDFollowsISOWeeks() throws {
        #expect(AdaptiveCalories.weekID(for: try day(2026, 12, 14)) == "2026-W51")
        #expect(AdaptiveCalories.weekID(for: try day(2026, 12, 13)) == "2026-W50")
    }

    @Test func leastSquaresSlopeMatchesALine() {
        let points: [(x: Double, y: Double)] = [(0, 80), (7, 80.7), (14, 81.4), (21, 82.1)]
        #expect(abs(AdaptiveCalories.slope(points) - 0.1) < 0.000001)
        #expect(AdaptiveCalories.slope([(0, 80)]) == 0)
    }

    // MARK: - Duplicate workouts

    private func workout(_ name: String = "Padel", calories: Double = 973, duration: String = "2:01:11", on date: Date) -> TrainingDuplicateDetector.Workout {
        TrainingDuplicateDetector.Workout(name: name, calories: calories, duration: duration, date: date)
    }

    @Test func sameScreenshotNextDayIsADuplicate() throws {
        let existing = workout(on: try day(2026, 12, 3))
        let new = workout(on: try day(2026, 12, 4))
        #expect(TrainingDuplicateDetector.isDuplicate(new, of: existing))
        #expect(TrainingDuplicateDetector.firstMatch(for: new, among: [existing])?.date == existing.date)
    }

    @Test func differentBurnOrFarDateIsNotADuplicate() throws {
        let existing = workout(on: try day(2026, 12, 3))
        #expect(!TrainingDuplicateDetector.isDuplicate(workout(calories: 975, on: try day(2026, 12, 4)), of: existing))
        #expect(!TrainingDuplicateDetector.isDuplicate(workout(on: try day(2026, 12, 18)), of: existing))
        #expect(!TrainingDuplicateDetector.isDuplicate(workout(duration: "1:58:02", on: try day(2026, 12, 4)), of: existing))
    }

    @Test func withoutDurationsTheNameDecides() throws {
        let existing = workout("Morning run", calories: 412, duration: "", on: try day(2026, 12, 3))
        #expect(TrainingDuplicateDetector.isDuplicate(workout("morning  run", calories: 412.6, duration: "", on: try day(2026, 12, 3)), of: existing))
        #expect(!TrainingDuplicateDetector.isDuplicate(workout("Bike", calories: 412, duration: "", on: try day(2026, 12, 3)), of: existing))
        #expect(!TrainingDuplicateDetector.isDuplicate(workout("Morning run", calories: 412, duration: "0:40:00", on: try day(2026, 12, 3)), of: existing))
    }

    @Test func zeroBurnIsNeverADuplicate() throws {
        let existing = workout(calories: 0, on: try day(2026, 12, 3))
        #expect(!TrainingDuplicateDetector.isDuplicate(workout(calories: 0, on: try day(2026, 12, 3)), of: existing))
    }

    // MARK: - Weigh-ins

    @Test func weighInReminderStartsThreeDaysAfterTheLastWeighIn() throws {
        let now = try day(2026, 12, 14, hour: 7)
        let threeDaysAgo = try day(2026, 12, 11, hour: 8)
        let yesterday = try day(2026, 12, 13, hour: 8)
        let offsets = { (dates: [Date]) in
            dates.map { self.calendar.dateComponents([.day], from: self.calendar.startOfDay(for: now), to: $0).day ?? -1 }
        }

        #expect(DailyReminderManager.weighInReminderDays(lastWeighIn: nil, now: now, scheduleDays: 7).isEmpty)
        #expect(DailyReminderManager.weighInReminderDays(lastWeighIn: now, now: now, scheduleDays: 7).isEmpty == false)
        #expect(offsets(DailyReminderManager.weighInReminderDays(lastWeighIn: now, now: now, scheduleDays: 7)) == [3, 5])
        #expect(offsets(DailyReminderManager.weighInReminderDays(lastWeighIn: threeDaysAgo, now: now, scheduleDays: 7)) == [0, 2, 4, 6])
        #expect(offsets(DailyReminderManager.weighInReminderDays(lastWeighIn: yesterday, now: now, scheduleDays: 7)) == [2, 4, 6])
        #expect(offsets(DailyReminderManager.weighInReminderDays(lastWeighIn: .distantPast, now: now, scheduleDays: 7)) == [0, 2, 4, 6])
    }

    @Test func healthImportBringsEveryNewDayOnce() throws {
        let lastSync = try day(2026, 12, 1, hour: 6)
        let snapshots = try [
            HealthBodyMetricSnapshot(date: day(2026, 11, 30, hour: 8), weightKg: 87.4, bodyFatPercent: nil, musclePercent: nil),
            HealthBodyMetricSnapshot(date: day(2026, 12, 2, hour: 8), weightKg: 87.2, bodyFatPercent: nil, musclePercent: nil),
            HealthBodyMetricSnapshot(date: day(2026, 12, 3, hour: 8), weightKg: 87.1, bodyFatPercent: nil, musclePercent: nil),
            HealthBodyMetricSnapshot(date: day(2026, 12, 5, hour: 8), weightKg: 86.9, bodyFatPercent: nil, musclePercent: nil)
        ]
        let existing = [try day(2026, 12, 3, hour: 7)]

        let imported = HomeViewModel.healthWeightsToImport(snapshots, existingDates: existing, after: lastSync)
        #expect(imported.map(\.weightKg) == [87.2, 86.9])
    }
}
