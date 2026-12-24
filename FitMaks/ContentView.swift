import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Main Home Screen
/// Holds how far back the diary is loaded. The home screen keeps the last 120 days in memory; when the calendar
/// or the day arrows go further back, the window grows to take in that month.
struct HomeRootView: View {
    @State private var historyStart = DiaryHistoryWindow.defaultStart()
    @Bindable private var importInbox = DataImportInbox.shared

    var body: some View {
        ContentView(historyStart: historyStart) { date in
            let wanted = DiaryHistoryWindow.start(covering: date)
            if wanted < historyStart { historyStart = wanted }
        }
        // a data file opened from another app ("Open in ShapeForge")
        .sheet(item: $importInbox.pending) { request in
            DataImportSheet(request: request)
                .presentationDetents([.large])
        }
        #if DEBUG
        .onAppear {
            // UI tests only: open the import sheet on a file, as if it came from another app
            if let path = UserDefaults.standard.string(forKey: "debugImportFile") {
                importInbox.pending = DataImportRequest(url: URL(fileURLWithPath: path))
            }
        }
        #endif
    }
}

enum DiaryHistoryWindow {
    static let defaultDays = 120

    static func defaultStart(now: Date = Date(), calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: -defaultDays, to: now) ?? now)
    }

    /// Far enough back for the whole month `date` is in, with the week rows that begin in the month before.
    static func start(covering date: Date, calendar: Calendar = .current) -> Date {
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
        return calendar.startOfDay(for: calendar.date(byAdding: .day, value: -14, to: monthStart) ?? monthStart)
    }
}

struct ContentView: View {
    @Environment(\.modelContext) var modelContext
    @Environment(\.scenePhase) var scenePhase
    @AppStorage("seenAchievementUnlockIDs") private var seenAchievementUnlockIDs = ""
    @Query var allFoodEntries: [FoodEntry]
    @Query var allTrainingEntries: [TrainingEntry]
    @Query var allDailySetups: [DailySetup]
    @Query var favorites: [FavoriteFood]
    @Query(sort: \BodyMetricEntry.date, order: .reverse) var allBodyMetrics: [BodyMetricEntry]

    /// asks the root to load the diary far enough back to show this date
    let requestHistory: (Date) -> Void

    init(historyStart: Date, requestHistory: @escaping (Date) -> Void) {
        self.requestHistory = requestHistory
        let cutoff = historyStart
        _allFoodEntries = Query(
            filter: #Predicate<FoodEntry> { $0.date >= cutoff },
            sort: \FoodEntry.date,
            order: .forward
        )
        _allTrainingEntries = Query(
            filter: #Predicate<TrainingEntry> { $0.date >= cutoff },
            sort: \TrainingEntry.date,
            order: .forward
        )
    }

    @AppStorage("userGender") fileprivate var gender: String = "Male"
    @AppStorage("userAge") fileprivate var age: Int = 30
    @AppStorage("userWeight") var weight: Double = 80.0
    @AppStorage("userHeight") fileprivate var height: Double = 180.0
    @AppStorage("userGoal") fileprivate var goal: String = "Lose Weight"
    @AppStorage("userActivity") fileprivate var activityLevel: String = "Moderate"
    @AppStorage("useCustomGoals") fileprivate var useCustomGoals: Bool = false
    @AppStorage("customCalories") fileprivate var customCalories: Double = 0.0
    @AppStorage("customProtein") fileprivate var customProtein: Double = 0.0
    @AppStorage("macroRestriction") fileprivate var macroRestriction: String = "none"
    @AppStorage("customFat") fileprivate var customFat: Double = 0.0
    @AppStorage("customCarbs") fileprivate var customCarbs: Double = 0.0
    @AppStorage(AdaptiveSettingsKeys.enabled) fileprivate var useAdaptiveCalories: Bool = false
    @AppStorage(AdaptiveSettingsKeys.baseCalories) fileprivate var adaptiveBaseCalories: Double = 0.0
    @AppStorage(AdaptiveSettingsKeys.weekID) fileprivate var adaptiveWeekID: String = ""
    @AppStorage(AppTheme.storageKey) private var selectedThemeID = AppTheme.defaultID

    @State var viewModel = HomeViewModel()
    @State private var syncTask: Task<Void, Never>?
    @State private var isShowingCopyDayDialog = false
    @State private var isShowingClearDayConfirm = false


    // MARK: - Settings Bridge

