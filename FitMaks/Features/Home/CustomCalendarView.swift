import SwiftUI

struct CustomCalendarView: View {
    @Binding var selectedDate: Date
    @AppStorage("userActivity") private var activityLevel: String = "Moderate"

    var allEntries: [FoodEntry]
    var allTrainingEntries: [TrainingEntry]
    var baseCalories: Double
    var baseProtein: Double
    var targetSteps: Double
    var allSetups: [DailySetup]
    /// tells the home screen which month is on screen, so it can load the diary that far back
    var onVisibleMonth: ((Date) -> Void)?
    var onWeeklyReport: ((Date) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var currentMonthOffset: Int = 0
    @State private var stepsByDay: [String: Double] = [:]
    @State private var progressCache: [String: CachedDayInfo] = [:]

    private struct CachedDayInfo {
        let calories: CalendarCalorieState
        let proteinWin: Bool
        let stepWin: Bool
        let isPerfect: Bool
        let mode: DayMode
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                HStack {
                    // month arrows are navigation: white, grey when disabled
                    Button(action: { currentMonthOffset -= 1 }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.appText)
                            .font(.title2)
                    }
                    .accessibilityLabel("Previous month")
                    .accessibilityIdentifier("calendarPreviousMonth")

                    Spacer()

                    Text(monthYearString(for: currentMonthOffset))
                        .font(.title3)
                        .bold()
                        .foregroundColor(.appText)

                    Spacer()

                    Button(action: { currentMonthOffset += 1 }) {
                        Image(systemName: "chevron.right")
                            .foregroundColor(currentMonthOffset < 0 ? .appText : .appMuted)
                            .font(.title2)
                    }
                    .disabled(currentMonthOffset >= 0)
                    .accessibilityLabel("Next month")
                    .accessibilityIdentifier("calendarNextMonth")
                }
                .padding(.horizontal)
                .padding(.top, 25)

                HStack(spacing: 0) {
                    ForEach(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"], id: \.self) { day in
                        Text(day)
                            .font(.caption)
                            .bold()
                            .foregroundColor(.appMuted)
                            .frame(maxWidth: .infinity)
                    }
                    Color.clear.frame(width: 26)
                }

                let weeks = extractWeeks()
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { index in
                            if let date = week[index] {
                                calendarCell(for: date)
                                    .frame(maxWidth: .infinity)
                            } else {
                                Color.clear.frame(maxWidth: .infinity).frame(height: 76)
                            }
                        }
                        weekReportButton(for: week)
                            .frame(width: 28)
                    }
                }

                calendarLegend

                if let report = latestCompletedWeeklyReport {
                    calendarLast7DaysReport(report)
                }
            }
            .padding()
            .padding(.bottom, 16)
        }
        .background(
            LinearGradient(colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
                .edgesIgnoringSafeArea(.all)
        )
        .onAppear {
            onVisibleMonth?(visibleMonthRange().start)
            loadStepsForVisibleMonth()
            rebuildProgressCache()
        }
        .onChange(of: currentMonthOffset) { _, _ in
            onVisibleMonth?(visibleMonthRange().start)
            loadStepsForVisibleMonth()
            rebuildProgressCache()
        }
        // an older month arrives a moment after it is asked for
        .onChange(of: allEntries.count) { _, _ in rebuildProgressCache() }
        .onChange(of: allTrainingEntries.count) { _, _ in rebuildProgressCache() }
        .onChange(of: stepsByDay) { _, _ in
            rebuildProgressCache()
        }
    }

    @ViewBuilder
    private func calendarCell(for date: Date) -> some View {
        let isSelected = Calendar.current.isDate(date, inSameDayAs: selectedDate)
        let today = Calendar.current.startOfDay(for: Date())
        let dayAfterTomorrow = Calendar.current.date(byAdding: .day, value: 2, to: today)!
        let isFuture = date >= dayAfterTomorrow
        // tomorrow can be opened and planned, but nothing on it is done yet
        let hasBegun = Calendar.current.startOfDay(for: date) <= today
        let dateID = DateFormatter.yyyyMMdd.string(from: date)
        let cached = progressCache[dateID]

        CalendarDayCell(
            date: date,
            isSelected: isSelected,
            isFuture: isFuture,
            hasBegun: hasBegun,
            calories: cached?.calories ?? .empty,
            proteinGoalMet: hasBegun && (cached?.proteinWin ?? false),
            stepsGoalMet: hasBegun && (cached?.stepWin ?? false),
            isPerfectDay: cached?.isPerfect ?? false,
            mode: cached?.mode ?? .chill
        ) {
            selectedDate = date
            dismiss()
        }
    }

    @ViewBuilder
    private func weekReportButton(for week: [Date?]) -> some View {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let dates = week.compactMap { $0 }
        let allPast = !dates.isEmpty && dates.allSatisfy { calendar.startOfDay(for: $0) < today }
        let hasAnyData = allPast && dates.contains { date in
            allEntries.contains { calendar.isDate($0.date, inSameDayAs: date) }
            || allTrainingEntries.contains { calendar.isDate($0.date, inSameDayAs: date) }
        }

        if hasAnyData, let monday = dates.first, onWeeklyReport != nil {
            Button {
                onWeeklyReport?(monday)
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text("W")
                        .font(.system(size: 8, weight: .black))
                }
                .foregroundColor(.appText)
                .frame(width: 26, height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.appText.opacity(0.10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.appText.opacity(0.22), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        } else {
            Color.clear.frame(width: 26, height: 38)
        }
    }

    private func extractWeeks() -> [[Date?]] {
        let flat = extractDates()
        var weeks: [[Date?]] = []
        var i = 0
        while i < flat.count {
            let end = min(i + 7, flat.count)
            var week = Array(flat[i..<end])
            while week.count < 7 { week.append(nil) }
            weeks.append(week)
            i += 7
        }
        return weeks
    }

    private func monthYearString(for offset: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        let date = Calendar.current.date(byAdding: .month, value: offset, to: Date()) ?? Date()
        return formatter.string(from: date)
    }

    private var calendarLegend: some View {
        HStack(spacing: 11) {
            legendItem(color: .dataKcal, text: "Deficit")
            legendItem(color: .dataOver, text: "Off target")
            legendItem(color: .dataProtein, text: "Protein")
            legendItem(color: .dataSteps, text: "10k steps")
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .foregroundColor(.appText)
                Text("Perfect")
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(.appMuted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.top, 4)
    }

    @ViewBuilder
    private func calendarLast7DaysReport(_ report: WeeklyReportData) -> some View {
        Button {
            onWeeklyReport?(Date())
        } label: {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last 7 days report")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(.appText)

                    Text(report.dateRangeLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.appMuted)

                    // a weekly score is a summary, not one metric: text, no colour
                    Text("\(report.weeklyScore)% score · \(report.perfectDays)/\(report.days.count) perfect days")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.appText)
                }

                Spacer(minLength: 10)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .black))
                    .foregroundColor(.appMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.appText.opacity(0.05),
                                Color.appSurface,
                                Color.appSurface.opacity(0.96)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
            )
            .shadow(color: themeShadowColor().opacity(0.4), radius: 10, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    private func legendItem(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .shadow(color: color.opacity(0.7), radius: 6)
            Text(text)
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundColor(.appMuted)
    }

    private var latestCompletedWeeklyReport: WeeklyReportData? {
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: Date()))!
        return WeeklyReportData.trailingDays(
            endingOn: yesterday,
            count: 7,
            allFoodEntries: allEntries,
            allTrainingEntries: allTrainingEntries,
            setupIndex: calendarSetupIndex,
            baseCaloriesGoal: baseCalories,
            baseProteinGoal: baseProtein,
            stepsIndex: stepsByDay,
            activityLevel: activityLevel
        )
    }

    private var calendarSetupIndex: [String: DailySetup] {
        Dictionary(allSetups.map { ($0.dateID, $0) }, uniquingKeysWith: { _, new in new })
    }

    private func dayMode(for date: Date) -> DayMode {
        let dateID = DateFormatter.yyyyMMdd.string(from: date)
        let modeString = calendarSetupIndex[dateID]?.mode
        return DayMode.fromStoredValue(modeString)
    }

    private func rebuildProgressCache() {
        let calendar = Calendar.current
        let dates = extractDates().compactMap { $0 }
        let index = calendarSetupIndex

        var foodByDay: [String: [FoodEntry]] = [:]
        for entry in allEntries {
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

        var newCache: [String: CachedDayInfo] = [:]
        for date in dates {
            let dateID = DateFormatter.yyyyMMdd.string(from: date)
            let setup = index[dateID]
            let mode = DayMode.fromStoredValue(setup?.mode)
            let dayFood = foodByDay[dateID] ?? []
            let training = trainingByDay[dateID] ?? (0, 0)
            let progress = DayProgressEngine.progress(
                date: date,
                foodEntries: dayFood,
                trainingCalories: training.calories,
                mode: mode,
                baseCalories: setup?.resolvedBaseCalories(for: date, fallback: baseCalories) ?? baseCalories,
                baseProtein: setup?.resolvedBaseProtein(for: date, fallback: baseProtein) ?? baseProtein,
                steps: stepsByDay[dateID] ?? 0,
                uploadedSteps: training.steps,
                activityLevel: activityLevel,
                stepTarget: targetSteps
            )
            newCache[dateID] = CachedDayInfo(
                calories: CalendarCalorieState.of(progress),
                proteinWin: progress.proteinWin,
                stepWin: progress.stepWin,
                isPerfect: progress.isPerfectPastDay(),
                mode: mode
            )
        }
        progressCache = newCache
    }

    private func loadStepsForVisibleMonth() {
        let range = visibleMonthRange()

        HealthKitManager.shared.fetchSteps(from: range.start, to: range.end) { steps in
            DispatchQueue.main.async {
                stepsByDay.merge(steps) { _, new in new }
            }
        }
    }

    private func visibleMonthRange() -> (start: Date, end: Date) {
        var calendar = Calendar.current
        calendar.firstWeekday = 2

        let target = calendar.date(byAdding: .month, value: currentMonthOffset, to: Date()) ?? Date()
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: target)) ?? target
        let range = calendar.range(of: .day, in: .month, for: start) ?? 1..<2
        let end = calendar.date(byAdding: .day, value: range.count - 1, to: start) ?? start

        return (start, end)
    }

    private func extractDates() -> [Date?] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2

        let target = calendar.date(byAdding: .month, value: currentMonthOffset, to: Date()) ?? Date()
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: target)) ?? target
        let range = calendar.range(of: .day, in: .month, for: start) ?? 1..<2

        var firstWeekday = calendar.component(.weekday, from: start) - calendar.firstWeekday
        if firstWeekday < 0 {
            firstWeekday += 7
        }

        var dates: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in 1...range.count {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: start) {
                dates.append(date)
            }
        }

        return dates
    }
}

