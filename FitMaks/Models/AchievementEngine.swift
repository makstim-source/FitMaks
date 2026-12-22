import Foundation
import SwiftUI

enum StatsAchievementFamily {
    case core
    case chaos

    var label: String {
        switch self {
        case .core:
            return "Core"
        case .chaos:
            return "Side quest"
        }
    }
}

enum StatsAchievementRarity: Int {
    case easy
    case medium
    case hard
    case legendary

    var label: String {
        switch self {
        case .easy:
            return "Easy"
        case .medium:
            return "Medium"
        case .hard:
            return "Hard"
        case .legendary:
            return "Legendary"
        }
    }
}

struct StatsAchievement: Identifiable {
    let title: String
    let subtitle: String
    let detail: String
    let icon: String
    let threshold: Int
    let current: Int
    let color: Color
    let unit: StatsAchievementUnit
    let family: StatsAchievementFamily
    let rarity: StatsAchievementRarity

    var id: String { title }
    var isUnlocked: Bool { current >= threshold }
    var progress: Double { min(Double(current) / Double(max(threshold, 1)), 1) }
    var progressText: String { isUnlocked ? "Unlocked" : "\(unit.format(min(current, threshold)))/\(unit.format(threshold))" }
    var currentText: String { "\(unit.format(min(current, threshold))) of \(unit.format(threshold))" }
    var goalText: String { unit.format(threshold) }
}

struct StatsAchievementCollection {
    let core: [StatsAchievement]
    let chaos: [StatsAchievement]

    static let empty = StatsAchievementCollection(core: [], chaos: [])

    var all: [StatsAchievement] { core + chaos }

    var orderedChaos: [StatsAchievement] {
        chaos.sorted(by: StatsAchievementCollection.compareChaos)
    }

    private static func compareChaos(_ lhs: StatsAchievement, _ rhs: StatsAchievement) -> Bool {
        if lhs.isUnlocked != rhs.isUnlocked {
            return !lhs.isUnlocked && rhs.isUnlocked
        }

        if lhs.progress != rhs.progress {
            return lhs.progress > rhs.progress
        }

        if lhs.rarity.rawValue != rhs.rarity.rawValue {
            return lhs.rarity.rawValue > rhs.rarity.rawValue
        }

        if lhs.current != rhs.current {
            return lhs.current > rhs.current
        }

        return lhs.title < rhs.title
    }
}

enum StatsAchievementUnit {
    case days
    case steps
    case times
    case sessions

    func format(_ value: Int) -> String {
        switch self {
        case .days:
            return "\(value)d"
        case .steps:
            return compactWholeSteps(value)
        case .times:
            return "\(value)x"
        case .sessions:
            return "\(value)"
        }
    }

    private func compactWholeSteps(_ value: Int) -> String {
        guard value >= 1000 else {
            return "\(value)"
        }

        return "\(Int((Double(value) / 1000).rounded()))k"
    }
}

private struct AchievementFoodDaySummary {
    let mealCount: Int
    let searchableText: String
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double

    func contains(_ fragment: String) -> Bool {
        searchableText.contains(fragment)
    }

    func containsAny(_ fragments: [String]) -> Bool {
        fragments.contains(where: contains)
    }
}

enum AchievementEngine {
    static let weeklyPerfectTarget = 7
    static let stepVaultTarget = 70_000

    static func currentPerfectStreak(
        in days: [DayProgress],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        DayProgressEngine.currentPerfectStreak(in: days, now: now, calendar: calendar)
    }

    static func bestPerfectStreak(
        in days: [DayProgress],
        skipIncompleteToday: Bool = false,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        DayProgressEngine.bestPerfectStreak(
            in: days,
            skipIncompleteToday: skipIncompleteToday,
            now: now,
            calendar: calendar
        )
    }

    static func homePerfectStreak(
        in days: [DayProgress],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        min(currentPerfectStreak(in: days, now: now, calendar: calendar), weeklyPerfectTarget)
    }