    fileprivate func makeSettings() -> UserSettings {
        UserSettings(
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

    var settingsSignature: String {
        "\(gender)|\(age)|\(weight)|\(height)|\(goal)|\(activityLevel)|\(useCustomGoals)|\(customCalories)|\(customProtein)|\(macroRestriction)|\(customFat)|\(customCarbs)|\(useAdaptiveCalories)|\(adaptiveBaseCalories)|\(adaptiveWeekID)"
    }

    // MARK: - Thin Wrappers (body readability)

    var currentDayMode: DayMode { viewModel.currentDayMode }
    var dailyFoodEntries: [FoodEntry] { viewModel.cachedDailyFood }
    var dailyTrainingEntries: [TrainingEntry] { viewModel.cachedDailyTraining }
    var dailyFeed: [TimelineItem] { viewModel.cachedDailyFeed }
    var visibleProcessingItems: [ProcessingItem] {
        viewModel.processingItems
            .filter { item in
                guard let targetDate = item.targetDate else { return true }
                return Calendar.current.isDate(targetDate, inSameDayAs: viewModel.selectedDate)
            }
            .reversed()
    }
    var dailyCaloriesConsumed: Double { viewModel.cachedDailyCalories }
    var dailyCaloriesRemaining: Double { viewModel.dailyCaloriesRemaining }
    var dailyProtein: Double { viewModel.cachedDailyProtein }
    var dailyCarbs: Double { viewModel.cachedDailyCarbs }
    var dailyFat: Double { viewModel.cachedDailyFat }
    var dailyTrainingCalories: Double { viewModel.cachedDailyTrainingCalories }
    var maxCalories: Double { viewModel.maxCalories }
    var targetProtein: Double { viewModel.targetProtein }
    var targetCarbs: Double { viewModel.targetCarbs }
    var targetFat: Double { viewModel.targetFat }
    var targetSteps: Double { viewModel.targetSteps }
    var baseTargetCarbs: Double { viewModel.baseTargetCarbs }
    var dailyProgress: DayProgress { viewModel.dailyProgress }
    var isPerfectPastDay: Bool { viewModel.isPerfectPastDay }
    var calorieGoalBonus: Double { viewModel.calorieGoalBonus }
    var proteinGoalBonus: Double { viewModel.proteinGoalBonus }
    var selectedBaseCaloriesGoal: Double { viewModel.selectedBaseCaloriesGoal(for: viewModel.selectedDate) }
    var selectedBaseProteinGoal: Double { viewModel.selectedBaseProteinGoal(for: viewModel.selectedDate) }
    var homePerfectStreak: Int { viewModel.cachedPerfectStreak }
    var homeLast30Stats: [DayProgress] { viewModel.cachedLast30Stats }
    var homeRecentSevenDayStats: [DayProgress] { viewModel.cachedRecentSevenDayStats }
    var homeAchievementCollection: StatsAchievementCollection { viewModel.cachedAchievementCollection }
    var calculatedCalories: Double { viewModel.calculatedCalories }
    var calculatedProtein: Double { viewModel.calculatedProtein }
    var baseCaloriesGoal: Double { viewModel.baseCaloriesGoal }
    var baseProteinGoal: Double { viewModel.baseProteinGoal }
    var dailyUploadedTrainingSteps: Double { viewModel.cachedDailyUploadedSteps }
    var copyablePlanDates: [Date] { viewModel.cachedCopyablePlanDates }

    // MARK: - Body

    
    fileprivate func syncViewModel(includeStats: Bool = true) {
        viewModel.sync(
            settings: makeSettings(),
            allDailySetups: allDailySetups,
            allFoodEntries: allFoodEntries,
            allTrainingEntries: allTrainingEntries,
            allBodyMetrics: allBodyMetrics,
            modelContext: modelContext,
            includeStats: includeStats
        )
    }

    fileprivate func debouncedSync(includeStats: Bool = true) {
        syncTask?.cancel()
        syncTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 50_000_000)
            guard !Task.isCancelled else { return }
            syncViewModel(includeStats: includeStats)
        }
    }