private struct CalendarDayCell: View {
    var date: Date
    var isSelected: Bool
    var isFuture: Bool
    /// today or earlier: only such a day has results to show
    var hasBegun: Bool
    var calories: CalendarCalorieState
    var proteinGoalMet: Bool
    var stepsGoalMet: Bool
    var isPerfectDay: Bool
    var mode: DayMode
    var onTap: () -> Void

    private var dayNumber: Int {
        Calendar.current.component(.day, from: date)
    }

    private var hasEntries: Bool { calories != .empty }
    /// on target or off it: the circle is filled with a data colour
    private var hasVerdict: Bool { calories == .onTarget || calories == .offTarget }

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                if isPerfectDay {
                    perfectMedal
                } else {
                    standardCircle
                }

                Text("\(dayNumber)")
                    .font(.system(size: isPerfectDay ? 14 : 13, weight: isPerfectDay ? .heavy : (isSelected ? .bold : .medium)))
                    .foregroundColor(dayTextColor)

                if isPerfectDay {
                    Image(systemName: "sparkles")
                        .font(.system(size: 8, weight: .black))
                        .foregroundColor(.appText)
                        .shadow(color: themeShadowColor().opacity(0.9), radius: 3)
                        .offset(x: 13, y: -14)
                }
            }
            .frame(width: 40, height: 40)
            .scaleEffect(isPerfectDay ? 1.06 : 1)
            .overlay(
                // the selected day: a ring in the selection colour with its glow (the day's own fill keeps its data colour)
                Circle()
                    .stroke(Color.appSelected, lineWidth: isSelected ? 2.5 : 0)
                    .frame(width: 43, height: 43)
                    .shadow(color: isSelected ? Color.appSelected.opacity(0.7) : .clear, radius: 6)
            )
            .shadow(color: perfectGlowColor, radius: isPerfectDay ? 10 : 0, x: 0, y: 0)
            .opacity(isFuture ? 0.35 : 1)
            .onTapGesture {
                if !isFuture {
                    onTap()
                }
            }

            if !hasBegun {
                // as tall as the pips, so the plan badges of one week stay on one line
                Color.clear.frame(height: isFuture ? 3 : 4)
            } else {
                HStack(spacing: 2) {
                    statusPip(isMet: calories == .onTarget, color: .dataKcal)
                    statusPip(isMet: proteinGoalMet, color: .dataProtein)
                    statusPip(isMet: stepsGoalMet, color: .dataSteps)
                }
            }

            if isFuture {
                Color.clear.frame(height: 10)
            } else if mode == .chill {
                Color.clear.frame(height: 18)
            } else {
                modeBadge
            }
        }
    }

    /// The day plan is a choice, not data (the same as the mode chips on Home): neutral steel badges with white symbols.
    @ViewBuilder
    private var modeBadge: some View {
        switch mode {
        case .chill:
            EmptyView()
        case .cardio:
            modeBadgeIcon("figure.run")
        case .gym:
            modeBadgeIcon("figure.strengthtraining.traditional")
        case .cardioGym:
            HStack(spacing: -4) {
                modeBadgeIcon("figure.run")
                    .zIndex(2)
                modeBadgeIcon("figure.strengthtraining.traditional")
            }
            .frame(height: 16)
        }
    }

    private func modeBadgeIcon(_ symbol: String, isText: Bool = false) -> some View {
        ZStack {
            Circle()
                .fill(Color.appElevated)
                .background(Circle().fill(Color.appBackgroundStart))
                .frame(width: 18, height: 18)
                .overlay(Circle().stroke(Color.appText.opacity(0.42), lineWidth: 1))
                .shadow(color: themeShadowColor().opacity(0.8), radius: 3, x: 0, y: 1)

            if isText {
                Text(symbol)
                    .font(.system(size: 7, weight: .black))
                    .foregroundColor(.appText)
                    .offset(y: -0.5)
            } else {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .black))
                    .foregroundColor(.appText)
            }
        }
    }

    private var standardCircle: some View {
        ZStack {
            Circle()
                .fill(standardFillColor)
                .frame(width: 32, height: 32)
                // the day's calories glow in their colour; an empty day and one that is still going on do not
                .shadow(color: hasVerdict ? standardFillColor.opacity(0.7) : .clear, radius: 6)

            if proteinGoalMet {
                Circle()
                    .stroke(Color.dataProtein, lineWidth: 1.5)
                    .frame(width: 36, height: 36)
                    .shadow(color: .dataProtein.opacity(0.7), radius: 6)
            }

            if stepsGoalMet {
                Circle()
                    .stroke(Color.dataSteps.opacity(0.75), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                    .frame(width: 40, height: 40)
                    .shadow(color: .dataSteps.opacity(0.7), radius: 6)
            }
        }
    }

    /// A perfect day met all three goals: a white medal (dark in the light theme) ringed by the three metric colours.
    private var perfectMedal: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.appText,
                            Color.appText.opacity(0.88)
                        ],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 26
                    )
                )
                .frame(width: 36, height: 36)

            Circle()
                .stroke(
                    AngularGradient(
                        colors: [.dataKcal, .dataProtein, .dataSteps, .dataKcal],
                        center: .center
                    ),
                    lineWidth: 2.5
                )
                .frame(width: 40, height: 40)

            Circle()
                .stroke(Color.appAccentText.opacity(0.35), lineWidth: 1)
                .frame(width: 30, height: 30)
        }
    }

    /// the day's calories: the kcal colour on target, red off it, grey while the day is still going on
    private var standardFillColor: Color {
        switch calories {
        case .empty: return Color.appMuted.opacity(0.15)
        case .open: return Color.appMuted.opacity(0.34)
        case .onTarget: return Color.dataKcal.opacity(0.82)
        case .offTarget: return Color.dataOver.opacity(0.82)
        }
    }

    private var dayTextColor: Color {
        if isPerfectDay {
            // on the appText medal
            return .appAccentText
        }

        // on a filled data circle the number takes the CTA text colour; on a grey one it is plain text
        return hasVerdict ? .appAccentText : .appText
    }

    private var perfectGlowColor: Color {
        isPerfectDay ? Color.appText.opacity(0.25) : .clear
    }

    private func statusPip(isMet: Bool, color: Color) -> some View {
        Capsule()
            .fill(isMet ? color : Color.appMuted.opacity(hasEntries ? 0.35 : 0.18))
            .frame(width: isMet ? 9 : 6, height: 4)
            .shadow(color: isMet ? color.opacity(0.7) : .clear, radius: 4)
    }
}
