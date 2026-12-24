import SwiftUI
import SwiftData
import PhotosUI
import UserNotifications

struct UserSettings {
    var gender: String = "Male"
    var age: Int = 30
    var weight: Double = 80.0
    var height: Double = 180.0
    var goal: String = "Lose Weight"
    var activityLevel: String = "Moderate"
    var useCustomGoals: Bool = false
    var customCalories: Double = 0.0
    var customProtein: Double = 0.0
    var macroRestriction: String = "none"
    var customFat: Double = 0.0
    var customCarbs: Double = 0.0
    var useAdaptiveCalories: Bool = false
    var adaptiveBaseCalories: Double = 0.0
    var adaptiveWeekID: String = ""
}

enum AdaptiveSettingsKeys {
    static let enabled = "useAdaptiveCalories"
    static let baseCalories = "adaptiveBaseCalories"
    static let weekID = "adaptiveWeekID"
}

@Observable
@MainActor
final class HomeViewModel {
    var pickingMode: EntryMode = .food
    var selectedDate = Date()
    var isShowingSourceDialog = false
    var isShowingCamera = false
    var selectedCameraImage: UIImage?
    var isShowingPhotoPicker = false
    var selectedPhotoItems: [PhotosPickerItem] = []
    var isShowingTextEntry = false
    var isShowingTrainingTextEntry = false
    var isShowingFAQ = false
    var manualText = ""
    var processingItems: [ProcessingItem] = []
    var fridgeProcessingItems: [ProcessingItem] = []
    var selectedEntryForEdit: FoodEntry?
    var selectedTrainingDetail: TrainingEntry?
    var isShowingCalendar = false
    var dailySteps: Double = 0
    var homeWeeklySteps: [String: Double] = [:]
    var isShowingMyFood = false
    var isSelectionModeForFridge = false
    var isBuildMealMode = false
    var initialMyFoodTab = 0
    var isShowingProfile = false
    var isShowingStats = false
    var isShowingAchievements = false
    var livePayload: FitMaksSharePayload?
    var achievementBanner: StatsAchievement?
    var pendingAchievementBanners: [StatsAchievement] = []
    var isShowingAIAssistant = false
    var isShowingGoalBreakdown = false
    var isShowingWeeklyReport = false
    var calendarReportDate: Date?
    /// steps of the week picked in the calendar: the home screen keeps only the last 30 days
    var reportWeekSteps: [String: Double] = [:]
    var isShowingPaywall = false
    var selectedGoalBreakdownSection: DailyGoalBreakdownSection = .calories
    var aiErrorMessage: String?
    var pendingAIReview: AIResultReview?

    var modelContext: ModelContext?
    var settings = UserSettings()
    var allDailySetups: [DailySetup] = []
    var setupIndex: [String: DailySetup] = [:]
    var allFoodEntries: [FoodEntry] = []
    var allTrainingEntries: [TrainingEntry] = []
    var allBodyMetrics: [BodyMetricEntry] = []

    var hasCompletedStartupHydration = false
    var isPerformingStartupHydration = false
    /// the calendar day the home screen last treated as today
    @ObservationIgnored private var knownToday = Calendar.current.startOfDay(for: Date())
    @ObservationIgnored private var isReturningFromBackground = false
    var onWeightChanged: ((Double) -> Void)?

    var cachedLast30Stats: [DayProgress] = []
    var cachedPerfectStreak: Int = 0
    var cachedRecentSevenDayStats: [DayProgress] = []
    var cachedAchievementCollection: StatsAchievementCollection = .empty

    var cachedDailyFood: [FoodEntry] = []
    var cachedDailyTraining: [TrainingEntry] = []
    var cachedTodayFood: [FoodEntry] = []
    var cachedTodayTraining: [TrainingEntry] = []

    var cachedDailyCalories: Double = 0
    var cachedDailyProtein: Double = 0
    var cachedDailyCarbs: Double = 0
    var cachedDailyFat: Double = 0
    var cachedDailyTrainingCalories: Double = 0
    var cachedDailyUploadedSteps: Double = 0
    var cachedDailyFeed: [TimelineItem] = []
    var cachedLoggedPastDaysSignature: String = ""
    var cachedCopyablePlanDates: [Date] = []
    var cachedPreviousWeekReport: WeeklyReportData?
    var cachedAdaptiveEstimate: AdaptiveCalories.Estimate?
    /// workouts that look like ones already logged wait here for "Add anyway" or "Skip"
    var duplicateTrainingPrompts: [DuplicateTrainingPrompt] = []
    /// workouts inserted moments ago, before the stored list catches up, so a batch can't add one screenshot twice
    var recentlyInsertedTrainings: [TrainingEntry] = []

    private var foodByDate: [String: [FoodEntry]] = [:]
    private var trainingByDate: [String: [TrainingEntry]] = [:]

    // MARK: - Goal Computations

    var calculatedProtein: Double {
        NutritionCalculator.recommendedProtein(weight: settings.weight, goal: settings.goal)
    }

    var calculatedCalories: Double {
        NutritionCalculator.recommendedCalories(
            gender: settings.gender, age: settings.age, weight: settings.weight,
            height: settings.height, activityLevel: settings.activityLevel, goal: settings.goal
        )
    }

