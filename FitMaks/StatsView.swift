import SwiftUI
import SwiftData

struct StatsView: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage("seenAchievementUnlockIDs") private var seenAchievementUnlockIDs = ""
    @AppStorage("userActivity") private var activityLevel: String = "Moderate"

    var allFoodEntries: [FoodEntry]
    var allTrainingEntries: [TrainingEntry]
    var allSetups: [DailySetup]
    var bodyMetrics: [BodyMetricEntry] = []
    var baseCalories: Double
    var baseProtein: Double
    var postOptions: [FitMaksPostOption] = []
    var onLast7DaysReport: (() -> Void)?

    @State private var weeklySteps: [String: Double] = [:]
    @State private var achievementBanner: StatsAchievement?
    @State private var pendingAchievementBanners: [StatsAchievement] = []
    @State private var livePayload: FitMaksSharePayload?
    @State private var cachedStats: [WeekStat] = []
    @State private var cachedLast30Stats: [WeekStat] = []
    /// the seven finished days up to yesterday, the same report the row below opens
    @State private var lastSevenDaysReport: WeeklyReportData?
    @State private var cachedAchievements: StatsAchievementCollection?
    @State private var aiInsight: String?
    @State private var aiInsightLoading = false
    @State private var aiInsightError: String?
    @State private var isShowingPaywall = false

    private let stepTarget: Double = DayProgressEngine.defaultStepTarget

    struct StatsWinCache {
        var calories = 0
        var protein = 0
        var steps = 0
        var avgCalories = 0.0
        var totalSteps = 0.0
        var perfectDays30 = 0
    }

    typealias WeekStat = DayProgress

    var stats: [WeekStat] { cachedStats }
    var last30Stats: [WeekStat] { cachedLast30Stats }

    var calorieWins: Int { cachedWins.calories }
    var proteinWins: Int { cachedWins.protein }
    var stepWins: Int { cachedWins.steps }
    var completedChecks: Int { cachedWins.calories + cachedWins.protein + cachedWins.steps }
    var totalChecks: Int { stats.count * 3 }
    var avgCalories: Double { cachedWins.avgCalories }
    var totalSteps: Double { cachedWins.totalSteps }
    var remainingChecks: Int { max(totalChecks - completedChecks, 0) }
    var perfectDays30: Int { cachedWins.perfectDays30 }

    @State private var cachedWins = StatsWinCache()

    var currentPerfectStreak: Int {
        AchievementEngine.currentPerfectStreak(in: last30Stats)
    }

    var bestPerfectStreak30: Int {
        AchievementEngine.bestPerfectStreak(in: last30Stats, skipIncompleteToday: true)
    }

    private var achievementCollection: StatsAchievementCollection {
        cachedAchievements ?? AchievementEngine.achievementCollection(
            last30Stats: last30Stats,
            recentSevenDayStats: stats,
            foodEntries: allFoodEntries
        )
    }

    private var unlockedAchievementSignature: String {
        achievementCollection.all
            .filter(\.isUnlocked)
            .map(\.id)
            .sorted()
            .joined(separator: "|")
    }

    var body: some View {
        let light = isLightAppTheme()

        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.appBackgroundStart,
                        Color.appBackgroundMid,
                        Color.appBackgroundEnd
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        StatsHeroScoreCard(
                            currentPerfectStreak: currentPerfectStreak,
                            bestPerfectStreak30: bestPerfectStreak30,
                            perfectDays30: perfectDays30,
                            onShare: {
                                livePayload = .streak(
                                    FitMaksShareStreakSnapshot(
                                        current: currentPerfectStreak,
                                        target: Int(AppRules.weeklyStreakTarget),
                                        best30: bestPerfectStreak30,
                                        perfect30: perfectDays30
                                    )
                                )
                            }
                        )
                        if let report = lastSevenDaysReport {
                            StatsLast7DaysReportButton(report: report) {
                                onLast7DaysReport?()
                            }
                        }
                        StatsWeeklyArena(stats: stats)
                        StatsFuelChart(stats: stats)
                        statsAIInsightCard
                        StatsChallengeCard(
                            currentPerfectStreak: currentPerfectStreak,
                            remainingChecks: remainingChecks
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 42)
                }

                if let achievementBanner {
                    VStack {
                        StatsAchievementUnlockBanner(achievement: achievementBanner) {
                            dismissAchievementBanner()
                        }
                        .padding(.top, 8)

                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(20)
                }
            }
            .navigationTitle("Streak Mode")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        livePayload = streakPayload
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "camera.fill")
                            Text("Post")
                        }
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.appText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(light ? Color.appSurface : Color.appElevated))
                        .overlay(
                            Capsule()
                                .stroke(light ? Color.appBorder.opacity(0.7) : Color.clear, lineWidth: 1)
                        )
                        .shadow(color: light ? Color.black.opacity(0.05) : themeShadowColor(), radius: 8)
                    }
                    .buttonStyle(.plain)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.appText)
                        .bold()
                }
            }
            .onAppear {
                rebuildStats()
                HealthKitManager.shared.fetchWeeklySteps { steps in
                    DispatchQueue.main.async {
                        self.weeklySteps = steps
                    }
                }
                refreshAchievementBannerQueue()
            }
            .onChange(of: weeklySteps) { _, _ in
                rebuildStats()
            }
            .task {
                if SubscriptionManager.shared.isPro { await loadAIInsight() }
            }
            .sheet(isPresented: $isShowingPaywall) {
                PaywallView()
            }
        }
        .fullScreenCover(item: $livePayload) { payload in
            FitMaksLiveView(payload: payload, options: postOptions.isEmpty ? sharedPostOptions() : postOptions)
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
    }

    // MARK: - AI Insight

    private var statsAIInsightCard: some View {
        let isPro = SubscriptionManager.shared.isPro
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "brain.head.profile.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.appText)
                Text("AI WEEKLY INSIGHT")
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .tracking(0.8)
                Spacer()
                if !isPro {
                    Text("PRO")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(.appText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.appText.opacity(0.12)))
                }
            }

            if isPro {
                if aiInsightLoading {
                    HStack(spacing: 10) {
                        ProgressView().tint(.appMuted)
                        Text("Analyzing your week...")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.appMuted)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 16)
                } else if let aiInsight {
                    Text(aiInsight)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.appText)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let aiInsightError {
                    Text(aiInsightError)
                        .font(.caption)
                        .fontWeight(.semibold)
                        // turned off by the person is not an error
                        .foregroundColor(aiInsightError == AIConsent.declinedMessage ? .appMuted : .dataOver.opacity(0.8))
                }
            } else {
                ZStack {
                    Text("Your caloric intake averaged 2,100 kcal this week, sitting right at your deficit target. Protein was on point 5 out of 7 days. Weight dropped 0.2 kg — steady progress.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.appText)
                        .lineSpacing(4)
                        .blur(radius: 6)

                    Button {
                        isShowingPaywall = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Unlock AI Insights")
                                .font(.system(size: 13, weight: .black))
                        }
                        .foregroundColor(.appAccentText)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(themePrimaryButtonGradient()))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.appElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
        )
    }

    private func loadAIInsight() async {
        guard !aiInsightLoading, aiInsight == nil else { return }
        // it starts by itself when the screen opens: after a "Not now" it waits for the person to turn AI on
        guard !AIConsent.shared.isDeclined else {
            aiInsightError = AIConsent.declinedMessage
            return
        }
        // the seven finished days, like the report above it: half of today would read as a day of undereating
        guard let report = lastSevenDaysReport else {
            aiInsightError = "Nothing logged in the last 7 days yet."
            return
        }
        aiInsightLoading = true

        let trackedDays = report.loggedDays.count
        let calendar = Calendar.current
        let trainingCalories = allTrainingEntries
            .filter { (report.weekStart...report.weekEnd).contains(calendar.startOfDay(for: $0.date)) }
            .reduce(0.0) { $0 + $1.caloriesBurned }

        let (result, error) = await GeminiService.shared.generateNutritionWeightReportAsync(
            dateRange: "Last 7 days (\(trackedDays) days with food logged)",
            avgCalories: Int(report.avgCalories),
            targetCalories: Int(baseCalories),
            avgProtein: Int(report.avgProtein),
            targetProtein: Int(baseProtein),
            avgCarbs: Int(report.avgCarbs),
            avgFat: Int(report.avgFat),
            avgTrainingCalories: Int(trainingCalories / Double(max(report.days.count, 1))),
            weightEntries: WeighInDay.entries(of: bodyMetrics, from: report.weekStart, to: report.weekEnd),
            weeklyScore: report.weeklyScore,
            perfectDays: report.perfectDays,
            totalDays: trackedDays,
            userName: AuthService.shared.displayName
        )
        aiInsightLoading = false
        if let result {
            aiInsight = result
        } else {
            aiInsightError = error ?? "Failed to generate insight."
        }
    }

    // MARK: - Rebuild

    private func rebuildStats() {
        let calendar = Calendar.current
        let index = Dictionary(allSetups.map { ($0.dateID, $0) }, uniquingKeysWith: { _, new in new })

        var foodByDay: [String: [FoodEntry]] = [:]
        for entry in allFoodEntries {
            let key = DateFormatter.yyyyMMdd.string(from: entry.date)
            foodByDay[key, default: []].append(entry)
        }

        var trainingByDay: [String: (calories: Double, steps: Double)] = [:]
        for entry in allTrainingEntries {
            let key = DateFormatter.yyyyMMdd.string(from: entry.date)
            var existing = trainingByDay[key] ?? (0, 0)
            existing.calories += entry.caloriesBurned
            existing.steps += max(entry.steps ?? 0, 0)
            trainingByDay[key] = existing
        }

        func buildStat(for date: Date) -> WeekStat {
            let dateID = DateFormatter.yyyyMMdd.string(from: date)
            let setup = index[dateID]
            let mode = DayMode.fromStoredValue(setup?.mode)
            let training = trainingByDay[dateID] ?? (0, 0)
            return DayProgressEngine.progress(
                date: date,
                foodEntries: foodByDay[dateID] ?? [],
                trainingCalories: training.calories,
                mode: mode,
                baseCalories: setup?.resolvedBaseCalories(for: date, fallback: baseCalories) ?? baseCalories,
                baseProtein: setup?.resolvedBaseProtein(for: date, fallback: baseProtein) ?? baseProtein,
                steps: weeklySteps[dateID] ?? 0,
                uploadedSteps: training.steps,
                activityLevel: activityLevel,
                stepTarget: stepTarget
            )
        }

        let newStats = (0..<7).map { i in
            buildStat(for: calendar.date(byAdding: .day, value: -i, to: Date()) ?? Date())
        }

        let newLast30 = (0..<30).compactMap { i -> WeekStat? in
            guard let date = calendar.date(byAdding: .day, value: -(29 - i), to: Date()) else { return nil }
            return buildStat(for: date)
        }

        cachedStats = newStats
        cachedLast30Stats = newLast30
        lastSevenDaysReport = WeeklyReportData.trailingDays(
            endingOn: calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
            allFoodEntries: allFoodEntries,
            allTrainingEntries: allTrainingEntries,
            setupIndex: index,
            baseCaloriesGoal: baseCalories,
            baseProteinGoal: baseProtein,
            stepsIndex: weeklySteps,
            activityLevel: activityLevel
        )
        cachedAchievements = AchievementEngine.achievementCollection(
            last30Stats: newLast30,
            recentSevenDayStats: newStats,
            foodEntries: allFoodEntries
        )

        var wins = StatsWinCache()
        for stat in newStats {
            if stat.calorieWin { wins.calories += 1 }
            if stat.proteinWin { wins.protein += 1 }
            if stat.stepWin { wins.steps += 1 }
            wins.totalSteps += stat.steps
            wins.avgCalories += stat.consumed
        }
        wins.avgCalories = newStats.isEmpty ? 0 : wins.avgCalories / Double(newStats.count)
        wins.perfectDays30 = newLast30.filter(\.isPerfect).count
        cachedWins = wins
    }

    private func refreshAchievementBannerQueue() {
        let seenIDs = Set(
            seenAchievementUnlockIDs
                .split(separator: "|")
                .map(String.init)
        )
        let unlocked = achievementCollection.all.filter(\.isUnlocked)
        let unseen = unlocked.filter { !seenIDs.contains($0.id) }

        guard !unseen.isEmpty else { return }

        let ordered = unseen.sorted { lhs, rhs in
            if lhs.family != rhs.family {
                return lhs.family == .core
            }

            if lhs.rarity.rawValue != rhs.rarity.rawValue {
                return lhs.rarity.rawValue > rhs.rarity.rawValue
            }

            return lhs.title < rhs.title
        }

        pendingAchievementBanners = ordered

        if achievementBanner == nil {
            showNextAchievementBanner()
        }
    }

    private func showNextAchievementBanner() {
        guard !pendingAchievementBanners.isEmpty else { return }

        let next = pendingAchievementBanners.removeFirst()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            achievementBanner = next
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            if achievementBanner?.id == next.id {
                dismissAchievementBanner()
            }
        }
    }

    private func dismissAchievementBanner() {
        guard let current = achievementBanner else { return }

        var seenIDs = Set(
            seenAchievementUnlockIDs
                .split(separator: "|")
                .map(String.init)
        )
        seenIDs.insert(current.id)
        seenAchievementUnlockIDs = seenIDs.sorted().joined(separator: "|")

        withAnimation(.spring(response: 0.38, dampingFraction: 0.9)) {
            achievementBanner = nil
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            showNextAchievementBanner()
        }
    }

    private var streakPayload: FitMaksSharePayload {
        .streak(
            FitMaksShareStreakSnapshot(
                current: currentPerfectStreak,
                target: Int(AppRules.weeklyStreakTarget),
                best30: bestPerfectStreak30,
                perfect30: perfectDays30
            )
        )
    }

    private var streakBoardPayload: FitMaksSharePayload {
        .streakBoard(
            FitMaksShareStreakBoardSnapshot(
                rows: stats.map { stat in
                    let isOver = stat.hasFood && stat.consumed > stat.calorieGraceLimit
                    return FitMaksShareStreakBoardRow(
                        dayName: StatsFormatters.dayName(stat.date),
                        dayNumber: StatsFormatters.dayNumber(stat.date),
                        modeEmoji: stat.mode.emoji,
                        calorieWin: stat.calorieWin,
                        proteinWin: stat.proteinWin,
                        stepWin: stat.stepWin,
                        isPerfect: stat.isPerfect,
                        calorieTitle: isOver ? "kcal over" : "kcal deficit",
                        calorieValue: stat.hasFood ? "\(abs(Int(stat.target - stat.consumed)))" : "—",
                        calorieColor: isOver ? .dataOver : .dataKcal,
                        proteinValue: "\(Int(stat.protein))/\(Int(stat.proteinTarget))g",
                        stepsValue: "\(StatsFormatters.compactWholeSteps(stat.effectiveSteps))/10k",
                        stepsColor: .dataSteps
                    )
                }
            )
        )
    }

    private func sharedPostOptions() -> [FitMaksPostOption] {
        [
            FitMaksPostOption(id: streakPayload.id, title: "Summary", payload: streakPayload),
            FitMaksPostOption(id: streakBoardPayload.id, title: "Board", payload: streakBoardPayload)
        ] + achievementCollection.all.filter { $0.isUnlocked || $0.current > 0 }.map {
            FitMaksPostOption(
                id: UUID(),
                title: $0.title,
                payload: .achievement(
                    FitMaksShareAchievementSnapshot(
                        title: $0.title,
                        familyLabel: $0.family == .core ? "Core trophy" : "Side quest",
                        subtitle: $0.subtitle,
                        detail: $0.detail,
                        goalText: $0.goalText,
                        progressText: $0.progressText,
                        icon: $0.icon,
                        color: $0.color,
                        isUnlocked: $0.isUnlocked,
                        progress: $0.progress,
                        hasStarted: $0.current > 0
                    )
                )
            )
        }
    }

}

