import Foundation
import SwiftData
import SwiftUI
import UIKit

/// "Export my data": everything ShapeForge keeps about the user, as one JSON file to keep or send: the diary,
/// workouts, body metrics, day plans, the Fridge, Meals, the shopping list and the profile settings.
/// Photos are left out (they would make the file hundreds of megabytes); every record says whether it had one.
/// Each day also carries the targets and results the app itself computed for it, so the file can be checked
/// against the app's own logic without re-implementing it. `DataImporter` reads the same file back.
@MainActor
enum DataExporter {
    static let format = "shapeforge-backup"
    static let formatVersion = 2

    struct Export: Encodable {
        let format: String
        let formatVersion: Int
        let exportedAt: Date
        let appVersion: String
        let timeZone: String
        let settings: Settings
        let currentGoals: Goals
        let days: [Day]
        let food: [Food]
        let training: [Training]
        let bodyMetrics: [BodyMetric]
        let daySetups: [DaySetup]
        let fridge: [FridgeItem]
        let meals: [Meal]
        let shoppingList: [ShoppingEntry]
    }

    struct FridgeItem: Encodable {
        let id: UUID
        let createdAt: Date?
        let name: String
        let calories: Double
        let protein: Double
        let carbs: Double
        let fat: Double
        let ingredients: String
        let portionBasis: String
        let portionGramsReference: Double?
        let category: String
        let hasPhoto: Bool
    }

    struct Meal: Encodable {
        let id: UUID
        let dateSaved: Date
        let name: String
        let instructions: String
        let calories: Double
        let protein: Double
        let carbs: Double
        let fat: Double
        let ingredients: String
        let category: String
        let hasPhoto: Bool
    }

    struct ShoppingEntry: Encodable {
        let id: UUID
        let name: String
        let isCompleted: Bool
    }

    struct Settings: Encodable {
        let gender: String
        let age: Int
        let weightKg: Double
        let heightCm: Double
        let goal: String
        let activityLevel: String
        let useCustomGoals: Bool
        let customCalories: Double
        let customProtein: Double
        let macroRestriction: String
        let customFat: Double
        let customCarbs: Double
        let useAdaptiveCalories: Bool
        let adaptiveBaseCalories: Double
        let theme: String
    }

    struct Goals: Encodable {
        let maintenanceCalories: Double
        let recommendedCalories: Double
        let recommendedProtein: Double
        let baseCalories: Double
        let baseProtein: Double
    }

    struct Day: Encodable {
        let day: String
        let mode: String
        let baseCalories: Double
        let baseProtein: Double
        let calorieBonus: Double
        let proteinBonus: Double
        let targetCalories: Double
        let calorieFloor: Double
        let targetProtein: Double
        let targetCarbs: Double
        let targetFat: Double
        let calories: Double
        let protein: Double
        let carbs: Double
        let fat: Double
        let foodEntries: Int
        let trainingCalories: Double
        let healthSteps: Double
        let trainingSteps: Double
        let stepCredit: Double
        let calorieWin: Bool
        let proteinWin: Bool
        let stepWin: Bool
        let perfect: Bool
    }

    struct Food: Encodable {
        let id: UUID
        let day: String
        let date: Date
        let createdAt: Date?
        let name: String
        let calories: Double
        let protein: Double
        let carbs: Double
        let fat: Double
        let ingredients: String
        let source: String
        let hasPhoto: Bool
    }

    struct Training: Encodable {
        let id: UUID
        let day: String
        let date: Date
        let createdAt: Date?
        let name: String
        let caloriesBurned: Double
        let steps: Double?
        let tonnageKg: Double?
        let duration: String
        let summary: String?
    }

    struct BodyMetric: Encodable {
        let id: UUID
        let day: String
        let date: Date
        let weightKg: Double
        let bodyFatPercent: Double?
        let musclePercent: Double?
        let waterPercent: Double?
        let visceralFat: Double?
        let metabolicAge: Double?
        let source: String
        let note: String
    }

    struct DaySetup: Encodable {
        let day: String
        let mode: String
        let baseCalories: Double?
        let baseProtein: Double?
    }

    /// Builds the file in the app's temporary folder and returns its URL.
    static func makeFile(context: ModelContext) async throws -> URL {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let firstDate = try firstRecordedDay(context: context) ?? today
        let steps = await healthSteps(from: firstDate, to: today)
        let data = try makeData(context: context, steps: steps)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ShapeForge-data-\(DateFormatter.yyyyMMdd.string(from: Date())).json")
        try data.write(to: url, options: .atomic)
        return url
    }