    /// the base from the formula or from custom goals, before the adaptive target
    var manualBaseCaloriesGoal: Double { settings.useCustomGoals ? settings.customCalories : calculatedCalories }
    var isAdaptiveCaloriesActive: Bool { settings.useAdaptiveCalories && settings.adaptiveBaseCalories > 0 }
    var baseCaloriesGoal: Double { isAdaptiveCaloriesActive ? settings.adaptiveBaseCalories : manualBaseCaloriesGoal }
    var baseProteinGoal: Double { settings.useCustomGoals ? settings.customProtein : calculatedProtein }

    var currentDayMode: DayMode { dayMode(for: selectedDate) }

    func selectedBaseCaloriesGoal(for date: Date) -> Double {
        let id = DateFormatter.yyyyMMdd.string(from: date)
        return setupIndex[id]?.resolvedBaseCalories(for: date, fallback: baseCaloriesGoal) ?? baseCaloriesGoal
    }

    func selectedBaseProteinGoal(for date: Date) -> Double {
        let id = DateFormatter.yyyyMMdd.string(from: date)
        return setupIndex[id]?.resolvedBaseProtein(for: date, fallback: baseProteinGoal) ?? baseProteinGoal
    }

    var dailyTargets: DayTargets {
        DayProgressEngine.targets(
            baseCalories: selectedBaseCaloriesGoal(for: selectedDate),
            baseProtein: selectedBaseProteinGoal(for: selectedDate),
            mode: currentDayMode,
            trainingCalories: cachedDailyTrainingCalories,
            uploadedSteps: cachedDailyUploadedSteps,
            activityLevel: settings.activityLevel,
            date: selectedDate
        )
    }

    var calorieGoalBonus: Double { dailyTargets.calorieBonus }
    var proteinGoalBonus: Double { dailyTargets.proteinBonus }
    var targetProtein: Double { dailyTargets.protein }
    var maxCalories: Double { dailyTargets.calories }
    let targetSteps: Double = DayProgressEngine.defaultStepTarget

    func macroTargets(calories: Double, protein: Double) -> (carbs: Double, fat: Double) {
        NutritionCalculator.macroTargets(
            calories: calories,
            protein: protein,
            restriction: settings.useCustomGoals ? settings.macroRestriction : "none",
            customFat: settings.customFat,
            customCarbs: settings.customCarbs
        )
    }

    var baseTargetCarbs: Double {
        macroTargets(calories: selectedBaseCaloriesGoal(for: selectedDate), protein: selectedBaseProteinGoal(for: selectedDate)).carbs
    }
    var baseTargetFat: Double {
        macroTargets(calories: selectedBaseCaloriesGoal(for: selectedDate), protein: selectedBaseProteinGoal(for: selectedDate)).fat
    }
    var targetCarbs: Double { macroTargets(calories: maxCalories, protein: targetProtein).carbs }
    var targetFat: Double { macroTargets(calories: maxCalories, protein: targetProtein).fat }
    var dailyCaloriesRemaining: Double { maxCalories - cachedDailyCalories }

    var dailyProgress: DayProgress {
        DayProgressEngine.progress(
            date: selectedDate,
            consumedCalories: cachedDailyCalories,
            consumedProtein: cachedDailyProtein,
            hasFood: !cachedDailyFood.isEmpty,
            mode: currentDayMode,
            trainingCalories: cachedDailyTrainingCalories,
            baseCalories: selectedBaseCaloriesGoal(for: selectedDate),
            baseProtein: selectedBaseProteinGoal(for: selectedDate),
            steps: dailySteps,
            uploadedSteps: cachedDailyUploadedSteps,
            activityLevel: settings.activityLevel,
            stepTarget: targetSteps
        )
    }

    var isPerfectPastDay: Bool { dailyProgress.isPerfectPastDay() }

    var todayMode: DayMode {
        let dateID = DateFormatter.yyyyMMdd.string(from: Date())
        return DayMode.fromStoredValue(setupIndex[dateID]?.mode)
    }

    var todayStepsForNotifications: Double {
        let dateID = DateFormatter.yyyyMMdd.string(from: Date())
        if let steps = homeWeeklySteps[dateID] { return steps }
        return Calendar.current.isDateInToday(selectedDate) ? dailySteps : 0
    }

    var todayTrainingCalories: Double {
        cachedTodayTraining.reduce(0) { $0 + $1.caloriesBurned }
    }

    var todayUploadedTrainingSteps: Double {
        cachedTodayTraining.reduce(0) { $0 + max($1.steps ?? 0, 0) }
    }

    var todayProgressForNotifications: DayProgress {
        DayProgressEngine.progress(
            date: Date(),
            foodEntries: cachedTodayFood,
            trainingCalories: todayTrainingCalories,
            mode: todayMode,
            baseCalories: baseCaloriesGoal,
            baseProtein: baseProteinGoal,
            steps: todayStepsForNotifications,
            uploadedSteps: todayUploadedTrainingSteps,
            activityLevel: settings.activityLevel,
            stepTarget: targetSteps
        )
    }

    var goalSnapshotSignature: String {
        "\(Int(baseCaloriesGoal.rounded()))#\(Int(baseProteinGoal.rounded()))"
    }

