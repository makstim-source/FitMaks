import Foundation
import SwiftData
import UIKit

/// "Import data": reads a file written by "Export My Data", or one put together by hand in the same shape, and
/// merges it into what the app already has.
///
/// - Nothing is ever deleted.
/// - A record with an `id` the app already has is the same record: it is updated only when the person asks for
///   that, otherwise left alone. A record without a known `id` that looks like one already here (same day, name
///   and calories) is treated as already here, so loading the same file twice adds nothing.
/// - Photos are not part of the file. Records already here keep theirs; new ones come without a photo.
/// - A file may carry only some sections (only `fridge`, only `food`): the rest is left untouched.
@MainActor
enum DataImporter {

    // MARK: - File shape

    struct File: Decodable {
        var format: String?
        var formatVersion: Int?
        var appVersion: String?
        var exportedAt: Date?
        var settings: Settings?
        var food: Lossy<Food>?
        var training: Lossy<Training>?
        var bodyMetrics: Lossy<BodyMetric>?
        var daySetups: Lossy<DaySetup>?
        var fridge: Lossy<FridgeItem>?
        var meals: Lossy<Meal>?
        var shoppingList: Lossy<ShoppingEntry>?

        var hasAnySection: Bool {
            settings != nil || food != nil || training != nil || bodyMetrics != nil
                || daySetups != nil || fridge != nil || meals != nil || shoppingList != nil
        }
    }

    /// An array that keeps the records it can read and counts the ones it cannot, instead of failing the file.
    struct Lossy<Element: Decodable>: Decodable {
        var items: [Element] = []
        var unreadable = 0

        private struct Anything: Decodable {
            init(from decoder: Decoder) throws {}
        }

        init(from decoder: Decoder) throws {
            var container = try decoder.unkeyedContainer()
            while !container.isAtEnd {
                if let item = try? container.decode(Element.self) {
                    items.append(item)
                } else {
                    _ = try? container.decode(Anything.self)
                    unreadable += 1
                }
            }
        }
    }

    struct Settings: Decodable {
        var gender: String?
        var age: Int?
        var weightKg: Double?
        var heightCm: Double?
        var goal: String?
        var activityLevel: String?
        var useCustomGoals: Bool?
        var customCalories: Double?
        var customProtein: Double?
        var macroRestriction: String?
        var customFat: Double?
        var customCarbs: Double?
        var useAdaptiveCalories: Bool?
        var adaptiveBaseCalories: Double?
    }

    struct Food: Decodable {
        var id: String?
        var day: String?
        var date: Date?
        var createdAt: Date?
        var name: String?
        var calories: Double?
        var protein: Double?
        var carbs: Double?
        var fat: Double?
        var ingredients: String?
        var source: String?
    }

    struct Training: Decodable {
        var id: String?
        var day: String?
        var date: Date?
        var createdAt: Date?
        var name: String?
        var caloriesBurned: Double?
        var steps: Double?
        var tonnageKg: Double?
        var duration: String?
        var summary: String?
    }

    struct BodyMetric: Decodable {
        var id: String?
        var day: String?
        var date: Date?
        var weightKg: Double?
        var bodyFatPercent: Double?
        var musclePercent: Double?
        var waterPercent: Double?
        var visceralFat: Double?
        var metabolicAge: Double?
        var source: String?
        var note: String?
    }

    struct DaySetup: Decodable {
        var day: String?
        var mode: String?
        var baseCalories: Double?
        var baseProtein: Double?
    }

    struct FridgeItem: Decodable {
        var id: String?
        var createdAt: Date?
        var name: String?
        var calories: Double?
        var protein: Double?
        var carbs: Double?
        var fat: Double?
        var ingredients: String?
        var portionBasis: String?
        var portionGramsReference: Double?
        var category: String?
    }

