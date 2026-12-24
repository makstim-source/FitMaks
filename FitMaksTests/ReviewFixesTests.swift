import Foundation
import SwiftData
import Testing
import UIKit
@testable import FitMaks

/// 1.6 (29): what the review of 22.12.2026 found in the numbers, the calendar, the reports, the launch and the
/// App Store rules, and weigh-ins that keep their day in another time zone.
@MainActor
struct ReviewFixesTests {
    private let calendar = Calendar.current
    private let helsinki = "Europe/Helsinki"
    private let bangkok = "Asia/Bangkok"

    private func day(_ year: Int, _ month: Int, _ dayOfMonth: Int, hour: Int = 12) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: dayOfMonth, hour: hour)))
    }

    private func moment(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    private func progress(
        _ date: Date, kcal: Double, protein: Double = 150, food: Bool = true, mode: DayMode = .chill, steps: Double = 0
    ) -> DayProgress {
        DayProgressEngine.progress(
            date: date, consumedCalories: kcal, consumedProtein: protein, hasFood: food, mode: mode,
            baseCalories: 2_000, baseProtein: 150, steps: steps
        )
    }

    // MARK: - 2.2 one minimum everywhere

    @Test func theTargetNeverGoesBelowTheMinimum() {
        // 45 kg, 155 cm, 60 years, desk job: maintenance is about 1,190 kcal, minus 500 would be 690
        let target = NutritionCalculator.recommendedCalories(
            gender: "Female", age: 60, weight: 45, height: 155, activityLevel: "Sedentary", goal: "Lose Weight"
        )
        #expect(target == 1_200)
        #expect(NutritionCalculator.minimumCalories(gender: "Female") == 1_200)
        #expect(NutritionCalculator.minimumCalories(gender: "Male") == 1_500)
    }

    // MARK: - 2.4 weekly report

    private func week(loggedDays: Int, mode: DayMode = .chill) throws -> WeeklyReportData {
        let monday = try day(2026, 12, 14)
        let days = (0..<7).map { offset -> DayProgress in
            let date = calendar.date(byAdding: .day, value: offset, to: monday)!
            let isLogged = offset < loggedDays
            return progress(date, kcal: isLogged ? 1_800 : 0, protein: isLogged ? 140 : 0, food: isLogged, mode: mode, steps: 8_000)
        }
        return WeeklyReportData(
            weekStart: calendar.startOfDay(for: monday), weekEnd: calendar.date(byAdding: .day, value: 6, to: monday)!,
            days: days, totalCarbs: Double(loggedDays) * 200, totalFat: Double(loggedDays) * 60, totalMeals: loggedDays * 3
        )
    }

    @Test func averagesCountOnlyTheDaysWithFood() throws {
        let report = try week(loggedDays: 4)
        #expect(report.loggedDays.count == 4)
        #expect(report.avgCalories == 1_800)
        #expect(report.avgProtein == 140)
        #expect(report.avgCarbs == 200)
        #expect(report.avgFat == 60)
        #expect(report.avgCalorieTarget == 2_000)
        #expect(report.avgProteinTarget == 150)
        // steps are counted on every day, logged or not
        #expect(report.totalSteps == 56_000)

        let empty = try week(loggedDays: 0)
        #expect(empty.avgCalories == 0)
        #expect(empty.avgCarbs == 0)
    }

    @Test func theTargetInTheReportIsTheOneThoseDaysHad() throws {
        // seven gym days: 2,000 kcal and the 210 kcal bonus of an estimated gym workout
        let report = try week(loggedDays: 7, mode: .gym)
        #expect(abs(report.avgCalorieTarget - 2_210) < 0.001)
        #expect(abs(report.avgProteinTarget - 165) < 0.001)
    }

    @Test func onlyAWeekEndingYesterdayIsCalledTheLastSevenDays() throws {
        let report = try week(loggedDays: 7)   // 14-20 December
        #expect(report.isLastSevenDays(now: try day(2026, 12, 21, hour: 9)))
        #expect(!report.isLastSevenDays(now: try day(2026, 12, 23, hour: 9)))
    }

    @Test func aDayWithCardioAndGymIsInTheTrainingMix() throws {
        let report = try week(loggedDays: 7, mode: .cardioGym)
        #expect(report.modeBreakdown.count == 1)
        #expect(report.modeBreakdown.first?.mode == .cardioGym)
        #expect(report.modeBreakdown.first?.count == 7)
    }

    @Test func aWeekRunsFromMondayToSunday() throws {
        for dayOfMonth in 14...20 {
            let week = try #require(WeeklyReportData.week(containing: try day(2026, 12, dayOfMonth, hour: 23)))
            #expect(calendar.isDate(week.monday, inSameDayAs: try day(2026, 12, 14)))
            #expect(calendar.isDate(week.sunday, inSameDayAs: try day(2026, 12, 20)))
        }
    }

    // MARK: - 2.6 calendar

    @Test func aDayThatIsNotOverIsNotRed() throws {
        let now = try day(2026, 12, 24, hour: 10)
        func state(_ date: Date, _ kcal: Double, food: Bool = true) -> CalendarCalorieState {
            .of(progress(date, kcal: kcal, food: food), now: now)
        }

        // breakfast this morning: no verdict yet; enough food: on target; over the limit: red at once
        #expect(state(now, 400) == .open)
        #expect(state(now, 1_600) == .onTarget)
        #expect(state(now, 2_100) == .offTarget)
        // the same breakfast alone on a finished day is off target
        #expect(state(try day(2026, 12, 23), 400) == .offTarget)
        #expect(state(try day(2026, 12, 23), 1_900) == .onTarget)
        // a planned tomorrow says nothing, whatever is on the plan
        #expect(state(try day(2026, 12, 25), 1_900) == .open)
        #expect(state(try day(2026, 12, 25), 3_000) == .open)
        #expect(state(try day(2026, 12, 23), 0, food: false) == .empty)
    }

    // MARK: - 3.4 free scans in My Food

    @Test func aRefusedScanLeavesNoSpinningRow() throws {
        guard !SubscriptionManager.shared.isPro else { return }
        let used = AIUsageLimiter.scansUsedToday
        defer {
            AIUsageLimiter.refundScans(1_000)
            AIUsageLimiter.recordScans(used)
        }
        AIUsageLimiter.refundScans(1_000)

        let model = HomeViewModel()
        let allowed = ProcessingItem(images: [UIImage()], textPrompt: "skyr", targetTab: 0)
        model.fridgeProcessingItems = [allowed]
        #expect(model.holdFreeScans(for: [allowed]))
        #expect(model.fridgeProcessingItems.count == 1)
        #expect(!model.isShowingPaywall)
        #expect(AIUsageLimiter.scansUsedToday == 1)

        AIUsageLimiter.recordScans(AIUsageLimiter.dailyFreeLimit)
        let refused = ProcessingItem(images: [UIImage()], textPrompt: "rice", targetTab: 0)
        model.fridgeProcessingItems.append(refused)
        #expect(!model.holdFreeScans(for: [refused]))
        #expect(model.fridgeProcessingItems.map(\.id) == [allowed.id])
        #expect(model.isShowingPaywall)
    }

    // MARK: - 3.6 asking before the AI gets anything

    private func freshDefaults(_ name: String = #function) throws -> UserDefaults {
        let suite = "ReviewFixesTests.\(name)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func nothingGoesOutBeforeAnAnswerAndOneQuestionServesAll() async throws {
        let defaults = try freshDefaults()
        var questions = 0
        let consent = AIConsent(defaults: defaults) { _ in questions += 1; return true }
        #expect(consent.decision == nil)

        async let first = consent.request()
        async let second = consent.request()
        while questions == 0 { await Task.yield() }
        for _ in 0..<20 { await Task.yield() }
        consent.decide(true)
        let answers = await [first, second]

        #expect(answers == [true, true])
        #expect(questions == 1)
        #expect(AIConsent.stored(in: defaults) == .allowed)
        // allowed once: no more questions, also after a restart
        #expect(await consent.request())
        #expect(await AIConsent(defaults: defaults) { _ in questions += 1; return true }.request())
        #expect(questions == 1)
    }

    @Test func aRefusalIsRememberedAndTheNextScanAsksAgain() async throws {
        let defaults = try freshDefaults()
        var questions = 0
        let consent = AIConsent(defaults: defaults) { consent in
            questions += 1
            Task { @MainActor in consent.decide(false) }
            return true
        }
        #expect(await consent.request() == false)
        #expect(consent.isDeclined)
        #expect(await consent.request() == false)
        #expect(questions == 2)

        consent.forget()
        #expect(consent.decision == nil)
        #expect(AIConsent.stored(in: defaults) == nil)
    }

    @Test func withNoScreenToAskOnNothingIsSentAndNothingIsRemembered() async throws {
        let defaults = try freshDefaults()
        let consent = AIConsent(defaults: defaults) { _ in false }
        #expect(await consent.request() == false)
        #expect(consent.decision == nil)
    }

    @Test func aRefusalIsNotTakenForAWorkout() {
        #expect(!AIFallbackLogic.shouldRunTrainingFallback(foodResults: nil, error: AIConsent.declinedMessage))
        #expect(AIFallbackLogic.shouldRunTrainingFallback(foodResults: nil, error: "Invalid Gemini response."))
        #expect(AIConsent.alertTitle(for: AIConsent.declinedMessage) == "AI is off")
        #expect(AIConsent.alertTitle(for: "Invalid Gemini response.") == "AI Error")
    }

    // MARK: - 3.6 deleting all data

    @Test func deletingTakesEveryRecord() async throws {
        let container = try ModelContainer(
            for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self, DailySetup.self,
                 BodyMetricEntry.self, SavedRecipe.self, ShoppingItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        for index in 0..<230 {
            context.insert(FoodEntry(image: UIImage(), name: "Meal \(index)", calories: 100, protein: 10, carbs: 5, fat: 3,
                                     ingredients: "", date: Date(), location: "ai"))
        }
        context.insert(TrainingEntry(image: nil, name: "Padel", caloriesBurned: 620, steps: nil, tonnageKg: nil,
                                     duration: "1h", date: Date(), aiSummary: nil))
        context.insert(BodyMetricEntry(weightKg: 86.4))
        context.insert(DailySetup(date: Date(), mode: .cardio, baseCalories: 1600, baseProtein: 160))
        context.insert(FavoriteFood(image: nil, name: "Skyr", calories: 63, protein: 11, carbs: 4, fat: 0,
                                    ingredients: "", category: .proteins, portionBasis: .per100g, portionGramsReference: 100))
        context.insert(ShoppingItem(name: "Oat milk"))
        try context.save()

        let before = try DataEraser.summary(context: context)
        #expect(before.meals == 230)
        #expect(before.total == 235)
        #expect(before.lines == ["230 meals", "1 workout", "1 weigh-in", "1 day plan", "1 Fridge and Meals item", "1 shopping list item"])

        try await DataEraser.deleteRecords(in: context)
        #expect(try DataEraser.summary(context: ModelContext(container)).total == 0)
    }

    @Test func deletingTakesTheProfileButNotTheFreeScanCount() {
        let keys = Set(DataEraser.settingsKeys)
        #expect(keys.isSuperset(of: ICloudSettingsSync.syncKeys))
        #expect(keys.contains("appleUserEmail"))
        #expect(keys.contains(AIConsent.decisionKey))
        #expect(!keys.contains("fitmaks_free_scan_count"))
        #expect(!keys.contains(PermanentAccess.storageKey))
    }

    // MARK: - weigh-ins in another time zone

    private func trip() -> DayZoneLedger {
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-13", zone: bangkok)
        ledger.note(day: "2027-02-10", zone: helsinki)
        return ledger
    }

    private func calendar(in zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    @Test func aMomentBelongsToTheDayItWasLivedOn() {
        let home = DayZoneLedger(baseZone: helsinki)
        #expect(home.day(containing: moment("2027-01-12T20:30:00Z")) == "2027-01-12")

        let ledger = trip()
        // 22:30 in Helsinki on the last evening at home, already the 13th in Bangkok
        #expect(ledger.day(containing: moment("2027-01-12T20:30:00Z")) == "2027-01-12")
        // 07:00 in Bangkok, 02:00 in Helsinki
        #expect(ledger.day(containing: moment("2027-01-20T00:00:00Z")) == "2027-01-20")
        // 01:00 in Bangkok on the 21st, still the evening of the 20th in Helsinki
        #expect(ledger.day(containing: moment("2027-01-20T18:00:00Z")) == "2027-01-21")
        #expect(ledger.day(containing: moment("2027-02-15T06:00:00Z")) == "2027-02-15")
        // both edges of a day
        #expect(ledger.day(containing: moment("2027-01-20T17:00:00Z")) == "2027-01-21")
        #expect(ledger.day(containing: moment("2027-01-20T16:59:59Z")) == "2027-01-20")
    }

    @Test func aWeighInShowsTheSameDayAtHomeAndAway() {
        let ledger = trip()
        // a screenshot of the 20th scanned in Bangkok by an earlier build: stored at Bangkok midnight
        let scanned = moment("2027-01-19T17:00:00Z")
        for zone in [helsinki, bangkok] {
            let shown = WeighInDay.date(for: scanned, ledger: ledger, calendar: calendar(in: zone))
            #expect(DayZoneLedger.dayID(for: shown, in: TimeZone(identifier: zone)!) == "2027-01-20", "\(zone)")
        }
        // a morning on the scale at home keeps its moment
        let morning = moment("2027-01-10T05:40:00Z")
        #expect(WeighInDay.date(for: morning, ledger: ledger, calendar: calendar(in: helsinki)) == morning)
    }

    @Test func healthBringsOneWeighInForEachDayLived() {
        let ledger = trip()
        let snapshots = [
            // 00:30 and 07:00 of the 21st in Bangkok: one day there, two different days in Helsinki
            HealthBodyMetricSnapshot(date: moment("2027-01-20T17:30:00Z"), weightKg: 86.0, bodyFatPercent: nil, musclePercent: nil),
            HealthBodyMetricSnapshot(date: moment("2027-01-21T00:00:00Z"), weightKg: 85.8, bodyFatPercent: nil, musclePercent: nil),
            HealthBodyMetricSnapshot(date: moment("2027-01-22T00:00:00Z"), weightKg: 85.6, bodyFatPercent: nil, musclePercent: nil)
        ]
        let imported = HomeViewModel.healthWeightsToImport(snapshots, existingDates: [], after: .distantPast, ledger: ledger)
        #expect(imported.map(\.weightKg) == [86.0, 85.6])
    }

    @Test func theAnalysisGetsTheDaysOfTheReport() throws {
        let entries = WeighInDay.entries(
            of: [
                BodyMetricEntry(date: moment("2027-01-21T00:00:00Z"), weightKg: 85.8),
                BodyMetricEntry(date: moment("2027-01-19T17:00:00Z"), weightKg: 86.1),
                BodyMetricEntry(date: moment("2027-01-25T00:00:00Z"), weightKg: 85.0),
                BodyMetricEntry(date: moment("2027-01-20T00:00:00Z"), weightKg: 0)
            ],
            from: moment("2027-01-19T22:00:00Z"), to: moment("2027-01-23T22:00:00Z"),
            ledger: trip(), calendar: calendar(in: helsinki)
        )
        #expect(entries.map(\.date) == ["2027-01-20", "2027-01-21"])
        #expect(entries.map(\.weight) == [86.1, 85.8])
    }

    @Test func aFileKeepsTheDayOfAWeighIn() throws {
        // the moment falls on another day here than the day the file names: the day wins
        let label = try #require(DayZoneLedger.shift(DayZoneLedger.dayID(for: Date(), in: .current), by: -3))
        let elsewhere = try #require(DayZoneLedger.midnight(label, zone: TimeZone.current.identifier)).addingTimeInterval(-5 * 3600)
        let stamp = ISO8601DateFormatter().string(from: elsewhere)
        let json = """
        {"format": "shapeforge-backup", "formatVersion": 2,
         "bodyMetrics": [{"day": "\(label)", "date": "\(stamp)", "weightKg": 85.8, "source": "AI scan"}]}
        """
        let container = try ModelContainer(
            for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self, DailySetup.self,
                 BodyMetricEntry.self, SavedRecipe.self, ShoppingItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let file = try DataImporter.decode(Data(json.utf8))
        let plan = try DataImporter.plan(for: file, context: context)
        _ = try DataImporter.apply(plan, context: context, updateExisting: false, applySettings: false)

        let stored = try #require(try context.fetch(FetchDescriptor<BodyMetricEntry>()).first)
        #expect(WeighInDay.id(for: stored.date) == label)

        // the same file again finds that day taken
        let again = try DataImporter.plan(for: file, context: context)
        #expect(again.totalNew == 0)
    }
}