    var dailyReminderSignature: String {
        let foodSig = cachedTodayFood.map { "\($0.id.uuidString):\(Int($0.calories)):\(Int($0.protein))" }.joined(separator: "|")
        let trainSig = cachedTodayTraining.map { "\($0.id.uuidString):\(Int($0.caloriesBurned)):\(Int($0.steps ?? 0))" }.joined(separator: "|")
        let weighInSig = settings.useAdaptiveCalories ? lastWeighInDate.map { DateFormatter.yyyyMMdd.string(from: $0) } ?? "none" : "off"
        return "\(DateFormatter.yyyyMMdd.string(from: Date()))#\(foodSig)#\(trainSig)#\(Int(todayStepsForNotifications))#\(todayMode.rawValue)#\(Int(baseProteinGoal))#\(weighInSig)"
    }

    var canClearSelectedDay: Bool {
        let calendar = Calendar.current
        let selectedDay = calendar.startOfDay(for: selectedDate)
        let today = calendar.startOfDay(for: Date())
        guard selectedDay > today else { return false }
        return !cachedDailyFeed.isEmpty || setupIndex[DateFormatter.yyyyMMdd.string(from: selectedDate)] != nil
    }

    var shouldShowWeeklyBanner: Bool {
        let calendar = Calendar.current
        guard calendar.isDateInToday(selectedDate) else { return false }
        guard calendar.component(.weekday, from: Date()) == 2 else { return false }
        guard let report = cachedPreviousWeekReport else { return false }
        let lastViewed = UserDefaults.standard.string(forKey: "lastViewedWeeklyReportID") ?? ""
        return lastViewed != report.weekID
    }

    var unlockedAchievementSignature: String {
        cachedAchievementCollection.all.filter(\.isUnlocked).map(\.id).sorted().joined(separator: "|")
    }

    // MARK: - Date Indices

    private func rebuildDateIndices() {
        foodByDate = Dictionary(grouping: allFoodEntries) {
            DateFormatter.yyyyMMdd.string(from: $0.date)
        }
        trainingByDate = Dictionary(grouping: allTrainingEntries) {
            DateFormatter.yyyyMMdd.string(from: $0.date)
        }
    }

    func sync(
        settings: UserSettings,
        allDailySetups: [DailySetup],
        allFoodEntries: [FoodEntry],
        allTrainingEntries: [TrainingEntry],
        allBodyMetrics: [BodyMetricEntry],
        modelContext: ModelContext,
        includeStats: Bool = true
    ) {
        self.settings = settings
        self.allDailySetups = allDailySetups
        self.setupIndex = Dictionary(allDailySetups.map { ($0.dateID, $0) }, uniquingKeysWith: { _, new in new })
        self.allFoodEntries = allFoodEntries
        self.allTrainingEntries = allTrainingEntries
        self.allBodyMetrics = allBodyMetrics
        let storedTrainingIDs = Set(allTrainingEntries.map(\.id))
        recentlyInsertedTrainings.removeAll { entry in
            storedTrainingIDs.contains(entry.id) || Date().timeIntervalSince(entry.createdAt ?? .distantPast) > 120
        }
        if self.modelContext == nil {
            self.modelContext = modelContext
        }
        rebuildDateIndices()
        rebuildDailyCache()
        rebuildCopyablePlanDates()
        rebuildLoggedPastDaysSignature()
        if includeStats {
            rebuildCachedStats(activityLevel: settings.activityLevel)
        }
        rebuildAdaptiveEstimate()
        applyAdaptiveCaloriesIfNeeded()
    }

    func rebuildDailyCache() {
        let selectedKey = DateFormatter.yyyyMMdd.string(from: selectedDate)
        let todayKey = DateFormatter.yyyyMMdd.string(from: Date())

        // every entry of a day is stored at the same instant, so the order comes from when it was logged
        let foodOrder: (FoodEntry, FoodEntry) -> Bool = { ($0.createdAt ?? $0.date) < ($1.createdAt ?? $1.date) }
        let trainingOrder: (TrainingEntry, TrainingEntry) -> Bool = { ($0.createdAt ?? $0.date) < ($1.createdAt ?? $1.date) }
        cachedDailyFood = (foodByDate[selectedKey] ?? []).sorted(by: foodOrder)
        cachedDailyTraining = (trainingByDate[selectedKey] ?? []).sorted(by: trainingOrder)
        cachedTodayFood = (foodByDate[todayKey] ?? []).sorted(by: foodOrder)
        cachedTodayTraining = (trainingByDate[todayKey] ?? []).sorted(by: trainingOrder)

        cachedDailyCalories = cachedDailyFood.reduce(0) { $0 + $1.calories }
        cachedDailyProtein = cachedDailyFood.reduce(0) { $0 + $1.protein }
        cachedDailyCarbs = cachedDailyFood.reduce(0) { $0 + $1.carbs }
        cachedDailyFat = cachedDailyFood.reduce(0) { $0 + $1.fat }
        cachedDailyTrainingCalories = cachedDailyTraining.reduce(0) { $0 + $1.caloriesBurned }
        cachedDailyUploadedSteps = cachedDailyTraining.reduce(0) { $0 + max($1.steps ?? 0, 0) }

        let foods = cachedDailyFood.map { TimelineItem.food($0) }
        let trainings = cachedDailyTraining.map { TimelineItem.training($0) }
        cachedDailyFeed = (foods + trainings).sorted { lhs, rhs in
            switch (lhs, rhs) {
            case (.training, .food): return true
            case (.food, .training): return false
            default: return lhs.createdAt > rhs.createdAt
            }
        }
    }