    private static func firstRecordedDay(context: ModelContext) throws -> Date? {
        var food = FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\.date)]); food.fetchLimit = 1
        var training = FetchDescriptor<TrainingEntry>(sortBy: [SortDescriptor(\.date)]); training.fetchLimit = 1
        var metrics = FetchDescriptor<BodyMetricEntry>(sortBy: [SortDescriptor(\.date)]); metrics.fetchLimit = 1
        let dates = [try context.fetch(food).first?.date, try context.fetch(training).first?.date, try context.fetch(metrics).first?.date]
        return dates.compactMap { $0 }.min().map { Calendar.current.startOfDay(for: $0) }
    }

    /// The file's contents. `steps` are Health steps by day ("yyyy-MM-dd"), read by the caller.
    static func makeData(context: ModelContext, steps: [String: Double]) throws -> Data {
        let food = try context.fetch(FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\.date)]))
        let training = try context.fetch(FetchDescriptor<TrainingEntry>(sortBy: [SortDescriptor(\.date)]))
        let metrics = try context.fetch(FetchDescriptor<BodyMetricEntry>(sortBy: [SortDescriptor(\.date)]))
        let ledger = DayZoneStore.current()
        let setups = try context.fetch(FetchDescriptor<DailySetup>(sortBy: [SortDescriptor(\.dateID)]))
        let fridge = try context.fetch(FetchDescriptor<FavoriteFood>(sortBy: [SortDescriptor(\.name)]))
        let meals = try context.fetch(FetchDescriptor<SavedRecipe>(sortBy: [SortDescriptor(\.name)]))
        let shopping = try context.fetch(FetchDescriptor<ShoppingItem>(sortBy: [SortDescriptor(\.name)]))

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let firstDate = ([food.first?.date, training.first?.date, metrics.first?.date].compactMap { $0 }.min()).map { calendar.startOfDay(for: $0) } ?? today

        let settings = readSettings()
        let maintenance = NutritionCalculator.maintenanceCalories(
            gender: settings.gender, age: settings.age, weight: settings.weightKg,
            height: settings.heightCm, activityLevel: settings.activityLevel
        )
        let recommendedCalories = NutritionCalculator.recommendedCalories(
            gender: settings.gender, age: settings.age, weight: settings.weightKg,
            height: settings.heightCm, activityLevel: settings.activityLevel, goal: settings.goal
        )
        let recommendedProtein = NutritionCalculator.recommendedProtein(weight: settings.weightKg, goal: settings.goal)
        let goals = Goals(
            maintenanceCalories: maintenance,
            recommendedCalories: recommendedCalories,
            recommendedProtein: recommendedProtein,
            baseCalories: settings.useAdaptiveCalories && settings.adaptiveBaseCalories > 0
                ? settings.adaptiveBaseCalories
                : (settings.useCustomGoals ? settings.customCalories : recommendedCalories),
            baseProtein: settings.useCustomGoals ? settings.customProtein : recommendedProtein
        )

        let day = { (date: Date) in DateFormatter.yyyyMMdd.string(from: date) }
        let foodByDay = Dictionary(grouping: food) { day($0.date) }
        let trainingByDay = Dictionary(grouping: training) { day($0.date) }
        let setupByDay = Dictionary(setups.map { ($0.dateID, $0) }, uniquingKeysWith: { first, _ in first })

        var days: [Day] = []
        var date = firstDate
        while date <= today {
            let id = day(date)
            let dayFood = foodByDay[id] ?? []
            let dayTraining = trainingByDay[id] ?? []
            let setup = setupByDay[id]
            let mode = DayMode.fromStoredValue(setup?.mode)
            let baseCalories = setup?.resolvedBaseCalories(for: date, fallback: goals.baseCalories) ?? goals.baseCalories
            let baseProtein = setup?.resolvedBaseProtein(for: date, fallback: goals.baseProtein) ?? goals.baseProtein
            let trainingCalories = dayTraining.reduce(0) { $0 + $1.caloriesBurned }
            let trainingSteps = dayTraining.reduce(0) { $0 + max($1.steps ?? 0, 0) }
            let targets = DayProgressEngine.targets(
                baseCalories: baseCalories, baseProtein: baseProtein, mode: mode,
                trainingCalories: trainingCalories, uploadedSteps: trainingSteps,
                activityLevel: settings.activityLevel, date: date
            )
            let progress = DayProgressEngine.progress(
                date: date, foodEntries: dayFood, trainingCalories: trainingCalories, mode: mode,
                baseCalories: baseCalories, baseProtein: baseProtein,
                steps: steps[id] ?? 0, uploadedSteps: trainingSteps, activityLevel: settings.activityLevel
            )
            // the same split the home screen uses for its carb and fat bars
            let macros = NutritionCalculator.macroTargets(
                calories: targets.calories, protein: targets.protein,
                restriction: settings.useCustomGoals ? settings.macroRestriction : "none",
                customFat: settings.customFat, customCarbs: settings.customCarbs
            )
            days.append(Day(
                day: id, mode: mode.rawValue,
                baseCalories: baseCalories, baseProtein: baseProtein,
                calorieBonus: targets.calorieBonus, proteinBonus: targets.proteinBonus,
                targetCalories: targets.calories, calorieFloor: targets.calorieFloor, targetProtein: targets.protein,
                targetCarbs: macros.carbs, targetFat: macros.fat,
                calories: progress.consumed, protein: progress.protein,
                carbs: dayFood.reduce(0) { $0 + $1.carbs }, fat: dayFood.reduce(0) { $0 + $1.fat },
                foodEntries: dayFood.count, trainingCalories: trainingCalories,
                healthSteps: steps[id] ?? 0, trainingSteps: trainingSteps, stepCredit: targets.stepBonus,
                calorieWin: progress.calorieWin, proteinWin: progress.proteinWin, stepWin: progress.stepWin,
                perfect: progress.isPerfect
            ))
            guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = next
        }

        let info = Bundle.main.infoDictionary
        let export = Export(
            format: format,
            formatVersion: formatVersion,
            exportedAt: Date(),
            appVersion: "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))",
            timeZone: TimeZone.current.identifier,
            settings: settings,
            currentGoals: goals,
            days: days,
            food: food.map {
                Food(id: $0.id, day: day($0.date), date: $0.date, createdAt: $0.createdAt, name: $0.name,
                     calories: $0.calories, protein: $0.protein, carbs: $0.carbs, fat: $0.fat,
                     ingredients: $0.ingredients, source: $0.location, hasPhoto: !$0.imageData.isEmpty)
            },
            training: training.map {
                Training(id: $0.id, day: day($0.date), date: $0.date, createdAt: $0.createdAt, name: $0.name,
                         caloriesBurned: $0.caloriesBurned, steps: $0.steps, tonnageKg: $0.tonnageKg,
                         duration: $0.duration, summary: $0.aiSummary)
            },
            bodyMetrics: metrics.map {
                BodyMetric(id: $0.id, day: ledger.day(containing: $0.date), date: $0.date, weightKg: $0.weightKg, bodyFatPercent: $0.bodyFatPercent,
                           musclePercent: $0.musclePercent, waterPercent: $0.waterPercent, visceralFat: $0.visceralFat,
                           metabolicAge: $0.metabolicAge, source: $0.source, note: $0.note)
            },
            daySetups: setups.map { DaySetup(day: $0.dateID, mode: $0.mode, baseCalories: $0.baseCalories, baseProtein: $0.baseProtein) },
            fridge: fridge.map {
                FridgeItem(id: $0.id, createdAt: $0.createdAt, name: $0.name, calories: $0.calories, protein: $0.protein,
                           carbs: $0.carbs, fat: $0.fat, ingredients: $0.ingredients, portionBasis: $0.portionBasisRaw,
                           portionGramsReference: $0.portionGramsReference, category: $0.categoryRaw,
                           hasPhoto: !($0.imageData ?? Data()).isEmpty)
            },
            meals: meals.map {
                Meal(id: $0.id, dateSaved: $0.dateSaved, name: $0.name, instructions: $0.instructions,
                     calories: $0.calories, protein: $0.protein, carbs: $0.carbs, fat: $0.fat,
                     ingredients: $0.ingredients, category: $0.categoryRaw, hasPhoto: !($0.imageData ?? Data()).isEmpty)
            },
            shoppingList: shopping.map { ShoppingEntry(id: $0.id, name: $0.name, isCompleted: $0.isCompleted) }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(export)
    }

    private static func readSettings() -> Settings {
        let defaults = UserDefaults.standard
        func double(_ key: String, _ fallback: Double) -> Double {
            defaults.object(forKey: key) == nil ? fallback : defaults.double(forKey: key)
        }
        return Settings(
            gender: defaults.string(forKey: "userGender") ?? "Male",
            age: defaults.object(forKey: "userAge") == nil ? 30 : defaults.integer(forKey: "userAge"),
            weightKg: double("userWeight", 80),
            heightCm: double("userHeight", 180),
            goal: defaults.string(forKey: "userGoal") ?? "Lose Weight",
            activityLevel: defaults.string(forKey: "userActivity") ?? "Moderate",
            useCustomGoals: defaults.bool(forKey: "useCustomGoals"),
            customCalories: double("customCalories", 0),
            customProtein: double("customProtein", 0),
            macroRestriction: defaults.string(forKey: "macroRestriction") ?? "none",
            customFat: double("customFat", 0),
            customCarbs: double("customCarbs", 0),
            useAdaptiveCalories: defaults.bool(forKey: AdaptiveSettingsKeys.enabled),
            adaptiveBaseCalories: double(AdaptiveSettingsKeys.baseCalories, 0),
            theme: defaults.string(forKey: AppTheme.storageKey) ?? AppTheme.defaultID
        )
    }

    private static func healthSteps(from start: Date, to end: Date) async -> [String: Double] {
        await withCheckedContinuation { continuation in
            HealthKitManager.shared.fetchSteps(from: start, to: end) { continuation.resume(returning: $0) }
        }
    }
}

/// The system share sheet, for a file the app has just written.
struct ShareFileSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