struct AchievementsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("userActivity") private var activityLevel: String = "Moderate"

    var allFoodEntries: [FoodEntry]
    var allTrainingEntries: [TrainingEntry]
    var allSetups: [DailySetup]
    var baseCalories: Double
    var baseProtein: Double
    var postOptions: [FitMaksPostOption] = []

    @State private var weeklySteps: [String: Double] = [:]
    @State private var selectedAchievement: StatsAchievement?
    @State private var livePayload: FitMaksSharePayload?
    @State private var cachedLast30Stats: [DayProgress] = []
    @State private var cachedSevenDayStats: [DayProgress] = []
    @State private var cachedAchievements: StatsAchievementCollection?

    private let stepTarget: Double = DayProgressEngine.defaultStepTarget

    private var last30Stats: [DayProgress] { cachedLast30Stats }
    private var currentSevenDayStats: [DayProgress] { cachedSevenDayStats }

    private var achievementCollection: StatsAchievementCollection {
        cachedAchievements ?? AchievementEngine.achievementCollection(
            last30Stats: last30Stats,
            recentSevenDayStats: currentSevenDayStats,
            foodEntries: allFoodEntries
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                HomeBackground()

                GeometryReader { geo in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 18) {
                            StatsAchievementsCard(
                                collection: achievementCollection,
                                selectedAchievement: $selectedAchievement
                            )
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 42)
                        .frame(width: geo.size.width)
                    }
                }
            }
            .navigationTitle("Achievements")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.appText)
                        .bold()
                }
            }
            .onAppear {
                rebuildStats()
                HealthKitManager.shared.fetchWeeklySteps { steps in
                    DispatchQueue.main.async {
                        self.weeklySteps = steps
                    }
                }
            }
            .onChange(of: weeklySteps) { _, _ in
                rebuildStats()
            }
            .sheet(item: $selectedAchievement) { achievement in
                StatsAchievementDetailSheet(
                    achievement: achievement,
                    onShare: {
                        let snapshot = FitMaksShareAchievementSnapshot(
                            title: achievement.title,
                            familyLabel: achievement.family == .core ? "Core trophy" : "Side quest",
                            subtitle: achievement.subtitle,
                            detail: achievement.detail,
                            goalText: achievement.goalText,
                            progressText: achievement.progressText,
                            icon: achievement.icon,
                            color: achievement.color,
                            isUnlocked: achievement.isUnlocked,
                            progress: achievement.progress,
                            hasStarted: achievement.current > 0
                        )
                        selectedAchievement = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            livePayload = .achievement(snapshot)
                        }
                    }
                )
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
        .fullScreenCover(item: $livePayload) { payload in
            FitMaksLiveView(payload: payload, options: postOptions.isEmpty ? sharedPostOptions() : postOptions)
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
    }

    private func rebuildStats() {
        let calendar = Calendar.current
        let index = Dictionary(allSetups.map { ($0.dateID, $0) }, uniquingKeysWith: { _, new in new })

        var foodByDay: [String: [FoodEntry]] = [:]
        for entry in allFoodEntries {
            let key = DateFormatter.yyyyMMdd.string(from: entry.date)
            foodByDay[key, default: []].append(entry)
        }

        var trainingByDay: [String: (calories: Double, steps: Double)] = [:]
        for entry in allTrainingEntries {
            let key = DateFormatter.yyyyMMdd.string(from: entry.date)
            var existing = trainingByDay[key] ?? (0, 0)
            existing.calories += entry.caloriesBurned
            existing.steps += max(entry.steps ?? 0, 0)
            trainingByDay[key] = existing
        }

        func buildStat(for date: Date) -> DayProgress {
            let dateID = DateFormatter.yyyyMMdd.string(from: date)
            let setup = index[dateID]
            let mode = DayMode.fromStoredValue(setup?.mode)
            let training = trainingByDay[dateID] ?? (0, 0)
            return DayProgressEngine.progress(
                date: date,
                foodEntries: foodByDay[dateID] ?? [],
                trainingCalories: training.calories,
                mode: mode,
                baseCalories: setup?.resolvedBaseCalories(for: date, fallback: baseCalories) ?? baseCalories,
                baseProtein: setup?.resolvedBaseProtein(for: date, fallback: baseProtein) ?? baseProtein,
                steps: weeklySteps[dateID] ?? 0,
                uploadedSteps: training.steps,
                activityLevel: activityLevel,
                stepTarget: stepTarget
            )
        }

        let newSevenDay = (0..<7).compactMap { i -> DayProgress? in
            guard let date = calendar.date(byAdding: .day, value: -i, to: Date()) else { return nil }
            return buildStat(for: date)
        }

        let newLast30 = (0..<30).compactMap { i -> DayProgress? in
            guard let date = calendar.date(byAdding: .day, value: -(29 - i), to: Date()) else { return nil }
            return buildStat(for: date)
        }

        cachedSevenDayStats = newSevenDay
        cachedLast30Stats = newLast30
        cachedAchievements = AchievementEngine.achievementCollection(
            last30Stats: newLast30,
            recentSevenDayStats: newSevenDay,
            foodEntries: allFoodEntries
        )
    }

    private var streakPayload: FitMaksSharePayload {
        .streak(
            FitMaksShareStreakSnapshot(
                current: AchievementEngine.currentPerfectStreak(in: last30Stats),
                target: Int(AppRules.weeklyStreakTarget),
                best30: AchievementEngine.bestPerfectStreak(in: last30Stats, skipIncompleteToday: true),
                perfect30: last30Stats.filter { $0.isPerfect }.count
            )
        )
    }

    private var streakBoardPayload: FitMaksSharePayload {
        .streakBoard(
            FitMaksShareStreakBoardSnapshot(
                rows: currentSevenDayStats.map { stat in
                    let isOver = stat.hasFood && stat.consumed > stat.calorieGraceLimit
                    return FitMaksShareStreakBoardRow(
                        dayName: StatsFormatters.dayName(stat.date),
                        dayNumber: StatsFormatters.dayNumber(stat.date),
                        modeEmoji: stat.mode.emoji,
                        calorieWin: stat.calorieWin,
                        proteinWin: stat.proteinWin,
                        stepWin: stat.stepWin,
                        isPerfect: stat.isPerfect,
                        calorieTitle: isOver ? "kcal over" : "kcal deficit",
                        calorieValue: stat.hasFood ? "\(abs(Int(stat.target - stat.consumed)))" : "—",
                        calorieColor: isOver ? .dataOver : .dataKcal,
                        proteinValue: "\(Int(stat.protein))/\(Int(stat.proteinTarget))g",
                        stepsValue: "\(StatsFormatters.compactWholeSteps(stat.effectiveSteps))/10k",
                        stepsColor: .dataSteps
                    )
                }
            )
        )
    }

    private func sharedPostOptions() -> [FitMaksPostOption] {
        [
            FitMaksPostOption(id: streakPayload.id, title: "Summary", payload: streakPayload),
            FitMaksPostOption(id: streakBoardPayload.id, title: "Board", payload: streakBoardPayload)
        ] + achievementCollection.all.filter { $0.isUnlocked || $0.current > 0 }.map {
            FitMaksPostOption(
                id: UUID(),
                title: $0.title,
                payload: .achievement(
                    FitMaksShareAchievementSnapshot(
                        title: $0.title,
                        familyLabel: $0.family == .core ? "Core trophy" : "Side quest",
                        subtitle: $0.subtitle,
                        detail: $0.detail,
                        goalText: $0.goalText,
                        progressText: $0.progressText,
                        icon: $0.icon,
                        color: $0.color,
                        isUnlocked: $0.isUnlocked,
                        progress: $0.progress,
                        hasStarted: $0.current > 0
                    )
                )
            )
        }
    }
}