    func rebuildCopyablePlanDates() {
        let selectedKey = DateFormatter.yyyyMMdd.string(from: selectedDate)
        cachedCopyablePlanDates = foodByDate.keys
            .filter { $0 != selectedKey }
            .sorted(by: >)
            .prefix(8)
            .compactMap { DateFormatter.yyyyMMdd.date(from: $0) }
    }

    func rebuildLoggedPastDaysSignature() {
        let todayKey = DateFormatter.yyyyMMdd.string(from: Date())
        let allKeys = Set(foodByDate.keys).union(trainingByDate.keys)
        let pastKeys = allKeys.filter { $0 < todayKey }
        cachedLoggedPastDaysSignature = pastKeys.sorted().joined(separator: "|")
    }

    private func rebuildCachedStats(activityLevel: String) {
        let calendar = Calendar.current
        let today = Date()
        let stepTarget = DayProgressEngine.defaultStepTarget

        cachedLast30Stats = (0..<30).compactMap { index in
            let daysBack = 29 - index
            guard let date = calendar.date(byAdding: .day, value: -daysBack, to: today) else { return nil }
            let dateID = DateFormatter.yyyyMMdd.string(from: date)
            let setup = setupIndex[dateID]
            let mode = DayMode.fromStoredValue(setup?.mode)
            let dayFood = foodByDate[dateID] ?? []
            let dayTraining = trainingByDate[dateID] ?? []
            let dayTrainingCalories = dayTraining.reduce(0) { $0 + $1.caloriesBurned }
            let dayUploadedSteps = dayTraining.reduce(0) { $0 + max($1.steps ?? 0, 0) }
            return DayProgressEngine.progress(
                date: date,
                foodEntries: dayFood,
                trainingCalories: dayTrainingCalories,
                mode: mode,
                baseCalories: setup?.resolvedBaseCalories(for: date, fallback: baseCaloriesGoal) ?? baseCaloriesGoal,
                baseProtein: setup?.resolvedBaseProtein(for: date, fallback: baseProteinGoal) ?? baseProteinGoal,
                steps: homeWeeklySteps[dateID] ?? 0,
                uploadedSteps: dayUploadedSteps,
                activityLevel: activityLevel,
                stepTarget: stepTarget
            )
        }

        let recent7 = Array(cachedLast30Stats.suffix(7))
        cachedRecentSevenDayStats = recent7
        cachedPerfectStreak = AchievementEngine.homePerfectStreak(in: recent7)
        cachedAchievementCollection = AchievementEngine.achievementCollection(
            last30Stats: cachedLast30Stats,
            recentSevenDayStats: recent7,
            foodEntries: allFoodEntries
        )
        cachedPreviousWeekReport = WeeklyReportData.previousWeek(from: cachedLast30Stats, allFoodEntries: allFoodEntries)
    }

    func rebuildStats(activityLevel: String) {
        rebuildCachedStats(activityLevel: activityLevel)
    }

    func dayMode(for date: Date) -> DayMode {
        let id = DateFormatter.yyyyMMdd.string(from: date)
        let storedMode = setupIndex[id]?.mode
        return DayMode.fromStoredValue(storedMode)
    }

    func setDayMode(_ mode: DayMode, for date: Date) {
        guard let modelContext else { return }
        let id = DateFormatter.yyyyMMdd.string(from: date)

        if let existing = setupIndex[id] {
            existing.mode = mode.rawValue
            snapshotPastGoalsIfNeeded(for: date)
        } else {
            modelContext.insert(DailySetup(
                date: date,
                mode: mode,
                baseCalories: shouldSnapshotGoals(for: date) ? baseCaloriesGoal : nil,
                baseProtein: shouldSnapshotGoals(for: date) ? baseProteinGoal : nil
            ))
        }
    }

    func initializeGoalSnapshotTracking() {
        var lastKnownCalories = UserDefaults.standard.double(forKey: "lastKnownBaseCaloriesGoal")
        var lastKnownProtein = UserDefaults.standard.double(forKey: "lastKnownBaseProteinGoal")
        guard lastKnownCalories == 0 || lastKnownProtein == 0 else { return }
        lastKnownCalories = baseCaloriesGoal
        lastKnownProtein = baseProteinGoal
        UserDefaults.standard.set(lastKnownCalories, forKey: "lastKnownBaseCaloriesGoal")
        UserDefaults.standard.set(lastKnownProtein, forKey: "lastKnownBaseProteinGoal")
        preserveMissingPastGoalSnapshots(baseCalories: baseCaloriesGoal, baseProtein: baseProteinGoal)
    }

    func shouldSnapshotGoals(for date: Date) -> Bool {
        date < Calendar.current.startOfDay(for: Date())
    }

