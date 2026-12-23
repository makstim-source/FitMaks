import Foundation
import SwiftData

/// One-time passes over the stored data.
///
/// They work on the main `ModelContext`, the one the screens read through, so they must run on the main actor.
/// Without the annotation an `async` function here runs on a background thread while the home screen fetches
/// through the same context, and SwiftData aborts the app (build 27 crashed that way on the first launch).
@MainActor
enum DataMigrator {
    private static func yieldIfNeeded(_ index: Int, every batchSize: Int = 40) async {
        if index > 0 && index.isMultiple(of: batchSize) { await Task.yield() }
    }

    static func migrateCarbsFatIfNeeded(modelContext: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: "hasMigratedCarbsFat") else { return }

        func estimate(_ calories: Double, _ protein: Double) -> (carbs: Double, fat: Double) {
            let remaining = max(calories - protein * 4, 0)
            return (remaining * 0.55 / 4, remaining * 0.45 / 9)
        }

        var didChange = false
        let foodEntries = (try? modelContext.fetch(FetchDescriptor<FoodEntry>())) ?? []
        for (index, entry) in foodEntries.enumerated() where entry.carbs == 0 && entry.fat == 0 && entry.calories > 0 {
            let (c, f) = estimate(entry.calories, entry.protein)
            entry.carbs = c; entry.fat = f; didChange = true
            await yieldIfNeeded(index)
        }

        let favorites = (try? modelContext.fetch(FetchDescriptor<FavoriteFood>())) ?? []
        for (index, fav) in favorites.enumerated() where fav.carbs == 0 && fav.fat == 0 && fav.calories > 0 {
            let (c, f) = estimate(fav.calories, fav.protein)
            fav.carbs = c; fav.fat = f; didChange = true
            await yieldIfNeeded(index)
        }

        let recipes = (try? modelContext.fetch(FetchDescriptor<SavedRecipe>())) ?? []
        for (index, recipe) in recipes.enumerated() where recipe.carbs == 0 && recipe.fat == 0 && recipe.calories > 0 {
            let (c, f) = estimate(recipe.calories, recipe.protein)
            recipe.carbs = c; recipe.fat = f; didChange = true
            await yieldIfNeeded(index)
        }

        if didChange { try? modelContext.save() }
        UserDefaults.standard.set(true, forKey: "hasMigratedCarbsFat")
    }

    static func migrateCategoriesIfNeeded(modelContext: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: "hasMigratedCategoriesV3") else { return }

        var didChange = false
        let favorites = (try? modelContext.fetch(FetchDescriptor<FavoriteFood>())) ?? []
        for (index, fav) in favorites.enumerated() {
            fav.categoryRaw = FridgeCategory.infer(name: fav.name, ingredients: fav.ingredients).rawValue
            didChange = true
            await yieldIfNeeded(index)
        }

        let recipes = (try? modelContext.fetch(FetchDescriptor<SavedRecipe>())) ?? []
        for (index, recipe) in recipes.enumerated() {
            recipe.categoryRaw = MealCategory.infer(name: recipe.name, ingredients: recipe.ingredients, dateSaved: recipe.dateSaved).rawValue
            didChange = true
            await yieldIfNeeded(index)
        }

        if didChange { try? modelContext.save() }
        UserDefaults.standard.set(true, forKey: "hasMigratedCategoriesV3")
    }

    static func refineFridgeCategoriesIfNeeded(modelContext: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: "hasRefinedFridgeCategoriesV7") else { return }

        var didChange = false
        let favorites = (try? modelContext.fetch(FetchDescriptor<FavoriteFood>())) ?? []
        for (index, fav) in favorites.enumerated() {
            fav.categoryRaw = FridgeCategory.resolve(name: fav.name, ingredients: fav.ingredients, aiRawValue: nil).rawValue
            didChange = true
            await yieldIfNeeded(index)
        }

        if didChange { try? modelContext.save() }
        UserDefaults.standard.set(true, forKey: "hasRefinedFridgeCategoriesV7")
    }

    /// 1.6 (27): every meal and workout moves to its day's stamp (see `EntryDay`), so its day no longer depends
    /// on the phone's time zone. The day it keeps is the one the phone shows at this moment; the time it was
    /// logged stays in `createdAt`. Runs once over the whole diary.
    static func anchorEntryDaysIfNeeded(modelContext: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: "hasAnchoredEntryDaysV1") else { return }
        guard let food = try? modelContext.fetch(FetchDescriptor<FoodEntry>()),
              let training = try? modelContext.fetch(FetchDescriptor<TrainingEntry>()) else { return }

        // One uninterrupted pass: nothing else touches the diary between the fetch and the save.
        var changed = 0
        for entry in food {
            if let anchored = EntryDay.anchored(date: entry.date, createdAt: entry.createdAt) {
                entry.createdAt = anchored.createdAt
                entry.date = anchored.date
                changed += 1
            }
        }
        for entry in training {
            if let anchored = EntryDay.anchored(date: entry.date, createdAt: entry.createdAt) {
                entry.createdAt = anchored.createdAt
                entry.date = anchored.date
                changed += 1
            }
        }

        if changed > 0 {
            do { try modelContext.save() } catch { return }
        }
        UserDefaults.standard.set(true, forKey: "hasAnchoredEntryDaysV1")
    }

    /// Entries that reached this phone still stored at the moment they were logged (written by an older build on
    /// another device) get their day's stamp too. Looks only at what is already loaded.
    @discardableResult
    static func anchorLoadedEntryDays(food: [FoodEntry], training: [TrainingEntry]) -> Int {
        var changed = 0
        for entry in food {
            if let anchored = EntryDay.anchored(date: entry.date, createdAt: entry.createdAt) {
                entry.createdAt = anchored.createdAt
                entry.date = anchored.date
                changed += 1
            }
        }
        for entry in training {
            if let anchored = EntryDay.anchored(date: entry.date, createdAt: entry.createdAt) {
                entry.createdAt = anchored.createdAt
                entry.date = anchored.date
                changed += 1
            }
        }
        return changed
    }

    static func runAll(modelContext: ModelContext) async {
        await anchorEntryDaysIfNeeded(modelContext: modelContext)
        await migrateCarbsFatIfNeeded(modelContext: modelContext)
        await migrateCategoriesIfNeeded(modelContext: modelContext)
        await refineFridgeCategoriesIfNeeded(modelContext: modelContext)
    }
}