    struct Meal: Decodable {
        var id: String?
        var dateSaved: Date?
        var name: String?
        var instructions: String?
        var calories: Double?
        var protein: Double?
        var carbs: Double?
        var fat: Double?
        var ingredients: String?
        var category: String?
    }

    struct ShoppingEntry: Decodable {
        var id: String?
        var name: String?
        var isCompleted: Bool?
    }

    enum ImportError: LocalizedError {
        case notAShapeForgeFile
        case unreadable(String)

        var errorDescription: String? {
            switch self {
            case .notAShapeForgeFile:
                return "This is not a ShapeForge data file."
            case .unreadable(let detail):
                return "The file could not be read: \(detail)"
            }
        }
    }

    // MARK: - Reading

    nonisolated static func decode(_ data: Data) throws -> File {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            guard let date = parseDate(text) else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a date: \(text)"))
            }
            return date
        }
        let file: File
        do {
            file = try decoder.decode(File.self, from: data)
        } catch {
            throw ImportError.unreadable(error.localizedDescription)
        }
        guard file.hasAnySection else { throw ImportError.notAShapeForgeFile }
        return file
    }

    /// "2026-12-20T09:26:44Z", the same with fractions of a second, or a plain day "2026-12-20".
    nonisolated static func parseDate(_ text: String) -> Date? {
        let plain = ISO8601DateFormatter()
        if let date = plain.date(from: text) { return date }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: text) { return date }
        return DateFormatter.yyyyMMdd.date(from: text)
    }

    // MARK: - Plan

    enum Kind: String, CaseIterable, Identifiable {
        case food, training, bodyMetrics, daySetups, fridge, meals, shoppingList
        var id: String { rawValue }

        var title: String {
            switch self {
            case .food: return "Diary"
            case .training: return "Workouts"
            case .bodyMetrics: return "Weigh-ins"
            case .daySetups: return "Day plans"
            case .fridge: return "Fridge"
            case .meals: return "Meals"
            case .shoppingList: return "Shopping list"
            }
        }
    }

    struct Count: Equatable {
        var new = 0
        var changed = 0
        var same = 0
        var unreadable = 0
        var total: Int { new + changed + same + unreadable }
    }

    /// What loading the file would do, worked out before anything is written.
    struct Plan: Identifiable {
        let id = UUID()
        let file: File
        var counts: [Kind: Count] = [:]

        var hasSettings: Bool { file.settings != nil }
        var totalNew: Int { counts.values.reduce(0) { $0 + $1.new } }
        var totalChanged: Int { counts.values.reduce(0) { $0 + $1.changed } }
        var totalUnreadable: Int { counts.values.reduce(0) { $0 + $1.unreadable } }
        /// sections the file carries, in a fixed order
        var kinds: [Kind] { Kind.allCases.filter { counts[$0] != nil } }
    }

    struct Outcome: Equatable {
        var added = 0
        var updated = 0
        var settingsApplied = false
    }

    private enum Step { case new, changed, same, unreadable }

    static func plan(for file: File, context: ModelContext) throws -> Plan {
        var plan = Plan(file: file)
        _ = try run(file, context: context, write: false, updateExisting: true) { kind, step in
            var count = plan.counts[kind] ?? Count()
            switch step {
            case .new: count.new += 1
            case .changed: count.changed += 1
            case .same: count.same += 1
            case .unreadable: count.unreadable += 1
            }
            plan.counts[kind] = count
        }
        for kind in Kind.allCases where plan.counts[kind] == nil && sectionIsPresent(kind, in: file) {
            plan.counts[kind] = Count()
        }
        return plan
    }

    /// Writes the plan's file into the store. `updateExisting` also overwrites records the app already has with
    /// the file's values; without it only new records are added.
    @discardableResult
    static func apply(_ plan: Plan, context: ModelContext, updateExisting: Bool, applySettings: Bool) throws -> Outcome {
        var outcome = try run(plan.file, context: context, write: true, updateExisting: updateExisting) { _, _ in }
        if applySettings, let settings = plan.file.settings {
            self.applySettings(settings)
            outcome.settingsApplied = true
        }
        try context.save()
        return outcome
    }

    private static func sectionIsPresent(_ kind: Kind, in file: File) -> Bool {
        switch kind {
        case .food: return file.food != nil
        case .training: return file.training != nil
        case .bodyMetrics: return file.bodyMetrics != nil
        case .daySetups: return file.daySetups != nil
        case .fridge: return file.fridge != nil
        case .meals: return file.meals != nil
        case .shoppingList: return file.shoppingList != nil
        }
    }

    // MARK: - The merge itself (one pass, used both to count and to write)

    private static func run(
        _ file: File,
        context: ModelContext,
        write: Bool,
        updateExisting: Bool,
        report: (Kind, Step) -> Void
    ) throws -> Outcome {
        var outcome = Outcome()
        /// ids this file has already brought in during this pass, so a record repeated in the file counts once
        var broughtIn = Set<UUID>()
        func note(_ kind: Kind, _ step: Step) {
            report(kind, step)
            guard write else { return }
            if step == .new { outcome.added += 1 }
            if step == .changed && updateExisting { outcome.updated += 1 }
        }

        if let section = file.food {
            let existing = try context.fetch(FetchDescriptor<FoodEntry>())
            let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            var lookalikes = Set(existing.map { foodKey(day: dayID($0.date), name: $0.name, calories: $0.calories, protein: $0.protein) })
            for _ in 0..<section.unreadable { note(.food, .unreadable) }
            for record in section.items {
                guard let name = cleanName(record.name), let day = resolveDay(record.day, record.date) else {
                    note(.food, .unreadable); continue
                }
                let calories = max(record.calories ?? 0, 0), protein = max(record.protein ?? 0, 0)
                let carbs = max(record.carbs ?? 0, 0), fat = max(record.fat ?? 0, 0)
                let id = record.id.flatMap(UUID.init(uuidString:))
                if let id, let entry = byID[id] {
                    let differs = entry.name != name || !same(entry.calories, calories) || !same(entry.protein, protein)
                        || !same(entry.carbs, carbs) || !same(entry.fat, fat)
                        || (record.ingredients != nil && entry.ingredients != record.ingredients)
                        || dayID(entry.date) != day.id
                        || (record.source != nil && entry.location != record.source)
                    guard differs else { note(.food, .same); continue }
                    note(.food, .changed)
                    if write && updateExisting {
                        entry.name = name
                        entry.calories = calories; entry.protein = protein; entry.carbs = carbs; entry.fat = fat
                        if let ingredients = record.ingredients { entry.ingredients = ingredients }
                        if let source = record.source { entry.location = source }
                        entry.date = EntryDay.stamp(for: day.date)
                    }
                    continue
                }
                if let id, !broughtIn.insert(id).inserted { note(.food, .same); continue }
                let key = foodKey(day: day.id, name: name, calories: calories, protein: protein)
                guard !lookalikes.contains(key) else { note(.food, .same); continue }
                note(.food, .new)
                lookalikes.insert(key)
                if write {
                    let entry = FoodEntry(
                        image: placeholderPhoto, name: name, calories: calories, protein: protein, carbs: carbs, fat: fat,
                        ingredients: record.ingredients ?? "", date: day.date, location: record.source ?? "fridge"
                    )
                    if let id { entry.id = id }
                    entry.createdAt = record.createdAt ?? Date()
                    context.insert(entry)
                }
            }
        }

        if let section = file.training {
            let existing = try context.fetch(FetchDescriptor<TrainingEntry>())
            let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            var lookalikes = Set(existing.map { trainingKey(day: dayID($0.date), name: $0.name, calories: $0.caloriesBurned, duration: $0.duration) })
            for _ in 0..<section.unreadable { note(.training, .unreadable) }
            for record in section.items {
                guard let name = cleanName(record.name), let day = resolveDay(record.day, record.date) else {
                    note(.training, .unreadable); continue
                }
                let calories = max(record.caloriesBurned ?? 0, 0)
                let duration = record.duration ?? ""
                let id = record.id.flatMap(UUID.init(uuidString:))
                if let id, let entry = byID[id] {
                    let differs = entry.name != name || !same(entry.caloriesBurned, calories) || entry.duration != duration
                        || !same(entry.steps, record.steps) || !same(entry.tonnageKg, record.tonnageKg)
                        || (record.summary != nil && entry.aiSummary != record.summary)
                        || dayID(entry.date) != day.id
                    guard differs else { note(.training, .same); continue }
                    note(.training, .changed)
                    if write && updateExisting {
                        entry.name = name
                        entry.caloriesBurned = calories
                        entry.duration = duration
                        entry.steps = record.steps
                        entry.tonnageKg = record.tonnageKg
                        if let summary = record.summary { entry.aiSummary = summary }
                        entry.date = EntryDay.stamp(for: day.date)
                    }
                    continue
                }
                if let id, !broughtIn.insert(id).inserted { note(.training, .same); continue }
                let key = trainingKey(day: day.id, name: name, calories: calories, duration: duration)
                guard !lookalikes.contains(key) else { note(.training, .same); continue }
                note(.training, .new)
                lookalikes.insert(key)
                if write {
                    let entry = TrainingEntry(
                        image: nil, name: name, caloriesBurned: calories, steps: record.steps,
                        tonnageKg: record.tonnageKg, duration: duration, date: day.date, aiSummary: record.summary
                    )
                    if let id { entry.id = id }
                    entry.createdAt = record.createdAt ?? Date()
                    context.insert(entry)
                }
            }
        }

        if let section = file.bodyMetrics {
            let existing = try context.fetch(FetchDescriptor<BodyMetricEntry>())
            let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            let ledger = DayZoneStore.current()
            var byDay = Dictionary(existing.map { (ledger.day(containing: $0.date), $0) }, uniquingKeysWith: { first, _ in first })
            for _ in 0..<section.unreadable { note(.bodyMetrics, .unreadable) }
            for record in section.items {
                guard let weight = record.weightKg, weight > 0, let day = resolveDay(record.day, record.date) else {
                    note(.bodyMetrics, .unreadable); continue
                }
                let id = record.id.flatMap(UUID.init(uuidString:))
                // the diary keeps one weigh-in a day, so a record for a day that has one is that day's record
                if let entry = id.flatMap({ byID[$0] }) ?? byDay[day.id] {
                    let differs = !same(entry.weightKg, weight) || !same(entry.bodyFatPercent, record.bodyFatPercent)
                        || !same(entry.musclePercent, record.musclePercent) || !same(entry.waterPercent, record.waterPercent)
                        || !same(entry.visceralFat, record.visceralFat) || !same(entry.metabolicAge, record.metabolicAge)
                    guard differs else { note(.bodyMetrics, .same); continue }
                    note(.bodyMetrics, .changed)
                    if write && updateExisting {
                        entry.weightKg = weight
                        entry.bodyFatPercent = record.bodyFatPercent
                        entry.musclePercent = record.musclePercent
                        entry.waterPercent = record.waterPercent
                        entry.visceralFat = record.visceralFat
                        entry.metabolicAge = record.metabolicAge
                        if let source = record.source { entry.source = source }
                        if let note = record.note { entry.note = note }
                    }
                    continue
                }
                note(.bodyMetrics, .new)
                // the file knows the day; a moment this phone would put on another day gives way to that day's noon
                let moment = record.date.flatMap { ledger.day(containing: $0) == day.id ? $0 : nil }
                let entry = BodyMetricEntry(
                    date: moment ?? WeighInDay.noon(of: day.id) ?? day.date,
                    weightKg: weight, bodyFatPercent: record.bodyFatPercent, musclePercent: record.musclePercent,
                    waterPercent: record.waterPercent, visceralFat: record.visceralFat, metabolicAge: record.metabolicAge,
                    note: record.note ?? "", source: record.source ?? "Manual"
                )
                if let id { entry.id = id }
                byDay[day.id] = entry
                if write { context.insert(entry) }
            }
        }

        if let section = file.daySetups {
            let existing = try context.fetch(FetchDescriptor<DailySetup>())
            var byDay = Dictionary(grouping: existing, by: \.dateID)
            for _ in 0..<section.unreadable { note(.daySetups, .unreadable) }
            for record in section.items {
                guard let day = resolveDay(record.day, nil) else { note(.daySetups, .unreadable); continue }
                let mode = DayMode.fromStoredValue(record.mode).rawValue
                if let rows = byDay[day.id], let shown = rows.last {
                    let differs = DayMode.fromStoredValue(shown.mode).rawValue != mode
                        || !same(shown.baseCalories, record.baseCalories) || !same(shown.baseProtein, record.baseProtein)
                    guard differs else { note(.daySetups, .same); continue }
                    note(.daySetups, .changed)
                    if write && updateExisting {
                        // a day can have more than one stored row; all of them get the file's values
                        for row in rows {
                            row.mode = mode
                            row.baseCalories = record.baseCalories
                            row.baseProtein = record.baseProtein
                        }
                    }
                    continue
                }
                note(.daySetups, .new)
                let setup = DailySetup(date: day.date, mode: DayMode.fromStoredValue(record.mode),
                                       baseCalories: record.baseCalories, baseProtein: record.baseProtein)
                setup.dateID = day.id
                byDay[day.id] = [setup]
                if write { context.insert(setup) }
            }
        }

        if let section = file.fridge {
            let existing = try context.fetch(FetchDescriptor<FavoriteFood>())
            let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            var lookalikes = Set(existing.map { libraryKey(name: $0.name, calories: $0.calories) })
            for _ in 0..<section.unreadable { note(.fridge, .unreadable) }
            for record in section.items {
                guard let name = cleanName(record.name) else { note(.fridge, .unreadable); continue }
                let calories = max(record.calories ?? 0, 0), protein = max(record.protein ?? 0, 0)
                let carbs = max(record.carbs ?? 0, 0), fat = max(record.fat ?? 0, 0)
                let basis = record.portionBasis.flatMap(FavoritePortionBasis.init(rawValue:))
                let category = record.category.flatMap { FridgeCategory(rawValue: $0) ?? FridgeCategory.fromAI($0) }
                let id = record.id.flatMap(UUID.init(uuidString:))
                if let id, let item = byID[id] {
                    let differs = item.name != name || !same(item.calories, calories) || !same(item.protein, protein)
                        || !same(item.carbs, carbs) || !same(item.fat, fat)
                        || (record.ingredients != nil && item.ingredients != record.ingredients)
                        || (basis != nil && item.portionBasis != basis)
                        || (record.portionGramsReference != nil && !same(item.portionGramsReference, record.portionGramsReference))
                        || (category != nil && item.category != category)
                    guard differs else { note(.fridge, .same); continue }
                    note(.fridge, .changed)
                    if write && updateExisting {
                        item.name = name
                        item.calories = calories; item.protein = protein; item.carbs = carbs; item.fat = fat
                        if let ingredients = record.ingredients { item.ingredients = ingredients }
                        if let basis { item.portionBasis = basis }
                        if let reference = record.portionGramsReference { item.portionGramsReference = reference }
                        if let category { item.category = category }
                    }
                    continue
                }
                if let id, !broughtIn.insert(id).inserted { note(.fridge, .same); continue }
                let key = libraryKey(name: name, calories: calories)
                guard !lookalikes.contains(key) else { note(.fridge, .same); continue }
                note(.fridge, .new)
                lookalikes.insert(key)
                if write {
                    let item = FavoriteFood(
                        image: nil, name: name, calories: calories, protein: protein, carbs: carbs, fat: fat,
                        ingredients: record.ingredients ?? "", category: category, portionBasis: basis,
                        portionGramsReference: record.portionGramsReference
                    )
                    if let id { item.id = id }
                    item.createdAt = record.createdAt ?? Date()
                    context.insert(item)
                }
            }
        }

        if let section = file.meals {
            let existing = try context.fetch(FetchDescriptor<SavedRecipe>())
            let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            var lookalikes = Set(existing.map { libraryKey(name: $0.name, calories: $0.calories) })
            for _ in 0..<section.unreadable { note(.meals, .unreadable) }
            for record in section.items {
                guard let name = cleanName(record.name) else { note(.meals, .unreadable); continue }
                let calories = max(record.calories ?? 0, 0), protein = max(record.protein ?? 0, 0)
                let carbs = max(record.carbs ?? 0, 0), fat = max(record.fat ?? 0, 0)
                let category = record.category.flatMap { MealCategory(rawValue: $0) ?? MealCategory.fromAI($0) }
                let id = record.id.flatMap(UUID.init(uuidString:))
                if let id, let meal = byID[id] {
                    let differs = meal.name != name || !same(meal.calories, calories) || !same(meal.protein, protein)
                        || !same(meal.carbs, carbs) || !same(meal.fat, fat)
                        || (record.ingredients != nil && meal.ingredients != record.ingredients)
                        || (record.instructions != nil && meal.instructions != record.instructions)
                        || (category != nil && meal.category != category)
                    guard differs else { note(.meals, .same); continue }
                    note(.meals, .changed)
                    if write && updateExisting {
                        meal.name = name
                        meal.calories = calories; meal.protein = protein; meal.carbs = carbs; meal.fat = fat
                        if let ingredients = record.ingredients { meal.ingredients = ingredients }
                        if let instructions = record.instructions { meal.instructions = instructions }
                        if let category { meal.category = category }
                    }
                    continue
                }
                if let id, !broughtIn.insert(id).inserted { note(.meals, .same); continue }
                let key = libraryKey(name: name, calories: calories)
                guard !lookalikes.contains(key) else { note(.meals, .same); continue }
                note(.meals, .new)
                lookalikes.insert(key)
                if write {
                    let meal = SavedRecipe(
                        image: nil, name: name, instructions: record.instructions ?? "", calories: calories,
                        protein: protein, carbs: carbs, fat: fat, ingredients: record.ingredients ?? "", category: category
                    )
                    if let id { meal.id = id }
                    if let saved = record.dateSaved { meal.dateSaved = saved }
                    context.insert(meal)
                }
            }
        }

        if let section = file.shoppingList {
            let existing = try context.fetch(FetchDescriptor<ShoppingItem>())
            let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            var names = Set(existing.map { $0.name.lowercased() })
            for _ in 0..<section.unreadable { note(.shoppingList, .unreadable) }
            for record in section.items {
                guard let name = cleanName(record.name) else { note(.shoppingList, .unreadable); continue }
                let id = record.id.flatMap(UUID.init(uuidString:))
                if let id, let item = byID[id] {
                    let differs = item.name != name || (record.isCompleted != nil && item.isCompleted != record.isCompleted)
                    guard differs else { note(.shoppingList, .same); continue }
                    note(.shoppingList, .changed)
                    if write && updateExisting {
                        item.name = name
                        if let done = record.isCompleted { item.isCompleted = done }
                    }
                    continue
                }
                if let id, !broughtIn.insert(id).inserted { note(.shoppingList, .same); continue }
                guard !names.contains(name.lowercased()) else { note(.shoppingList, .same); continue }
                note(.shoppingList, .new)
                names.insert(name.lowercased())
                if write {
                    let item = ShoppingItem(name: name)
                    item.isCompleted = record.isCompleted ?? false
                    if let id { item.id = id }
                    context.insert(item)
                }
            }
        }

        return outcome
    }

    // MARK: - Settings

    private static func applySettings(_ settings: Settings) {
        let defaults = UserDefaults.standard
        if let value = settings.gender { defaults.set(value, forKey: "userGender") }
        if let value = settings.age { defaults.set(value, forKey: "userAge") }
        if let value = settings.weightKg, value > 0 { defaults.set(value, forKey: "userWeight") }
        if let value = settings.heightCm, value > 0 { defaults.set(value, forKey: "userHeight") }
        if let value = settings.goal { defaults.set(value, forKey: "userGoal") }
        if let value = settings.activityLevel { defaults.set(value, forKey: "userActivity") }
        if let value = settings.useCustomGoals { defaults.set(value, forKey: "useCustomGoals") }
        if let value = settings.customCalories { defaults.set(value, forKey: "customCalories") }
        if let value = settings.customProtein { defaults.set(value, forKey: "customProtein") }
        if let value = settings.macroRestriction { defaults.set(value, forKey: "macroRestriction") }
        if let value = settings.customFat { defaults.set(value, forKey: "customFat") }
        if let value = settings.customCarbs { defaults.set(value, forKey: "customCarbs") }
        if let value = settings.useAdaptiveCalories { defaults.set(value, forKey: AdaptiveSettingsKeys.enabled) }
        if let value = settings.adaptiveBaseCalories { defaults.set(value, forKey: AdaptiveSettingsKeys.baseCalories) }
        ICloudSettingsSync.pushToICloud()
    }

    // MARK: - Helpers

    private static func dayID(_ date: Date) -> String {
        DateFormatter.yyyyMMdd.string(from: date)
    }

    /// The day a record belongs to: its `day` label when it has one, otherwise the day its moment falls on here.
    private static func resolveDay(_ label: String?, _ moment: Date?) -> (id: String, date: Date)? {
        if let label, let date = DateFormatter.yyyyMMdd.date(from: label), dayID(date) == label {
            return (label, date)
        }
        if let moment {
            return (dayID(moment), Calendar.current.startOfDay(for: moment))
        }
        return nil
    }

    private static func cleanName(_ name: String?) -> String? {
        guard let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    private static func same(_ lhs: Double, _ rhs: Double) -> Bool {
        abs(lhs - rhs) < 0.01
    }

    private static func same(_ lhs: Double?, _ rhs: Double?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil): return true
        case let (lhs?, rhs?): return abs(lhs - rhs) < 0.01
        default: return false
        }
    }

    private static func foodKey(day: String, name: String, calories: Double, protein: Double) -> String {
        "\(day)|\(name.lowercased())|\(Int(calories.rounded()))|\(Int(protein.rounded()))"
    }

    private static func trainingKey(day: String, name: String, calories: Double, duration: String) -> String {
        "\(day)|\(name.lowercased())|\(Int(calories.rounded()))|\(duration)"
    }

    private static func libraryKey(name: String, calories: Double) -> String {
        "\(name.lowercased())|\(Int(calories.rounded()))"
    }

    /// The same grey tile with a fork the diary shows for meals that were typed, not photographed.
    private static let placeholderPhoto: UIImage = {
        let size = CGSize(width: 150, height: 150)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(white: 0.15, alpha: 1.0).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 25).fill()
            if let icon = UIImage(
                systemName: "fork.knife.circle.fill",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 60, weight: .bold)
            )?.withTintColor(UIColor(white: 0.78, alpha: 1), renderingMode: .alwaysOriginal) {
                icon.draw(at: CGPoint(x: (size.width - icon.size.width) / 2, y: (size.height - icon.size.height) / 2))
            }
        }
    }()
}