    func snapshotPastGoalsIfNeeded(for date: Date) {
        guard let modelContext else { return }
        guard shouldSnapshotGoals(for: date) else { return }
        let id = DateFormatter.yyyyMMdd.string(from: date)

        if let existing = setupIndex[id] {
            existing.applyGoalSnapshotIfNeeded(baseCalories: baseCaloriesGoal, baseProtein: baseProteinGoal)
        } else {
            modelContext.insert(DailySetup(
                date: date,
                mode: dayMode(for: date),
                baseCalories: baseCaloriesGoal,
                baseProtein: baseProteinGoal
            ))
        }
    }

    func snapshotTodayGoals(baseCalories: Double, baseProtein: Double) {
        guard let modelContext else { return }
        guard baseCalories > 0, baseProtein > 0 else { return }
        let today = Calendar.current.startOfDay(for: Date())
        let id = DateFormatter.yyyyMMdd.string(from: today)
        let hasActivity = allFoodEntries.contains { Calendar.current.isDate($0.date, inSameDayAs: today) }
            || allTrainingEntries.contains { Calendar.current.isDate($0.date, inSameDayAs: today) }

        guard hasActivity else { return }

        if let existing = setupIndex[id] {
            existing.applyGoalSnapshotIfNeeded(baseCalories: baseCalories, baseProtein: baseProtein)
        } else {
            modelContext.insert(DailySetup(
                date: today,
                mode: dayMode(for: today),
                baseCalories: baseCalories,
                baseProtein: baseProtein
            ))
        }
    }

    func preserveMissingPastGoalSnapshots(baseCalories: Double, baseProtein: Double) {
        guard let modelContext else { return }
        guard baseCalories > 0, baseProtein > 0 else { return }
        for date in loggedPastDatesWithActivity() {
            let id = DateFormatter.yyyyMMdd.string(from: date)
            if let existing = setupIndex[id] {
                existing.applyGoalSnapshotIfNeeded(baseCalories: baseCalories, baseProtein: baseProtein)
            } else {
                modelContext.insert(DailySetup(
                    date: date,
                    mode: .chill,
                    baseCalories: baseCalories,
                    baseProtein: baseProtein
                ))
            }
        }
    }

    func loggedPastDatesWithActivity() -> [Date] {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        let dates = allFoodEntries.map(\.date) + allTrainingEntries.map(\.date)
        var uniqueByDay: [String: Date] = [:]
        for date in dates where date < todayStart {
            let day = calendar.startOfDay(for: date)
            uniqueByDay[DateFormatter.yyyyMMdd.string(from: day)] = day
        }
        return uniqueByDay.values.sorted()
    }

    func applyTrainingModeSuggestion(from result: TrainingResult, for date: Date) {
        guard let suggestedMode = suggestedDayMode(from: result) else { return }
        let mergedMode = dayMode(for: date).merged(with: suggestedMode)
        setDayMode(mergedMode, for: date)
    }

    func suggestedDayMode(from result: TrainingResult) -> DayMode? {
        let modeText = (result.day_mode ?? "").lowercased()
        let combinedText = "\(result.activity_name.lowercased()) \(result.ai_summary.lowercased()) \(modeText)"
        if modeText.contains("mixed") || modeText.contains("both") { return .cardioGym }
        if modeText.contains("gym") || modeText.contains("strength") { return .gym }
        if modeText.contains("cardio") || modeText.contains("sport") || modeText.contains("padel") { return .cardio }

        let gymKeywords = ["gym", "strength", "weight", "lifting", "leg day", "upper body", "workout"]
        let cardioKeywords = ["run", "walking", "cycling", "cardio", "tennis", "padel"]
        let hasGym = gymKeywords.contains { combinedText.contains($0) }
        let hasCardio = cardioKeywords.contains { combinedText.contains($0) }
        if hasGym && hasCardio { return .cardioGym }
        if hasGym { return .gym }
        if hasCardio { return .cardio }
        return nil
    }
    // MARK: - Lifecycle & Events

    func onAppear() {
        #if DEBUG
        // UI tests only: as if the app had been opened yesterday and left in the background overnight
        if !hasCompletedStartupHydration, UserDefaults.standard.bool(forKey: "debugStartOnYesterday") {
            let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            selectedDate = yesterday
            knownToday = Calendar.current.startOfDay(for: yesterday)
        }
        // UI tests only: as if every earlier day had been lived in another time zone
        if !hasCompletedStartupHydration, let zone = UserDefaults.standard.string(forKey: "debugStepZoneBase") {
            DayZoneStore.save(DayZoneLedger(baseZone: zone))
        }
        #endif
        if hasCompletedStartupHydration {
            // data refreshed by onChange sync
        } else {
            hasCompletedStartupHydration = true
            isPerformingStartupHydration = true

            Task { @MainActor in
                await Task.yield()
                await runMigrations()
                anchorLoadedEntryDays()

                rebuildDateIndices()
                rebuildDailyCache()
                rebuildCopyablePlanDates()
                rebuildLoggedPastDaysSignature()

                initializeGoalSnapshotTracking()

                await Task.yield()
                rebuildStats(activityLevel: settings.activityLevel)
                isPerformingStartupHydration = false
            }
        }

        syncWeightFromHealthKit()
        fetchDailySteps()
        fetchWeeklySteps()
        syncDailyReminders()
    }