    var body: some View {
        ZStack {
            homeBackground

            VStack(spacing: 10) {
                homeHeader
                dailyCommandCard
                if viewModel.shouldShowWeeklyBanner, let report = viewModel.cachedPreviousWeekReport {
                    WeeklyReportBanner(report: report) {
                        viewModel.calendarReportDate = nil
                        viewModel.isShowingWeeklyReport = true
                    }
                    .padding(.horizontal, 15)
                }
                timelinePanel
                bottomDock
            }
            .padding(.top, 8)
            .blur(radius: (viewModel.selectedEntryForEdit != nil || viewModel.selectedTrainingDetail != nil) ? 15 : 0)

            if let banner = viewModel.achievementBanner {
                Color.appScrim
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(12)

                StatsAchievementUnlockPopup(
                    achievement: banner,
                    onPost: {
                        viewModel.postAchievementBanner()
                    },
                    onDismiss: {
                        viewModel.dismissAchievementBanner()
                    }
                )
                .padding(.horizontal, 24)
                .transition(.scale(scale: 0.94).combined(with: .opacity))
                .zIndex(13)
            }

            if let entry = viewModel.selectedEntryForEdit {
                Color.appScrim
                    .edgesIgnoringSafeArea(.all)
                    .onTapGesture { withAnimation { viewModel.selectedEntryForEdit = nil } }
                AIChatEditView(
                    entry: entry,
                    onShare: {
                        viewModel.livePayload = foodSharePayload(for: entry)
                    },
                    onDelete: { UIImpactFeedbackGenerator(style: .medium).impactOccurred(); viewModel.deleteFoodEntry(entry); withAnimation { viewModel.selectedEntryForEdit = nil } },
                    onDone: { syncViewModel(); withAnimation { viewModel.selectedEntryForEdit = nil } }
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }

            if let training = viewModel.selectedTrainingDetail {
                Color.appScrim
                    .edgesIgnoringSafeArea(.all)
                    .onTapGesture { withAnimation { viewModel.selectedTrainingDetail = nil } }
                TrainingDetailOverlay(
                    entry: training,
                    onShare: {
                        viewModel.livePayload = workoutSharePayload(for: training)
                    },
                    onDone: { withAnimation { viewModel.selectedTrainingDetail = nil } }
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        
        .fullScreenCover(isPresented: $viewModel.isShowingMyFood, onDismiss: { viewModel.isBuildMealMode = false }) {
            MyFoodView(
                isSelectionMode: viewModel.isSelectionModeForFridge,
                initialTab: viewModel.initialMyFoodTab,
                initialBuildMode: viewModel.isBuildMealMode,
                selectedDate: viewModel.selectedDate,
                processingItems: $viewModel.fridgeProcessingItems,
                pendingAIReview: $viewModel.pendingAIReview,
                aiErrorMessage: $viewModel.aiErrorMessage,
                isShowingPaywall: $viewModel.isShowingPaywall,
                onProcessQueue: viewModel.processFridgeQueue,
                onScanReceiptQueue: viewModel.processReceiptQueue,
                onConfirmReview: { review, items in viewModel.confirmAIReview(review, selectedItems: items) },
                onRecalculateReview: { review in viewModel.retryReviewIgnoringCache(review) }
            )
        }
        .fullScreenCover(isPresented: $viewModel.isShowingProfile, onDismiss: { ICloudSettingsSync.pushToICloud() }) {
            ProfileView(
                gender: $gender, age: $age, weight: $weight, height: $height,
                goal: $goal, activityLevel: $activityLevel,
                useCustomGoals: $useCustomGoals,
                customCalories: $customCalories, customProtein: $customProtein,
                macroRestriction: $macroRestriction,
                customFat: $customFat, customCarbs: $customCarbs,
                useAdaptiveCalories: $useAdaptiveCalories,
                adaptiveBaseCalories: $adaptiveBaseCalories,
                adaptiveWeekID: $adaptiveWeekID,
                calculatedCalories: calculatedCalories, calculatedProtein: calculatedProtein,
                adaptiveEstimate: viewModel.cachedAdaptiveEstimate,
                postOptions: universalPostOptions()
            )
        }
        .sheet(isPresented: $viewModel.isShowingWeeklyReport, onDismiss: {
            viewModel.calendarReportDate = nil
        }) {
            if let report = viewModel.activeWeeklyReport {
                WeeklyReportSheet(
                    report: report,
                    weightEntries: viewModel.weightEntriesForReport(report),
                    baseCalories: viewModel.baseCaloriesGoal,
                    baseProtein: viewModel.baseProteinGoal,
                    avgTrainingCalories: viewModel.avgTrainingCaloriesForReport(report),
                    userName: AuthService.shared.displayName
                ) {
                    viewModel.isShowingWeeklyReport = false
                    let snapshot = FitMaksShareWeeklySnapshot(
                        dateRange: report.dateRangeLabel,
                        score: report.weeklyScore,
                        scoreLabel: "\(report.scoreEmoji) \(report.scoreLabel)",
                        perfectDays: report.perfectDays,
                        avgCalories: "\(Int(report.avgCalories)) kcal",
                        avgProtein: "\(Int(report.avgProtein))g",
                        avgCarbs: "\(Int(report.avgCarbs))g",
                        avgFat: "\(Int(report.avgFat))g",
                        totalSteps: Int(report.totalSteps).formatted(),
                        dayResults: report.days.map {
                            FitMaksShareWeeklyDay(
                                label: ShareFormatters.shortWeekdayName(for: $0.date).uppercased(),
                                dayNumber: "\($0.date.formatted(.dateTime.day()))",
                                modeEmoji: $0.mode.emoji,
                                modeLabel: viewModel.modeLabel($0.mode),
                                isPerfect: $0.isPerfect,
                                calorieWin: $0.calorieWin,
                                proteinWin: $0.proteinWin,
                                stepWin: $0.stepWin
                            )
                        },
                        scoreColor: report.scoreColor
                    )
                    viewModel.livePayload = .weeklyReport(snapshot)
                }
                .onAppear {
                    if let prev = viewModel.cachedPreviousWeekReport, report.weekID == prev.weekID {
                        viewModel.markWeeklyReportViewed(report.weekID)
                    }
                }
                .presentationDetents([.large])
            }
        }
        .sheet(isPresented: $viewModel.isShowingStats) {
            StatsView(
                allFoodEntries: allFoodEntries,
                allTrainingEntries: allTrainingEntries,
                allSetups: allDailySetups,
                bodyMetrics: allBodyMetrics,
                baseCalories: viewModel.baseCaloriesGoal,
                baseProtein: viewModel.baseProteinGoal,
                postOptions: universalPostOptions(),
                onLast7DaysReport: {
                    viewModel.isShowingStats = false
                    viewModel.calendarReportDate = Date()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        viewModel.isShowingWeeklyReport = true
                    }
                }
            )
        }
        .fullScreenCover(isPresented: $viewModel.isShowingAchievements) {
            AchievementsView(
                allFoodEntries: allFoodEntries,
                allTrainingEntries: allTrainingEntries,
                allSetups: allDailySetups,
                baseCalories: viewModel.baseCaloriesGoal,
                baseProtein: viewModel.baseProteinGoal,
                postOptions: universalPostOptions()
            )
        }
        .fullScreenCover(item: $viewModel.livePayload) { payload in
            FitMaksLiveView(payload: payload, options: universalPostOptions())
        }
        .sheet(isPresented: $viewModel.isShowingAIAssistant) {
            AIAssistantView(
                selectedDate: viewModel.selectedDate,
                consumedCalories: dailyCaloriesConsumed,
                consumedProtein: dailyProtein,
                consumedCarbs: dailyCarbs,
                consumedFat: dailyFat,
                targetCalories: maxCalories,
                targetProtein: targetProtein,
                targetCarbs: targetCarbs,
                targetFat: targetFat,
                foods: dailyFoodEntries,
                trainings: dailyTrainingEntries,
                favorites: favorites
            ).presentationDetents([.large])
        }
        .sheet(isPresented: $viewModel.isShowingGoalBreakdown) {
            DailyCalorieBreakdownSheet(
                entries: dailyFoodEntries,
                selectedDate: viewModel.selectedDate,
                section: viewModel.selectedGoalBreakdownSection,
                dayMode: currentDayMode,
                trainingCalories: dailyTrainingCalories,
                baseCalories: selectedBaseCaloriesGoal,
                calorieBonus: calorieGoalBonus,
                targetCalories: maxCalories,
                consumedCalories: dailyCaloriesConsumed,
                baseProtein: selectedBaseProteinGoal,
                proteinBonus: proteinGoalBonus,
                targetProtein: targetProtein,
                consumedProtein: dailyProtein,
                baseCarbs: baseTargetCarbs,
                targetCarbs: targetCarbs,
                consumedCarbs: dailyCarbs,
                targetFat: targetFat,
                consumedFat: dailyFat,
                actualSteps: viewModel.dailySteps,
                uploadedSteps: dailyUploadedTrainingSteps,
                stepBonus: dailyProgress.stepBonus,
                targetSteps: targetSteps,
                calorieFloor: dailyProgress.calorieFloor
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $isShowingCopyDayDialog) {
            CopyDayPickerSheet(
                dates: copyablePlanDates,
                allFoodEntries: allFoodEntries
            ) { sourceDate in
                viewModel.copyDayEntries(from: sourceDate)
            }
        }
        .confirmationDialog("Clear this day?", isPresented: $isShowingClearDayConfirm, titleVisibility: .visible) {
            Button("Delete all entries", role: .destructive) { viewModel.clearSelectedDay() }
        } message: {
            Text("Food, training, and the selected plan for this day will be deleted.")
        }
        .alert(AIConsent.alertTitle(for: viewModel.aiErrorMessage), isPresented: Binding(
            // My Food covers this screen and shows these messages itself
            get: { viewModel.aiErrorMessage != nil && !viewModel.isShowingMyFood },
            set: { if !$0 { viewModel.aiErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.aiErrorMessage ?? "The AI request failed.")
        }
        .alert(
            "Already logged?",
            isPresented: Binding(
                get: { viewModel.aiErrorMessage == nil && !viewModel.duplicateTrainingPrompts.isEmpty },
                set: { _ in }
            ),
            presenting: viewModel.duplicateTrainingPrompts.first
        ) { _ in
            Button("Skip", role: .cancel) { viewModel.resolveDuplicateTraining(addAnyway: false) }
            Button("Add anyway") { viewModel.resolveDuplicateTraining(addAnyway: true) }
        } message: { prompt in
            Text(viewModel.duplicateTrainingMessage(for: prompt))
        }
        .sheet(item: Binding<AIResultReview?>(
            get: { viewModel.isShowingMyFood ? nil : viewModel.pendingAIReview },
            set: { viewModel.pendingAIReview = $0 }
        )) { review in
            AIResultReviewSheet(
                review: review,
                onCancel: { viewModel.pendingAIReview = nil },
                onRecalculate: { viewModel.retryReviewIgnoringCache(review) },
                onConfirm: { items in
                    viewModel.confirmAIReview(review, selectedItems: items)
                    viewModel.pendingAIReview = nil
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .applyStateObservers(self)
        .overlay {
            if viewModel.isShowingSourceDialog {
                ZStack {
                    Rectangle()
                        .fill(Color.black.opacity(isLightAppTheme() ? 0.36 : 0.72))

                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .opacity(isLightAppTheme() ? 0.80 : 0.26)
                }
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { viewModel.isShowingSourceDialog = false } }
                .transition(.opacity)

                VStack {
                    Spacer()
                    NewEntrySheet(
                        onFromFridge: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.isSelectionModeForFridge = true; viewModel.initialMyFoodTab = 0; viewModel.isShowingMyFood = true },
                        onFromMeals: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.isSelectionModeForFridge = true; viewModel.initialMyFoodTab = 1; viewModel.isShowingMyFood = true },
                        onBuildMeal: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.isBuildMealMode = true; viewModel.isShowingMyFood = true },
                        onCamera: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.pickingMode = .food; viewModel.isShowingCamera = true },
                        onLibrary: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.pickingMode = .food; viewModel.isShowingPhotoPicker = true },
                        onTypeText: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.isShowingTextEntry = true },
                        onTraining: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.pickingMode = .training; viewModel.isShowingPhotoPicker = true },
                        onTypeTraining: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.isShowingTrainingTextEntry = true },
                        onFAQ: { withAnimation { viewModel.isShowingSourceDialog = false }; viewModel.isShowingFAQ = true },
                        onCancel: { withAnimation(.easeOut(duration: 0.2)) { viewModel.isShowingSourceDialog = false } }
                    )
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .ignoresSafeArea(.container, edges: .bottom)
                .zIndex(1)
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.88), value: viewModel.isShowingSourceDialog)
        .sheet(isPresented: $viewModel.isShowingFAQ) {
            FAQSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: Binding(
            get: { viewModel.isShowingPaywall && !viewModel.isShowingMyFood },
            set: { viewModel.isShowingPaywall = $0 }
        )) {
            PaywallView()
        }
        .background {
            TextInputAlert(
                title: "What did you eat?",
                placeholder: "E.g. 200g chicken and rice",
                isPresented: $viewModel.isShowingTextEntry,
                onSubmit: { text in viewModel.manualText = text; viewModel.submitManualFoodText() }
            )
            TextInputAlert(
                title: "Describe your workout",
                placeholder: "E.g. 40 min run 5km",
                isPresented: $viewModel.isShowingTrainingTextEntry,
                onSubmit: { text in viewModel.manualText = text; viewModel.submitManualTrainingText() }
            )
        }
        .fullScreenCover(isPresented: $viewModel.isShowingCamera) {
            ImagePicker(selectedImage: $viewModel.selectedCameraImage, sourceType: .camera)
        }
        .onChange(of: viewModel.selectedCameraImage) { _, newValue in
            viewModel.handleCameraImage(newValue)
        }
        .photosPicker(isPresented: $viewModel.isShowingPhotoPicker, selection: $viewModel.selectedPhotoItems, maxSelectionCount: 5, matching: .images)
        .onChange(of: viewModel.selectedPhotoItems) { _, newItems in
            viewModel.handleSelectedPhotoItems(newItems)
        }
        .sheet(isPresented: $viewModel.isShowingCalendar) {
            CustomCalendarView(
                selectedDate: $viewModel.selectedDate,
                allEntries: allFoodEntries,
                allTrainingEntries: allTrainingEntries,
                baseCalories: baseCaloriesGoal,
                baseProtein: baseProteinGoal,
                targetSteps: targetSteps,
                allSetups: allDailySetups,
                onVisibleMonth: { monthStart in requestHistory(monthStart) },
                onWeeklyReport: { date in viewModel.openCalendarReport(for: date) }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: - UI Components

    private var homeBackground: some View {
        HomeBackground()
    }

    private var homeHeader: some View {
        let pastel = isPastelDayTheme()
        // the header is navigation, not data: white in every theme
        let headerAccent = Color.appText
        let assistantAccent = Color.appText

        return HStack(spacing: 10) {
            statsShortcutButton

            Spacer()

            HStack(spacing: 8) {
                Button(action: { viewModel.changeDate(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(headerAccent)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(themeChromeGradient()))
                        .overlay(Circle().stroke(headerAccent.opacity(pastel ? 0.24 : 0.14), lineWidth: 1))
                }

                Button(action: { viewModel.isShowingCalendar = true }) {
                    Text(viewModel.formatDate(viewModel.selectedDate))
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(headerAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(minWidth: 82)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(themeCardGradient()))
                        .overlay(Capsule().stroke(headerAccent.opacity(pastel ? 0.22 : 0.18), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button(action: { viewModel.changeDate(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(headerAccent)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(themeChromeGradient()))
                        .overlay(Circle().stroke(headerAccent.opacity(pastel ? 0.24 : 0.14), lineWidth: 1))
                }
                .opacity(Calendar.current.isDateInTomorrow(viewModel.selectedDate) ? 0 : 1)
                .disabled(Calendar.current.isDateInTomorrow(viewModel.selectedDate))
            }

            Spacer()

            HStack(spacing: 10) {
                HomeIconButton(systemName: "sparkles", color: assistantAccent) {
                    if SubscriptionManager.shared.isPro {
                        viewModel.isShowingAIAssistant = true
                    } else {
                        viewModel.isShowingPaywall = true
                    }
                }
                .accessibilityIdentifier("aiAssistantButton")
            }
        }
        .padding(.horizontal, 16)
    }

    private var statsShortcutButton: some View {
        // the streak button is a control, so it is white, not a data colour
        let streak: Color = .appText
        let streakEnd: Color = Color.appText.opacity(0.7)
        return Button {
            viewModel.isShowingStats = true
        } label: {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    Circle()
                        .fill(themeChromeGradient())

                    Circle()
                        .trim(from: 0, to: CGFloat(min(Double(homePerfectStreak) / 7, 1)))
                        .stroke(
                            streak,
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .padding(4)

                    Image(systemName: homePerfectStreak >= 7 ? "flame.fill" : "flame")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [streak, streakEnd],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: streak.opacity(0.35), radius: homePerfectStreak > 0 ? 8 : 0)
                }
                .frame(width: 42, height: 42)
                .overlay(Circle().stroke(streak.opacity(0.22), lineWidth: 1))
                .shadow(color: themeShadowColor().opacity(0.85), radius: 12)

                Text("\(homePerfectStreak)/7")
                    .font(.system(size: 8, weight: .heavy))
                    .foregroundColor(homePerfectStreak >= 7 ? .appAccentText : streak)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(homePerfectStreak >= 7 ? streak : Color.appBackgroundStart))
                    .overlay(Capsule().stroke(streak.opacity(0.55), lineWidth: 1))
                    .offset(x: 7, y: 5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("statsButton")
        .accessibilityLabel("Open Streak Mode. Current streak \(homePerfectStreak) of 7 days.")
    }

    private var dailyCommandCard: some View {
        let pastel = isPastelDayTheme()

        return VStack(spacing: 11) {
            if AppTheme.current.isForge {
                let caloriesAboveTarget = dailyCaloriesConsumed > maxCalories
                ForgeHeroRow(
                    caloriesValue: ForgeFormat.thousands(caloriesAboveTarget ? dailyCaloriesConsumed - maxCalories : max(dailyCaloriesRemaining, 0)),
                    caloriesLabel: caloriesAboveTarget ? (dailyCaloriesConsumed > dailyProgress.calorieGraceLimit ? "over" : "grace") : "deficit",
                    caloriesTarget: maxCalories,
                    caloriesProgress: dailyCaloriesConsumed / max(maxCalories, 1),
                    caloriesOver: dailyCaloriesConsumed > dailyProgress.calorieGraceLimit,
                    protein: dailyProtein,
                    proteinTarget: targetProtein,
                    steps: dailyProgress.effectiveSteps,
                    stepsTarget: targetSteps,
                    onCalories: { viewModel.openGoalBreakdown(.calories) },
                    onProtein: { viewModel.openGoalBreakdown(.protein) },
                    onSteps: { viewModel.openGoalBreakdown(.steps) }
                )
            } else {
                HStack(spacing: 6) {
                    HomeMetricTile(
                        title: "Steps",
                        value: "\(Int(dailyProgress.effectiveSteps))",
                        subtitle: "of 10k",
                        progress: dailyProgress.stepWin
                            ? dailyProgress.effectiveSteps / max(targetSteps, 1)
                            : dailyProgress.countedSteps / max(targetSteps, 1),
                        bonusProgress: dailyProgress.stepWin ? 0 : dailyProgress.stepBonus / max(targetSteps, 1),
                        bonusColor: Color.dataSteps.opacity(0.55),
                        color: .dataSteps,
                        systemName: "shoeprints.fill"
                    )
                    .onTapGesture { viewModel.openGoalBreakdown(.steps) }

                    let caloriesAboveTarget = dailyCaloriesConsumed > maxCalories
                    let caloriesOutsideGrace = dailyCaloriesConsumed > dailyProgress.calorieGraceLimit
                    HomeMetricTile(
                        title: "Calories",
                        value: caloriesAboveTarget ? "\(Int(dailyCaloriesConsumed - maxCalories))" : "\(Int(max(dailyCaloriesRemaining, 0)))",
                        subtitle: caloriesAboveTarget ? (caloriesOutsideGrace ? "over" : "grace") : "deficit",
                        progress: dailyCaloriesConsumed / max(maxCalories, 1),
                        color: caloriesOutsideGrace ? .dataOver : .dataKcal,
                        systemName: caloriesOutsideGrace ? "exclamationmark.triangle.fill" : "flame.fill"
                    )
                    .onTapGesture { viewModel.openGoalBreakdown(.calories) }

                    HomeMetricTile(
                        title: "Protein",
                        value: "\(Int(dailyProtein))g",
                        subtitle: "of \(Int(targetProtein))g",
                        progress: dailyProtein / max(targetProtein, 1),
                        color: .dataProtein,
                        systemName: "drop.fill"
                    )
                    .onTapGesture { viewModel.openGoalBreakdown(.protein) }
                }
            }

            HStack(spacing: 8) {
                HomeCarbControlCard(
                    consumed: dailyCarbs,
                    baseTarget: baseTargetCarbs,
                    activeTarget: targetCarbs
                )
                .onTapGesture { viewModel.openGoalBreakdown(.carbs) }

                HomeFatControlCard(
                    consumed: dailyFat,
                    target: targetFat
                )
                .onTapGesture { viewModel.openGoalBreakdown(.fat) }
            }

            modeSelectorSection
        }
        .padding(12)
        .background(HomeStatsPanelBackground(isPerfectPastDay: isPerfectPastDay))
        .overlay(HomeStatsPanelCelebrationOverlay(isPerfectPastDay: isPerfectPastDay))
        .shadow(color: themeShadowColor().opacity(pastel ? 0.20 : 0.55), radius: isPerfectPastDay ? (pastel ? 8 : 12) : (pastel ? 7 : 10), x: 0, y: pastel ? 4 : 8)
        .padding(.horizontal, 15)
    }

    private var modeSelectorSection: some View {
        let pastel = isPastelDayTheme()
        let iphoneGlass = isIPhoneGlassTheme()

        return VStack(alignment: .leading, spacing: 7) {
            if shouldShowPlanPrompt {
                Text(Calendar.current.isDateInTomorrow(viewModel.selectedDate)
                     ? "What's the plan for tomorrow?"
                     : "What's your plan for today?")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .padding(.horizontal, 2)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            HStack(spacing: 7) {
                ForEach(DayMode.allCases, id: \.self) { mode in
                    let accentColor = modeAccentColor(mode, iphoneGlass: iphoneGlass)

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            viewModel.setDayMode(currentDayMode.toggled(mode), for: viewModel.selectedDate)
                        }
                    } label: {
                        let isSelected = currentDayMode.includes(mode)
                        if AppTheme.current.isForge {
                            ForgeModeLabel(systemName: forgeModeSymbol(mode), title: viewModel.modeLabel(mode), accent: accentColor, isSelected: isSelected)
                        } else {
                        // chosen: the theme gradient (selectionFill); the rest keep the neutral steel plate
                        let idlePlate: LinearGradient = pastel
                            ? LinearGradient(colors: [Color.appElevated, Color.appSurface], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [Color.appSurface, Color.appElevated], startPoint: .topLeading, endPoint: .bottomTrailing)
                        HStack(spacing: 5) {
                            Text(mode.emoji)
                                .font(.system(size: 14))
                            Text(viewModel.modeLabel(mode))
                                .font(.system(size: 10, weight: .heavy))
                        }
                        .foregroundColor(isSelected ? .appOnSelected : .appMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, pastel ? 6 : 5)
                        .selectionFill(isSelected, cornerRadius: 13, idle: .clear)
                        .background(
                            RoundedRectangle(cornerRadius: 13)
                                .fill(idlePlate)
                                .opacity(isSelected ? 0 : 1)
                        )
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 6)
            .padding(pastel ? 4 : 0)
            .background(
                Group {
                    if iphoneGlass {
                        RoundedRectangle(cornerRadius: 17)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.appSurface,
                                        Color.appElevated,
                                        Color.appSurface
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 17)
                                    .stroke(Color.appBorder, lineWidth: 1)
                            )
                    } else if pastel {
                        RoundedRectangle(cornerRadius: 17)
                            .fill(Color.appSurface.opacity(0.6))
                            .overlay(
                                RoundedRectangle(cornerRadius: 17)
                                    .stroke(Color.appBorder.opacity(0.8), lineWidth: 1)
                            )
                    }
                }
            )
        }
    }

    private var shouldShowPlanPrompt: Bool {
        let cal = Calendar.current
        let date = viewModel.selectedDate
        return (cal.isDateInToday(date) || cal.isDateInTomorrow(date)) && viewModel.setupIndex[DateFormatter.yyyyMMdd.string(from: date)] == nil
    }

    private func forgeModeSymbol(_ mode: DayMode) -> String {
        switch mode {
        case .chill: return "moon.zzz.fill"
        case .cardio: return "figure.run"
        case .gym, .cardioGym: return "dumbbell.fill"
        }
    }

    private func modeAccentColor(_ mode: DayMode, iphoneGlass: Bool) -> Color {
        // a day plan is a choice, not data: the chosen one is lit by selectionFill, the rest grey
        .appText
    }

    private var timelinePanel: some View {
        let pastel = isPastelDayTheme()

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("DIARY")
                    .font(.system(size: 8, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .tracking(0.5)

                Spacer()

                if viewModel.canClearSelectedDay {
                    Button {
                        isShowingClearDayConfirm = true
                    } label: {
                        // deleting the day is destructive: red
                        Text("Clear")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundColor(.dataOver.opacity(0.85))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.dataOver.opacity(0.1)))
                    }
                    .buttonStyle(.plain)
                }

                Text("\(dailyFeed.count) entries")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.appMuted)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.appSurface))
            }
            .padding(.horizontal, 3)

            ScrollView(showsIndicators: true) {
                LazyVStack(spacing: AppTheme.current.isForge ? 0 : 10) {
                    ForEach(visibleProcessingItems) { item in HomeProcessingRow(item: item) }

                    if dailyFeed.isEmpty && visibleProcessingItems.isEmpty {
                        emptyDiaryCard
                    } else {
                        ForEach(dailyFeed) { item in
                            switch item {
                            case .food(let entry):
                                HomeFoodRow(entry: entry)
                                    .onTapGesture { withAnimation(.spring()) { viewModel.selectedEntryForEdit = entry } }
                                    .swipeToDelete {
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                        withAnimation(.spring()) { viewModel.deleteFoodEntry(entry) }
                                    }
                            case .training(let entry):
                                HomeTrainingRow(entry: entry)
                                    .onTapGesture { withAnimation(.spring()) { viewModel.selectedTrainingDetail = entry } }
                                    .swipeToDelete {
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                        withAnimation(.spring()) { modelContext.delete(entry) }
                                    }
                            }
                        }
                    }
                }
                .padding(.bottom, 4)
            }
            .scrollIndicators(.visible)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(AppTheme.current.isForge ? AnyShapeStyle(ForgeHeat.plate) : AnyShapeStyle(themeCardGradient()))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
        )
        .shadow(color: themeShadowColor().opacity(pastel ? 0.14 : 0.5), radius: pastel ? 8 : 12, x: 0, y: pastel ? 3 : 8)
        .padding(.horizontal, 15)
    }

    private var emptyDiaryCard: some View {
        let pastel = isPastelDayTheme()
        let glass = isIPhoneGlassTheme()
        // an empty day is an invitation, not data: a neutral card; the "+" in the dock stays the one coloured button
        let accent = Color.appText
        let isTomorrow = Calendar.current.isDateInTomorrow(viewModel.selectedDate)
        // Forge's hero is taller, so the diary panel is shorter: a compact card keeps "Copy from another day" in view
        let forge = AppTheme.current.isForge

        return VStack(spacing: forge ? 10 : 14) {
            Button(action: { viewModel.isShowingSourceDialog = true }) {
                VStack(spacing: forge ? 10 : 15) {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.08))
                            .frame(width: forge ? 54 : 78, height: forge ? 54 : 78)

                        Image(systemName: "fork.knife.circle.fill")
                            .font(.system(size: forge ? 30 : 44))
                            .foregroundColor(accent.opacity(0.8))
                    }

                    VStack(spacing: 5) {
                        Text(isTomorrow ? "Plan tomorrow" : "Start this day")
                            .font(.headline)
                            .fontWeight(.black)
                            .foregroundColor(.appText)

                        Text(isTomorrow
                             ? "Pre-log meals and set your training mode."
                             : "Add food, scan a label, or drop a workout screenshot.")
                            .font(.subheadline)
                            .foregroundColor(.appMuted)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, forge ? 20 : 46)
                .padding(.horizontal, 18)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(
                            LinearGradient(
                                colors: glass
                                    ? [accent.opacity(0.04), Color.appSurface, Color.appElevated]
                                    : (pastel
                                        ? [Color.appElevated, Color.appSurface, Color.appElevated]
                                        : [accent.opacity(0.05), Color.appSurface.opacity(0.84), Color.appElevated]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if !copyablePlanDates.isEmpty {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    isShowingCopyDayDialog = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 13, weight: .black))

                        Text("Copy from another day")
                            .font(.system(size: 13, weight: .heavy))
                    }
                    .foregroundColor(.appText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.appSurface))
                    .overlay(
                        Capsule()
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var bottomDock: some View {
        let pastel = isPastelDayTheme()
        let iphoneGlass = isIPhoneGlassTheme()

        return HStack(spacing: 0) {
            HStack(spacing: 12) {
                HomeDockButton(title: "Food", systemName: "takeoutbag.and.cup.and.straw.fill") {
                    viewModel.isSelectionModeForFridge = false
                    viewModel.initialMyFoodTab = 0
                    viewModel.isShowingMyFood = true
                }

                HomeDockButton(title: "Post", systemName: "camera.fill") {
                    viewModel.livePayload = todaySharePayload()
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)

            Button(action: {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                viewModel.isShowingSourceDialog = true
            }) {
                ZStack {
                    Circle()
                        .fill(themePrimaryButtonGradient())
                        .frame(width: 62, height: 62)
                        .shadow(color: themeShadowColor().opacity(0.95), radius: 20, x: 0, y: 8)

                    Image(systemName: "plus")
                        .font(.system(size: 26, weight: .black))
                        .foregroundColor(.appAccentText)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add Entry")
            .accessibilityIdentifier("addEntryButton")
            .offset(y: -8)
            .padding(.horizontal, 10)

            HStack(spacing: 12) {
                HomeDockButton(title: "Badges", systemName: "medal.fill") {
                    viewModel.isShowingAchievements = true
                }

                HomeDockButton(title: "Profile", systemName: "person.crop.circle.badge.checkmark") {
                    viewModel.isShowingProfile = true
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .background(
            Rectangle()
                .fill(
                    AnyShapeStyle(
                        iphoneGlass
                            ? LinearGradient(
                                colors: [
                                    Color.appSurface.opacity(0.6),
                                    Color.appElevated
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            : themeCardGradient()
                    )
                )
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.appBorder)
                        .frame(height: 0.5)
                }
                .blur(radius: pastel ? 0 : 0.5)
        )
    }

}
extension View {
    func applyStateObservers(_ view: ContentView) -> some View {
        self
            .applyDataObservers(view)
            .applyEventObservers(view)
    }

    private func applyDataObservers(_ view: ContentView) -> some View {
        self
            .onChange(of: view.settingsSignature) { _, _ in view.debouncedSync() }
            .onChange(of: view.allDailySetups) { _, _ in view.debouncedSync(includeStats: !view.viewModel.isPerformingStartupHydration) }
            .onChange(of: view.allFoodEntries) { _, _ in view.debouncedSync(includeStats: !view.viewModel.isPerformingStartupHydration) }
            .onChange(of: view.allTrainingEntries) { _, _ in view.debouncedSync(includeStats: !view.viewModel.isPerformingStartupHydration) }
            .onChange(of: view.allBodyMetrics) { _, _ in view.debouncedSync(includeStats: false) }
    }

    private func applyEventObservers(_ view: ContentView) -> some View {
        self
            .onAppear {
                view.viewModel.onWeightChanged = { newWeight in
                    UserDefaults.standard.set(newWeight, forKey: "userWeight")
                }
                view.syncViewModel()
                view.viewModel.onAppear()
            }
            .onChange(of: view.viewModel.selectedDate) { _, newDate in
                view.requestHistory(newDate)
                view.viewModel.handleDateChange(newDate)
            }
            .onChange(of: view.scenePhase) { _, phase in
                switch phase {
                case .background:
                    view.viewModel.noteEnteredBackground()
                case .active:
                    // back from the background: a new day may have begun, and steps, weigh-ins and reminders are stale
                    guard view.viewModel.handleBecameActive() else { return }
                    view.syncViewModel()
                    view.viewModel.refreshLiveData()
                default:
                    break
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                // midnight, or the clock or the time zone changed: "today" is a different day now
                view.syncViewModel()
                view.viewModel.refreshLiveData()
            }
            .onChange(of: view.viewModel.goalSnapshotSignature) { _, _ in view.viewModel.handleGoalSnapshotChange() }
            .onChange(of: view.viewModel.cachedLoggedPastDaysSignature) { _, _ in view.viewModel.handleLoggedPastDaysChange() }
            .onChange(of: view.viewModel.dailyReminderSignature) { _, _ in view.viewModel.syncDailyReminders() }
            .onReceive(NotificationCenter.default.publisher(for: DailyReminderManager.weeklyReportTappedNotification)) { _ in
                view.viewModel.calendarReportDate = nil
                view.viewModel.isShowingWeeklyReport = true
            }
    }

}

// MARK: - Isolated text input alert (avoids ContentView body re-evaluation on keystroke)
private struct TextInputAlert: View {
    let title: String
    let placeholder: String
    @Binding var isPresented: Bool
    let onSubmit: (String) -> Void

    @State private var text = ""

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .alert(title, isPresented: $isPresented) {
                TextField(placeholder, text: $text)
                Button("Analyze") {
                    let submitted = text
                    text = ""
                    onSubmit(submitted)
                }
                Button("Cancel", role: .cancel) { text = "" }
            }
    }
}