    static func bestStreak(
        in days: [DayProgress],
        skipIncompleteToday: Bool = false,
        now: Date = Date(),
        calendar: Calendar = .current,
        predicate: (DayProgress) -> Bool
    ) -> Int {
        var best = 0
        var current = 0

        for day in days.sorted(by: { $0.date < $1.date }) {
            if skipIncompleteToday && calendar.isDate(day.date, inSameDayAs: now) && !predicate(day) {
                continue
            }

            if predicate(day) {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
        }

        return best
    }

    static func currentStreak(
        in days: [DayProgress],
        skipIncompleteToday: Bool = false,
        now: Date = Date(),
        calendar: Calendar = .current,
        predicate: (DayProgress) -> Bool
    ) -> Int {
        let sortedDays = days.sorted(by: { $0.date < $1.date })
        var streak = 0

        for day in sortedDays.reversed() {
            if skipIncompleteToday && calendar.isDate(day.date, inSameDayAs: now) && !predicate(day) {
                continue
            }

            if predicate(day) {
                streak += 1
            } else {
                break
            }
        }

        return streak
    }

    static func effectiveSteps(in days: [DayProgress]) -> Int {
        Int(days.map(\.effectiveSteps).reduce(0, +).rounded())
    }

    static func achievements(
        last30Stats: [DayProgress],
        recentSevenDayStats: [DayProgress],
        foodEntries: [FoodEntry] = [],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [StatsAchievement] {
        achievementCollection(
            last30Stats: last30Stats,
            recentSevenDayStats: recentSevenDayStats,
            foodEntries: foodEntries,
            now: now,
            calendar: calendar
        ).all
    }

    static func achievementCollection(
        last30Stats: [DayProgress],
        recentSevenDayStats: [DayProgress],
        foodEntries: [FoodEntry] = [],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> StatsAchievementCollection {
        let currentPerfectStreak30 = currentPerfectStreak(
            in: last30Stats,
            now: now,
            calendar: calendar
        )
        let currentProteinStreak30 = currentStreak(
            in: last30Stats,
            skipIncompleteToday: true,
            now: now,
            calendar: calendar
        ) { $0.proteinWin }
        let currentCalorieStreak30 = currentStreak(
            in: last30Stats,
            skipIncompleteToday: true,
            now: now,
            calendar: calendar
        ) { $0.calorieWin }
        let currentSevenDayEffectiveSteps = effectiveSteps(in: recentSevenDayStats)
        let last30IDs = Set(last30Stats.map { dayID(for: $0.date, calendar: calendar) })
        let recentSevenIDs = Set(recentSevenDayStats.map { dayID(for: $0.date, calendar: calendar) })
        let foodSummary30 = foodSummaries(for: foodEntries, matching: last30IDs, calendar: calendar)
        let foodSummary7 = foodSummaries(for: foodEntries, matching: recentSevenIDs, calendar: calendar)
        let sorted30 = last30Stats.sorted(by: { $0.date < $1.date })

        let chickenInvestorDays = foodSummary30.values.filter { $0.contains("chicken") }.count
        let chickenRiceDays = foodSummary30.values.filter { summary in
            summary.contains("chicken") && summary.contains("rice")
        }.count
        let proteinShakeDays = foodSummary30.values.filter { summary in
            summary.containsAny(["whey", "protein shake", "protein drink", "protein yogurt", "protein pudding"])
        }.count
        let saladDays = foodSummary30.values.filter { summary in
            summary.containsAny(["salad", "cucumber", "lettuce"])
        }.count
        let firstLogDayCount = min(foodSummary30.count, 1)
        let carbWhispererDays = last30Stats.filter { day in
            guard day.mode == .chill, day.calorieWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.carbs <= 70
        }.count
        let riceIsLegalDays = last30Stats.filter { day in
            guard day.calorieWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.carbs >= 150
        }.count
        let breadBoundaryDays = last30Stats.filter { day in
            guard day.calorieWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.containsAny(["bread", "toast", "bagel", "bun", "хлеб", "лаваш"])
        }.count
        let fatControllerDays = last30Stats.filter { day in
            guard day.calorieWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.fat >= 55 && summary.fat <= 75
        }.count
        let lowFatDramaDays = last30Stats.filter { day in
            guard day.hasFood else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.fat < 35
        }.count
        let peanutButterDays = last30Stats.filter { day in
            guard day.calorieWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.containsAny(["peanut butter", "almond butter", "cashew butter", "nutella", "арахисовая паста"])
        }.count
        let goodFatDays = last30Stats.filter { day in
            guard day.calorieWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.containsAny(["avocado", "olive oil", "nuts", "almonds", "walnuts", "cashews", "авокадо", "оливков", "орех"])
        }.count
        let macroMechanicDays = last30Stats.filter { day in
            guard day.calorieWin && day.proteinWin else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.carbs >= 100 && summary.carbs <= 180 && summary.fat >= 45 && summary.fat <= 75
        }.count
        let oilBaronDays = last30Stats.filter { day in
            guard day.hasFood else { return false }
            guard let summary = foodSummary30[dayID(for: day.date, calendar: calendar)] else { return false }
            return summary.fat >= 90
        }.count
        let riceDisciplineStreak = currentStreak(
            in: last30Stats,
            skipIncompleteToday: true,
            now: now,
            calendar: calendar
        ) { day in
            let summary = foodSummary30[dayID(for: day.date, calendar: calendar)]
            return day.isPerfect && (summary?.mealCount ?? 0) >= 2
        }
        let preciseCalorieDays = last30Stats.filter { day in
            guard day.hasFood, day.target > 0 else {
                return false
            }

            return abs(day.consumed - day.target) <= max(day.target * 0.01, 15)
        }.count
        let proteinGoblinDays = last30Stats.filter { day in
            day.hasFood && day.protein >= (day.proteinTarget + 20)
        }.count
        let recentGymSessions = recentSevenDayStats.filter { $0.mode.hasGym }.count
        let recentCardioSessions = recentSevenDayStats.filter { $0.mode.hasCardio }.count
        let loggedDamageCount = last30Stats.filter { day in
            day.hasFood && day.consumed > day.calorieGraceLimit
        }.count
        let backOnTrackCount = backOnTrackDays(in: sorted30)
        let loggingStreak = currentStreak(
            in: last30Stats,
            skipIncompleteToday: true,
            now: now,
            calendar: calendar
        ) { $0.hasFood }
        let logMilestone = nextMilestone(for: loggingStreak, milestones: [7, 14])
        let ateLikeAnAdultDays = recentSevenDayStats.filter { day in
            let summary = foodSummary7[dayID(for: day.date, calendar: calendar)]
            return day.calorieWin && day.proteinWin && (summary?.mealCount ?? 0) >= 2
        }.count
        let fridgeRestraintDays = last30Stats.filter { day in
            let summary = foodSummary30[dayID(for: day.date, calendar: calendar)]
            return day.calorieWin && (summary?.mealCount ?? 0) >= 4
        }.count
        let survivedLegDayCount = last30Stats.filter { day in
            day.mode.hasGym && day.stepWin && day.proteinWin
        }.count
        let perfectChillDays = last30Stats.filter { day in
            day.mode == .chill && day.isPerfect
        }.count
        let cardioGymDays = last30Stats.filter { $0.mode == .cardioGym }.count
        let weekendPerfectDays = last30Stats.filter { day in
            day.isPerfect && calendar.isDateInWeekend(day.date)
        }.count
        let doubleScoopDays = last30Stats.filter { day in
            day.hasFood && day.protein >= (day.proteinTarget + 40)
        }.count
        let macroSniperDays = last30Stats.filter { day in
            guard day.hasFood, day.target > 0 else {
                return false
            }

            let calorieDelta = abs(day.target - day.consumed)
            let proteinDelta = max(day.proteinMinimum - day.protein, 0)
            return calorieDelta <= max(day.target * 0.01, 15) && proteinDelta <= 5
        }.count
        let eggDays = foodSummary30.values.filter { summary in
            summary.containsAny(["egg", "eggs", "omelette", "omelet", "scrambled"])
        }.count
        let italianJobDays = last30Stats.filter { day in
            let summary = foodSummary30[dayID(for: day.date, calendar: calendar)]
            return day.calorieWin && (summary?.containsAny(["pasta", "pizza", "spaghetti", "penne", "lasagna", "carbonara", "ravioli"]) ?? false)
        }.count
        let fishDays = foodSummary30.values.filter { summary in
            summary.containsAny(["fish", "salmon", "tuna", "cod", "shrimp", "seafood", "sushi", "trout"])
        }.count
        let midnightLogDays: Int = {
            var dayIDs: Set<String> = []
            for entry in foodEntries {
                // an entry's date is its day's stamp; the hour it was logged at is createdAt
                let hour = calendar.component(.hour, from: entry.createdAt ?? entry.date)
                guard hour >= 22 else { continue }
                let id = dayID(for: entry.date, calendar: calendar)
                if last30IDs.contains(id) { dayIDs.insert(id) }
            }
            return dayIDs.count
        }()
        let fiveMealArchitectDays = last30Stats.filter { day in
            let summary = foodSummary30[dayID(for: day.date, calendar: calendar)]
            return day.calorieWin && (summary?.mealCount ?? 0) >= 5
        }.count
        let coffeeDays = foodSummary30.values.filter { summary in
            summary.containsAny(["coffee", "espresso", "latte", "cappuccino", "americano", "flat white", "mocha", "macchiato", "iced coffee"])
        }.count
        let sweetToothDays = last30Stats.filter { day in
            let summary = foodSummary30[dayID(for: day.date, calendar: calendar)]
            return day.calorieWin && (summary?.containsAny(["chocolate", "ice cream", "cake", "cookie", "brownie", "dessert", "candy", "donut", "pastry", "muffin", "cheesecake", "waffle", "pancake"]) ?? false)
        }.count
        let stepDemonDays = last30Stats.filter { $0.effectiveSteps >= 15000 }.count

        // Colour means data: a badge wears the colour of the metric it is about (a perfect day counts as calories,
        // gym/cardio as activity, a food by its macro). Badges about logging itself, with no metric, stay neutral.
        let core: [StatsAchievement] = [
            StatsAchievement(
                title: "7-Day Flame",
                subtitle: "Perfect days in a row",
                detail: "Close 7 perfect days in a row. A perfect day means calories are inside target grace, protein is closed, and movement is done.",
                icon: "flame.fill",
                threshold: weeklyPerfectTarget,
                current: currentPerfectStreak30,
                color: .dataKcal,
                unit: .days,
                family: .core,
                rarity: .medium
            ),
            StatsAchievement(
                title: "14-Day Trophy",
                subtitle: "14 perfect days in a row",
                detail: "Two full weeks of perfect days without breaking the chain. This is the long-game consistency trophy.",
                icon: "trophy.fill",
                threshold: 14,
                current: currentPerfectStreak30,
                color: .dataKcal,
                unit: .days,
                family: .core,
                rarity: .hard
            ),
            StatsAchievement(
                title: "Monthly Crown",
                subtitle: "30-day perfect streak",
                detail: "The big one: 30 perfect days in a row. Calories, protein, and movement all closed for a full month.",
                icon: "crown.fill",
                threshold: 30,
                current: currentPerfectStreak30,
                color: .dataKcal,
                unit: .days,
                family: .core,
                rarity: .legendary
            ),
            StatsAchievement(
                title: "Protein Statue",
                subtitle: "7 protein closes in a row",
                detail: "Close your protein target 7 days in a row. The target includes the 3% grace so tiny measurement errors do not punish you.",
                icon: "figure.strengthtraining.traditional",
                threshold: weeklyPerfectTarget,
                current: currentProteinStreak30,
                color: .dataProtein,
                unit: .days,
                family: .core,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Deficit Medal",
                subtitle: "7 calorie wins in a row",
                detail: "Stay inside your calorie target for 7 days in a row. The app still respects the 3% grace window for normal AI estimation noise.",
                icon: "medal.fill",
                threshold: weeklyPerfectTarget,
                current: currentCalorieStreak30,
                color: .dataKcal,
                unit: .days,
                family: .core,
                rarity: .medium
            ),
            StatsAchievement(
                title: "70k Step Vault",
                subtitle: "70k steps in last 7 days",
                detail: "Reach 70,000 effective steps across the last 7 days. Gym step credit counts here too, because lifters deserve a fair movement path.",
                icon: "shoeprints.fill",
                threshold: stepVaultTarget,
                current: currentSevenDayEffectiveSteps,
                color: .dataSteps,
                unit: .steps,
                family: .core,
                rarity: .hard
            )
        ]

        let chaos: [StatsAchievement] = [
            StatsAchievement(
                title: "Day One of Fixing This Body",
                subtitle: "Log your first proper day",
                detail: "The dramatic reboot badge. Log one real day instead of just thinking about becoming the kind of person who tracks things.",
                icon: "figure.stand",
                threshold: 1,
                current: firstLogDayCount,
                color: .appText,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Chicken Breast Investor",
                subtitle: "Log chicken on 10 different days",
                detail: "Your portfolio is dry, high-protein, and extremely serious. Log chicken on 10 separate days inside the last 30 days.",
                icon: "chart.line.uptrend.xyaxis",
                threshold: 10,
                current: chickenInvestorDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Chicken, Rice, Repeat",
                subtitle: "Log chicken + rice on 5 days",
                detail: "This is not variety. This is a system. Log a day that contains both chicken and rice 5 different times.",
                icon: "arrow.triangle.2.circlepath.circle.fill",
                threshold: 5,
                current: chickenRiceDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Rice & Discipline",
                subtitle: "3 clean multi-meal days in a row",
                detail: "Close 3 perfect days in a row while logging at least 2 meals each day. Boring meals. Beautiful consequences.",
                icon: "takeoutbag.and.cup.and.straw.fill",
                threshold: 3,
                current: riceDisciplineStreak,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Carb Whisperer",
                subtitle: "3 chill days under 70g carbs",
                detail: "Keep chill-mode days tight and quiet: under 70g carbs on 3 different days. No rice opera. No bread plot twists.",
                icon: "ear.fill",
                threshold: 3,
                current: carbWhispererDays,
                color: .dataCarbs,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Rice Is Still Legal",
                subtitle: "150g+ carbs and still in target",
                detail: "Hit at least 150g carbs and still close calories on 3 different days. Proof that carbs are not the villain, just poorly supervised.",
                icon: "takeoutbag.and.cup.and.straw",
                threshold: 3,
                current: riceIsLegalDays,
                color: .dataCarbs,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Bread With Boundaries",
                subtitle: "Bread day, still in target",
                detail: "Log bread, toast, bagels, or buns and still close calories on 3 different days. Civilization survives when portions do.",
                icon: "birthday.cake",
                threshold: 3,
                current: breadBoundaryDays,
                color: .dataCarbs,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Fat Controller",
                subtitle: "Stay in the fat zone 4 times",
                detail: "Land between 55g and 75g fat while still closing calories on 4 different days. Hormones supported. Chaos denied access.",
                icon: "dial.medium.fill",
                threshold: 4,
                current: fatControllerDays,
                color: .dataFat,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Low-Fat, High Drama",
                subtitle: "Under 35g fat on 3 days",
                detail: "A badge for the suspiciously lean days where fat dropped under 35g. Impressive? Maybe. Sustainable? That's between you and your fridge.",
                icon: "theatermasks.fill",
                threshold: 3,
                current: lowFatDramaDays,
                color: .dataFat,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Peanut Butter Liability",
                subtitle: "Nut butter, no calorie crime",
                detail: "Log peanut butter or its equally dangerous cousins and still close calories on 2 different days. You stared into the jar and survived.",
                icon: "exclamationmark.circle.fill",
                threshold: 2,
                current: peanutButterDays,
                color: .dataFat,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Good Fat Propaganda",
                subtitle: "Healthy fats on 4 clean days",
                detail: "Avocado, olive oil, nuts. Log the nice fats and still close calories on 4 different days. Wellness influencer energy, but with receipts.",
                icon: "leaf.fill",
                threshold: 4,
                current: goodFatDays,
                color: .dataFat,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Macro Mechanic",
                subtitle: "Carbs and fat both under control",
                detail: "Close calories and protein while landing carbs between 100-180g and fat between 45-75g on 3 different days. Clean engine. No weird noises.",
                icon: "wrench.and.screwdriver.fill",
                threshold: 3,
                current: macroMechanicDays,
                color: .dataCarbs,
                unit: .days,
                family: .chaos,
                rarity: .hard
            ),
            StatsAchievement(
                title: "Oil Baron",
                subtitle: "90g+ fat in a single day",
                detail: "You did not eat a meal. You lubricated a dynasty. Hit 90g fat in one day and earn the title nobody should chase on purpose.",
                icon: "drop.triangle.fill",
                threshold: 1,
                current: oilBaronDays,
                color: .dataFat,
                unit: .times,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Calorie Accountant",
                subtitle: "Land near target 3 times",
                detail: "Finish 3 different days within roughly 1% of your calorie target. Every calorie had paperwork.",
                icon: "function",
                threshold: 3,
                current: preciseCalorieDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Protein Goblin",
                subtitle: "Overshoot protein by 20g on 5 days",
                detail: "Beat your protein target by at least 20g on 5 different days. Sneaky gains behavior.",
                icon: "drop.fill",
                threshold: 5,
                current: proteinGoblinDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Whey Too Serious",
                subtitle: "Log protein shakes on 7 days",
                detail: "Whey, protein drink, protein yogurt, pudding, whatever. If it screams convenience and protein, it counts. Hit 7 separate days.",
                icon: "bolt.circle.fill",
                threshold: 7,
                current: proteinShakeDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Gym Rat Lite",
                subtitle: "3 gym sessions in 7 days",
                detail: "Hit gym mode 3 times inside the current 7-day window. Not fully feral yet, but definitely heading there.",
                icon: "dumbbell.fill",
                threshold: 3,
                current: recentGymSessions,
                color: .dataSteps,
                unit: .sessions,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Cardio Addict",
                subtitle: "3 cardio sessions in 7 days",
                detail: "Hit cardio mode 3 times inside the current 7-day window. Suspicious amount of sweat-based decision making.",
                icon: "figure.run",
                threshold: 3,
                current: recentCardioSessions,
                color: .dataSteps,
                unit: .sessions,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Ate Like an Adult",
                subtitle: "5 solid days in the last 7",
                detail: "Close calories and protein with at least 2 logged meals on 5 of the last 7 days. Calm, grown-up consistency.",
                icon: "checkmark.seal.fill",
                threshold: 5,
                current: ateLikeAnAdultDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Greens for Optics",
                subtitle: "Log salad-style food on 5 days",
                detail: "Salad, cucumber, lettuce, visual responsibility. Log greens on 5 separate days and pretend this was always the plan.",
                icon: "leaf.circle.fill",
                threshold: 5,
                current: saladDays,
                color: .appText,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Logged the Damage",
                subtitle: "Log a day that went over",
                detail: "Honesty badge. Log a day that went over your calorie grace window instead of pretending it never happened.",
                icon: "receipt.fill",
                threshold: 1,
                current: loggedDamageCount,
                color: .dataKcal,
                unit: .times,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Back on Track, Baby",
                subtitle: "Bounce back the next day",
                detail: "After a failed logged day, hit a perfect day immediately after. Recovery beats drama.",
                icon: "arrow.uturn.forward.circle.fill",
                threshold: 1,
                current: backOnTrackCount,
                color: .dataKcal,
                unit: .times,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "No Missed Log",
                subtitle: logMilestone == 7
                    ? "7 days in a row with a food log"
                    : "Next ladder: 14 logged days in a row",
                detail: logMilestone == 7
                    ? "Log at least one food entry every day for 7 straight days. Hit that, and the badge ladder upgrades itself to the 14-day version."
                    : "You cleared the 7-day checkpoint. Next: log at least one food entry every day for 14 straight days.",
                icon: "calendar.badge.clock",
                threshold: logMilestone,
                current: loggingStreak,
                color: .appText,
                unit: .days,
                family: .chaos,
                rarity: .hard
            ),
            StatsAchievement(
                title: "Didn’t Eat the Whole Fridge",
                subtitle: "Stay in target on 3 big food days",
                detail: "Log at least 4 food entries and still finish inside calorie target on 3 different days. Appetite had ideas. You had boundaries.",
                icon: "refrigerator.fill",
                threshold: 3,
                current: fridgeRestraintDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Chill, But Dangerous",
                subtitle: "3 perfect chill days",
                detail: "No cardio badge, no gym badge, no circus. Just three clean chill-mode days that still got everything done.",
                icon: "moon.stars.fill",
                threshold: 3,
                current: perfectChillDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Survived Leg Day",
                subtitle: "Gym + steps + protein on the same day",
                detail: "Close gym mode, movement, and protein together. Your legs may be ruined, but the day still counted.",
                icon: "figure.strengthtraining.traditional",
                threshold: 1,
                current: survivedLegDayCount,
                color: .dataSteps,
                unit: .times,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Weekend Damage Control",
                subtitle: "2 perfect weekend days",
                detail: "Close 2 Saturday or Sunday days clean. Chaos may live on weekends, but it does not have to own them.",
                icon: "sparkles.rectangle.stack.fill",
                threshold: 2,
                current: weekendPerfectDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Two-A-Day Menace",
                subtitle: "Cardio + gym on 2 days",
                detail: "Light up both cardio and gym on 2 different days. This is not balance. This is theater.",
                icon: "bolt.heart.fill",
                threshold: 2,
                current: cardioGymDays,
                color: .dataSteps,
                unit: .days,
                family: .chaos,
                rarity: .hard
            ),
            StatsAchievement(
                title: "Double Scoop Behavior",
                subtitle: "Overshoot protein by 40g on 2 days",
                detail: "Some people close protein. Some escalate. Beat the protein target by at least 40g on 2 different days.",
                icon: "drop.circle.fill",
                threshold: 2,
                current: doubleScoopDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Still Not Shredded, But Closer",
                subtitle: "Macro sniper 3 times",
                detail: "Finish 3 days with calories extremely close to target while also closing protein. Not dramatic. Just surgical.",
                icon: "scope",
                threshold: 3,
                current: macroSniperDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Egg Economy",
                subtitle: "Log eggs on 7 different days",
                detail: "Cheap protein. Maximum ROI. Your portfolio is boring, reliable, and extremely well-cooked.",
                icon: "dollarsign.circle.fill",
                threshold: 7,
                current: eggDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "The Italian Job",
                subtitle: "Pasta or pizza + calories closed",
                detail: "Log pasta or pizza and still finish inside your calorie target on 2 different days. Carbs were consumed. Damage was contained. The auditors are confused.",
                icon: "fork.knife.circle.fill",
                threshold: 2,
                current: italianJobDays,
                color: .dataCarbs,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Fish Intelligence",
                subtitle: "Log fish on 5 different days",
                detail: "Salmon, tuna, cod, shrimp, sushi — anything that swam. Omega-3 personality trait detected. You are now insufferable at restaurants.",
                icon: "brain.fill",
                threshold: 5,
                current: fishDays,
                color: .dataProtein,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Midnight Logger",
                subtitle: "Log food after 10 PM on 3 days",
                detail: "Late-night honesty. Most people pretend the kitchen closes at 9. You logged it anyway. Respect.",
                icon: "moon.fill",
                threshold: 3,
                current: midnightLogDays,
                color: .appText,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "5-Meal Architect",
                subtitle: "5+ entries and calories closed",
                detail: "Log at least 5 food entries and still land inside your calorie target on 2 different days. This is not snacking. This is aggressive meal distribution.",
                icon: "building.columns.fill",
                threshold: 2,
                current: fiveMealArchitectDays,
                color: .dataKcal,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Coffee Doesn't Count",
                subtitle: "Log coffee on 5 different days",
                detail: "Espresso, latte, cappuccino, flat white — it has calories, it has milk, it technically counts. You logged it anyway because you are a professional.",
                icon: "cup.and.saucer.fill",
                threshold: 5,
                current: coffeeDays,
                color: .appText,
                unit: .days,
                family: .chaos,
                rarity: .easy
            ),
            StatsAchievement(
                title: "Sweet Tooth Tax",
                subtitle: "Sweets + calories still closed",
                detail: "Chocolate, cake, ice cream, cookies — sugar happened. But the budget survived. Close your calorie target on 2 days that included dessert.",
                icon: "birthday.cake.fill",
                threshold: 2,
                current: sweetToothDays,
                color: .dataCarbs,
                unit: .days,
                family: .chaos,
                rarity: .medium
            ),
            StatsAchievement(
                title: "Step Demon",
                subtitle: "15k steps in a day, 3 times",
                detail: "Hit 15,000 effective steps on 3 different days. Your shoes filed a formal complaint. Your legs sent a cease and desist.",
                icon: "figure.walk.circle.fill",
                threshold: 3,
                current: stepDemonDays,
                color: .dataSteps,
                unit: .days,
                family: .chaos,
                rarity: .medium
            )
        ]

        return StatsAchievementCollection(core: core, chaos: chaos)
    }

    private static func backOnTrackDays(in days: [DayProgress]) -> Int {
        guard days.count > 1 else {
            return 0
        }

        var count = 0

        for index in 1..<days.count {
            let previous = days[index - 1]
            let current = days[index]

            if previous.hasFood && !previous.isPerfect && current.isPerfect {
                count += 1
            }
        }

        return count
    }

    private static func nextMilestone(for current: Int, milestones: [Int]) -> Int {
        for milestone in milestones where current <= milestone {
            return milestone
        }

        return milestones.last ?? 1
    }

    private static func dayID(for date: Date, calendar: Calendar) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    private static func foodSummaries(
        for foodEntries: [FoodEntry],
        matching dayIDs: Set<String>,
        calendar: Calendar
    ) -> [String: AchievementFoodDaySummary] {
        var grouped: [String: [FoodEntry]] = [:]

        for entry in foodEntries {
            let id = dayID(for: entry.date, calendar: calendar)
            guard dayIDs.contains(id) else {
                continue
            }

            grouped[id, default: []].append(entry)
        }

        return grouped.mapValues { entries in
            let searchableText = entries
                .map { "\($0.name) \($0.ingredients)" }
                .joined(separator: " ")
                .lowercased()

            return AchievementFoodDaySummary(
                mealCount: entries.count,
                searchableText: searchableText,
                calories: entries.reduce(0) { $0 + $1.calories },
                protein: entries.reduce(0) { $0 + $1.protein },
                carbs: entries.reduce(0) { $0 + $1.carbs },
                fat: entries.reduce(0) { $0 + $1.fat }
            )
        }
    }
}