    func handleDateChange(_ newDate: Date) {
        rebuildDailyCache()
        rebuildCopyablePlanDates()
        fetchDailySteps()
    }

    /// The app went to the background: remember it, so the next time it comes to the front counts as a return.
    func noteEnteredBackground() {
        isReturningFromBackground = true
    }

    /// The app is at the front again. If a new day began while it was away, the diary opens on the new today,
    /// so breakfast is not logged to yesterday. Returns true when it was a return from the background.
    /// Midnight passing with the app open moves nothing: a late dinner being logged at 00:01 still belongs to
    /// the evening, and the next return from the background brings today.
    @discardableResult
    func handleBecameActive(now: Date = Date()) -> Bool {
        guard isReturningFromBackground else { return false }
        isReturningFromBackground = false
        let today = Calendar.current.startOfDay(for: now)
        if today != knownToday {
            knownToday = today
            if !Calendar.current.isDate(selectedDate, inSameDayAs: now) {
                selectedDate = now
            }
        }
        return true
    }

    /// Everything that comes from outside the diary and goes stale while the app is away: steps, weigh-ins
    /// from Health and the reminders for today.
    func refreshLiveData() {
        anchorLoadedEntryDays()
        syncWeightFromHealthKit()
        fetchDailySteps()
        fetchWeeklySteps()
        syncDailyReminders()
    }

    /// Entries written by an older build on another device arrive stored at the moment they were logged.
    func anchorLoadedEntryDays() {
        let changed = DataMigrator.anchorLoadedEntryDays(food: allFoodEntries, training: allTrainingEntries)
        if changed > 0 { try? modelContext?.save() }
    }

    func handleGoalSnapshotChange() {
        let oldCalories = UserDefaults.standard.double(forKey: "lastKnownBaseCaloriesGoal")
        let oldProtein = UserDefaults.standard.double(forKey: "lastKnownBaseProteinGoal")
        preserveMissingPastGoalSnapshots(baseCalories: oldCalories, baseProtein: oldProtein)
        snapshotTodayGoals(baseCalories: oldCalories, baseProtein: oldProtein)
        UserDefaults.standard.set(baseCaloriesGoal, forKey: "lastKnownBaseCaloriesGoal")
        UserDefaults.standard.set(baseProteinGoal, forKey: "lastKnownBaseProteinGoal")
        ICloudSettingsSync.pushToICloud()
    }

    func handleLoggedPastDaysChange() {
        preserveMissingPastGoalSnapshots(baseCalories: baseCaloriesGoal, baseProtein: baseProteinGoal)
    }

    func fetchDailySteps() {
        HealthKitManager.shared.fetchSteps(for: selectedDate) { [weak self] steps in
            DispatchQueue.main.async {
                self?.dailySteps = steps
                self?.syncDailyReminders()
            }
        }
    }

    func fetchWeeklySteps() {
        HealthKitManager.shared.fetchWeeklySteps { [weak self] steps in
            DispatchQueue.main.async {
                self?.homeWeeklySteps = steps
                self?.refreshAchievementBannerQueue()
                self?.syncDailyReminders()
            }
        }
    }

    func syncDailyReminders() {
        DailyReminderManager.shared.syncDailyReminders(
            progressToday: todayProgressForNotifications,
            hasFoodToday: !cachedTodayFood.isEmpty,
            weighInReminder: settings.useAdaptiveCalories ? lastWeighInDate ?? .distantPast : nil
        )
    }

    var lastWeighInDate: Date? {
        allBodyMetrics.lazy.filter { $0.weightKg > 0 }.map(\.date).max().map { WeighInDay.date(for: $0) }
    }

    // MARK: - Day Management

    func copyDayEntries(from sourceDate: Date) {
        guard let modelContext else { return }
        let calendar = Calendar.current
        let destinationDate = calendar.startOfDay(for: selectedDate)
        let sourceFoods = allFoodEntries
            .filter { calendar.isDate($0.date, inSameDayAs: sourceDate) }
            .sorted { ($0.createdAt ?? $0.date) < ($1.createdAt ?? $1.date) }

        for (index, entry) in sourceFoods.enumerated() {
            let fallbackImage = generatePlaceholderIcon(systemName: "fork.knife.circle.fill")
            let copied = FoodEntry(
                image: entry.uiImage ?? fallbackImage,
                name: entry.name, calories: entry.calories, protein: entry.protein,
                carbs: entry.carbs, fat: entry.fat,
                ingredients: entry.ingredients, date: destinationDate, location: entry.location
            )
            copied.createdAt = Date().addingTimeInterval(Double(index))
            modelContext.insert(copied)
        }

        setDayMode(dayMode(for: sourceDate), for: destinationDate)
        try? modelContext.save()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func clearSelectedDay() {
        guard let modelContext else { return }
        let calendar = Calendar.current
        let date = selectedDate

        for entry in allFoodEntries where calendar.isDate(entry.date, inSameDayAs: date) {
            deleteFoodEntry(entry)
        }
        for entry in allTrainingEntries where calendar.isDate(entry.date, inSameDayAs: date) {
            modelContext.delete(entry)
        }
        for setup in allDailySetups where setup.dateID == DateFormatter.yyyyMMdd.string(from: date) {
            modelContext.delete(setup)
        }

        try? modelContext.save()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    // MARK: - Migrations

    func runMigrations() async {
        guard let modelContext else { return }
        await DataMigrator.runAll(modelContext: modelContext)
    }

    // MARK: - Weekly Reports

    var trailingSevenDayReport: WeeklyReportData? {
        guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: Date())) else { return nil }
        return WeeklyReportData.trailingDays(
            endingOn: yesterday, count: 7,
            allFoodEntries: allFoodEntries, allTrainingEntries: allTrainingEntries,
            setupIndex: setupIndex, baseCaloriesGoal: baseCaloriesGoal, baseProteinGoal: baseProteinGoal,
            stepsIndex: homeWeeklySteps, activityLevel: settings.activityLevel
        )
    }

    func weekReport(for date: Date) -> WeeklyReportData? {
        WeeklyReportData.forWeekContaining(
            date: date,
            allFoodEntries: allFoodEntries, allTrainingEntries: allTrainingEntries,
            setupIndex: setupIndex, baseCaloriesGoal: baseCaloriesGoal, baseProteinGoal: baseProteinGoal,
            stepsIndex: homeWeeklySteps.merging(reportWeekSteps) { _, week in week },
            activityLevel: settings.activityLevel
        )
    }

    /// Opens the report picked in the calendar: the last seven days, or the week of an earlier date. A week further
    /// back than the home screen's 30 days first gets its steps from Health, otherwise it would show no step wins.
    func openCalendarReport(for date: Date) {
        isShowingCalendar = false
        calendarReportDate = date
        reportWeekSteps = [:]

        // the calendar has to be gone before the next sheet can come up
        let closingTime = 0.4
        guard !Calendar.current.isDateInToday(date), let week = WeeklyReportData.week(containing: date) else {
            DispatchQueue.main.asyncAfter(deadline: .now() + closingTime) { self.isShowingWeeklyReport = true }
            return
        }

        let closed = DispatchTime.now() + closingTime
        let opening = ReportOpening { [weak self] in self?.isShowingWeeklyReport = true }
        HealthKitManager.shared.fetchSteps(from: week.monday, to: week.sunday) { [weak self] steps in
            DispatchQueue.main.async {
                self?.reportWeekSteps = steps
                DispatchQueue.main.asyncAfter(deadline: max(closed, .now())) { opening.open() }
            }
        }
        // Health can be slow to answer: the report opens anyway and the steps join it when they come
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { opening.open() }
    }

    /// Lets the first of two callers open the report, once.
    private final class ReportOpening {
        private var action: (() -> Void)?
        init(_ action: @escaping () -> Void) { self.action = action }
        func open() {
            action?()
            action = nil
        }
    }

    var activeWeeklyReport: WeeklyReportData? {
        if let calDate = calendarReportDate {
            return Calendar.current.isDateInToday(calDate) ? trailingSevenDayReport : weekReport(for: calDate)
        }
        return trailingSevenDayReport
    }

    func weightEntriesForReport(_ report: WeeklyReportData) -> [(date: String, weight: Double)] {
        WeighInDay.entries(of: allBodyMetrics, from: report.weekStart, to: report.weekEnd)
    }

    func avgTrainingCaloriesForReport(_ report: WeeklyReportData) -> Double {
        let calendar = Calendar.current
        let reportTraining = allTrainingEntries.filter {
            let d = calendar.startOfDay(for: $0.date)
            return d >= report.weekStart && d <= report.weekEnd
        }
        return reportTraining.reduce(0.0) { $0 + $1.caloriesBurned } / Double(max(report.days.count, 1))
    }

    func markWeeklyReportViewed(_ weekID: String) {
        UserDefaults.standard.set(weekID, forKey: "lastViewedWeeklyReportID")
    }
}

// MARK: - Adaptive Calories
extension HomeViewModel {
    /// The four weeks before today as the adaptive engine reads them: what was logged, each day's base and the
    /// workout bonus the day target gave.
    func adaptiveDayInputs(today: Date = Date()) -> [AdaptiveCalories.DayInput] {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: today)
        return (1...AdaptiveCalories.windowDays).compactMap { back in
            guard let date = calendar.date(byAdding: .day, value: -back, to: todayStart) else { return nil }
            let dateID = DateFormatter.yyyyMMdd.string(from: date)
            let setup = setupIndex[dateID]
            let dayTraining = trainingByDate[dateID] ?? []
            let base = setup?.resolvedBaseCalories(for: date, fallback: baseCaloriesGoal) ?? baseCaloriesGoal
            let protein = setup?.resolvedBaseProtein(for: date, fallback: baseProteinGoal) ?? baseProteinGoal
            let targets = DayProgressEngine.targets(
                baseCalories: base,
                baseProtein: protein,
                mode: DayMode.fromStoredValue(setup?.mode),
                trainingCalories: dayTraining.reduce(0) { $0 + $1.caloriesBurned },
                uploadedSteps: dayTraining.reduce(0) { $0 + max($1.steps ?? 0, 0) },
                activityLevel: settings.activityLevel,
                date: date
            )
            return AdaptiveCalories.DayInput(
                date: date,
                intake: (foodByDate[dateID] ?? []).reduce(0) { $0 + $1.calories },
                baseCalories: base,
                calorieBonus: targets.calorieBonus
            )
        }
    }

    func rebuildAdaptiveEstimate(today: Date = Date()) {
        let ledger = DayZoneStore.current()
        let weighIns = allBodyMetrics
            .filter { $0.weightKg > 0 }
            .map { AdaptiveCalories.WeighIn(date: WeighInDay.date(for: $0.date, ledger: ledger), kg: $0.weightKg) }
        cachedAdaptiveEstimate = AdaptiveCalories.estimate(
            days: adaptiveDayInputs(today: today),
            weighIns: weighIns,
            goal: settings.goal,
            gender: settings.gender,
            today: today
        )
    }

    /// Once a week, and as soon as there is enough data after the switch is turned on, the base target takes one
    /// step (at most 200 kcal) toward what the diary and the scale suggest.
    func applyAdaptiveCaloriesIfNeeded(today: Date = Date()) {
        guard settings.useAdaptiveCalories, let estimate = cachedAdaptiveEstimate, estimate.isReady else { return }
        let weekID = AdaptiveCalories.weekID(for: today)
        guard settings.adaptiveWeekID != weekID else { return }
        let current = settings.adaptiveBaseCalories > 0 ? settings.adaptiveBaseCalories : manualBaseCaloriesGoal
        let next = AdaptiveCalories.nextBase(current: current, suggested: estimate.suggestedBase)
        settings.adaptiveBaseCalories = next
        settings.adaptiveWeekID = weekID
        UserDefaults.standard.set(next, forKey: AdaptiveSettingsKeys.baseCalories)
        UserDefaults.standard.set(weekID, forKey: AdaptiveSettingsKeys.weekID)
        ICloudSettingsSync.pushToICloud()
    }
}

// MARK: - HealthKit & Weight
extension HomeViewModel {
    /// Every 6 hours: brings in each day's weigh-in from Apple Health since the last sync (up to 60 days back the
    /// first time), not just the latest one, so the adaptive target sees the whole trend.
    func syncWeightFromHealthKit() {
        guard let modelContext else { return }
        let metrics = self.allBodyMetrics
        let now = Date()
        let lastSync = UserDefaults.standard.object(forKey: "lastHealthWeightSyncDate") as? Date ?? .distantPast
        guard now.timeIntervalSince(lastSync) > 6 * 3600 else { return }
        let calendar = Calendar.current
        let earliest = calendar.date(byAdding: .day, value: -Self.healthWeightImportDays, to: now) ?? now
        let start = max(lastSync, earliest)

        HealthKitManager.shared.fetchBodyMetrics(from: start, to: now) { [weak self] snapshots in
            guard let self else { return }
            let newSnapshots = Self.healthWeightsToImport(
                snapshots, existingDates: metrics.map(\.date), after: lastSync, ledger: DayZoneStore.current()
            )
            UserDefaults.standard.set(now, forKey: "lastHealthWeightSyncDate")
            guard let latest = newSnapshots.last else { return }

            for snapshot in newSnapshots {
                modelContext.insert(BodyMetricEntry(
                    date: snapshot.date, weightKg: snapshot.weightKg,
                    bodyFatPercent: snapshot.bodyFatPercent, musclePercent: snapshot.musclePercent,
                    source: "Apple Health"
                ))
            }

            let currentLatest = metrics.map(\.date).max()
            if BodyMetricProfileSync.shouldPromoteProfileWeight(
                candidateDate: WeighInDay.date(for: latest.date),
                currentLatestDate: currentLatest.map { WeighInDay.date(for: $0) }
            ) { self.onWeightChanged?(latest.weightKg) }

            self.sendWeightSyncNotification(snapshot: latest, count: newSnapshots.count)
        }
    }

    static let healthWeightImportDays = 60

    /// One weigh-in per day that the diary does not have yet, newer than the last sync, oldest first.
    nonisolated static func healthWeightsToImport(
        _ snapshots: [HealthBodyMetricSnapshot],
        existingDates: [Date],
        after lastSync: Date,
        ledger: DayZoneLedger = DayZoneLedger(baseZone: TimeZone.current.identifier)
    ) -> [HealthBodyMetricSnapshot] {
        var knownDays = Set(existingDates.map { ledger.day(containing: $0) })
        var result: [HealthBodyMetricSnapshot] = []
        for snapshot in snapshots.sorted(by: { $0.date < $1.date }) where snapshot.date > lastSync && snapshot.weightKg > 0 {
            let day = ledger.day(containing: snapshot.date)
            guard !knownDays.contains(day) else { continue }
            knownDays.insert(day)
            result.append(snapshot)
        }
        return result
    }

    private func sendWeightSyncNotification(snapshot: HealthBodyMetricSnapshot, count: Int = 1) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            let content = UNMutableNotificationContent()
            content.title = "ShapeForge"
            content.body = count > 1
                ? "Synced \(count) weigh-ins from Apple Health, latest \(String(format: "%.1f", snapshot.weightKg)) kg"
                : "Synced from Apple Health: \(String(format: "%.1f", snapshot.weightKg)) kg"
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "fitmaks.weight.sync.\(Date().timeIntervalSince1970)", content: content, trigger: nil))
        }
    }
}
