import Foundation
import SwiftData
import Testing
import UIKit
@testable import FitMaks

/// 1.6 (27): "Export My Data" writes everything the app keeps, and "Import Data" reads the same file back.
@MainActor
struct DataBackupTests {
    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self, DailySetup.self,
                 BodyMetricEntry.self, SavedRecipe.self, ShoppingItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    /// A small diary with one record of every kind.
    private func fill(_ context: ModelContext) throws {
        let calendar = Calendar.current
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: Date()))
        context.insert(FoodEntry(image: UIImage(), name: "Salmon Bowl", calories: 640, protein: 42, carbs: 55, fat: 24,
                                 ingredients: "Salmon;150g;310;31;0;20\nRice;180g;234;4;51;1", date: yesterday, location: "recipe"))
        context.insert(FoodEntry(image: UIImage(), name: "Skyr", calories: 95, protein: 17, carbs: 6, fat: 0,
                                 ingredients: "Skyr;150g;95;17;6;0", date: Date(), location: "favorite"))
        context.insert(TrainingEntry(image: nil, name: "Padel", caloriesBurned: 620, steps: 7200, tonnageKg: nil,
                                     duration: "1h 30m", date: yesterday, aiSummary: "Avg HR 141"))
        context.insert(BodyMetricEntry(date: yesterday, weightKg: 86.4, bodyFatPercent: 22.1, source: "Apple Health"))
        context.insert(DailySetup(date: yesterday, mode: .cardio, baseCalories: 1600, baseProtein: 160))
        context.insert(FavoriteFood(image: nil, name: "Chicken Breast", calories: 165, protein: 31, carbs: 0, fat: 4,
                                    ingredients: "Chicken Breast;100g;165;31;0;4", category: .proteins,
                                    portionBasis: .per100g, portionGramsReference: 100))
        context.insert(SavedRecipe(image: nil, name: "Oat Pancakes", instructions: "Blend and fry.", calories: 410,
                                   protein: 28, carbs: 48, fat: 11, ingredients: "Oats;60g;230;8;40;4", category: .breakfast))
        let milk = ShoppingItem(name: "Oat milk")
        milk.isCompleted = true
        context.insert(milk)
        try context.save()
    }

    private func counts(_ context: ModelContext) throws -> [Int] {
        [
            try context.fetchCount(FetchDescriptor<FoodEntry>()),
            try context.fetchCount(FetchDescriptor<TrainingEntry>()),
            try context.fetchCount(FetchDescriptor<BodyMetricEntry>()),
            try context.fetchCount(FetchDescriptor<DailySetup>()),
            try context.fetchCount(FetchDescriptor<FavoriteFood>()),
            try context.fetchCount(FetchDescriptor<SavedRecipe>()),
            try context.fetchCount(FetchDescriptor<ShoppingItem>())
        ]
    }

    private func json(_ data: Data) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func exportCarriesEverySection() throws {
        let source = try makeContext()
        try fill(source)
        let file = try json(try DataExporter.makeData(context: source, steps: [:]))

        #expect(file["format"] as? String == "shapeforge-backup")
        #expect(file["formatVersion"] as? Int == 2)
        for (section, count) in [("food", 2), ("training", 1), ("bodyMetrics", 1), ("daySetups", 1), ("fridge", 1), ("meals", 1), ("shoppingList", 1)] {
            #expect((file[section] as? [[String: Any]])?.count == count, "\(section)")
        }
        let fridge = try #require((file["fridge"] as? [[String: Any]])?.first)
        #expect(fridge["name"] as? String == "Chicken Breast")
        #expect(fridge["portionBasis"] as? String == "per100g")
        #expect(fridge["id"] as? String != nil)
    }

    @Test func aFileLoadsIntoAnEmptyAppAndASecondLoadAddsNothing() throws {
        let source = try makeContext()
        try fill(source)
        let data = try DataExporter.makeData(context: source, steps: [:])

        let target = try makeContext()
        let file = try DataImporter.decode(data)
        let plan = try DataImporter.plan(for: file, context: target)
        #expect(plan.totalNew == 8)
        #expect(plan.totalChanged == 0)
        #expect(plan.kinds.count == 7)

        let outcome = try DataImporter.apply(plan, context: target, updateExisting: false, applySettings: false)
        #expect(outcome.added == 8)
        #expect(try counts(target) == (try counts(source)))

        // the records are the same ones: ids, days and values came across
        let sourceFood = try source.fetch(FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\.name)]))
        let targetFood = try target.fetch(FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\.name)]))
        #expect(sourceFood.map(\.id) == targetFood.map(\.id))
        #expect(sourceFood.map(\.date) == targetFood.map(\.date))
        #expect(sourceFood.map(\.calories) == targetFood.map(\.calories))
        #expect(sourceFood.map(\.location) == targetFood.map(\.location))
        #expect(sourceFood.map(\.ingredients) == targetFood.map(\.ingredients))
        let meal = try #require(try target.fetch(FetchDescriptor<SavedRecipe>()).first)
        #expect(meal.category == .breakfast)
        #expect(meal.instructions == "Blend and fry.")
        let item = try #require(try target.fetch(FetchDescriptor<FavoriteFood>()).first)
        #expect(item.portionBasis == .per100g)
        #expect(item.category == .proteins)
        let setup = try #require(try target.fetch(FetchDescriptor<DailySetup>()).first)
        #expect(setup.mode == DayMode.cardio.rawValue)
        #expect(setup.baseCalories == 1600)
        #expect(try target.fetch(FetchDescriptor<ShoppingItem>()).first?.isCompleted == true)

        let again = try DataImporter.plan(for: file, context: target)
        #expect(again.totalNew == 0)
        #expect(again.totalChanged == 0)
        let secondOutcome = try DataImporter.apply(again, context: target, updateExisting: true, applySettings: false)
        #expect(secondOutcome == DataImporter.Outcome())
        #expect(try counts(target) == (try counts(source)))
    }

    @Test func aChangedRecordIsUpdatedOnlyWhenAsked() throws {
        let store = try makeContext()
        try fill(store)
        var file = try json(try DataExporter.makeData(context: store, steps: [:]))
        var food = try #require(file["food"] as? [[String: Any]])
        let index = try #require(food.firstIndex { $0["name"] as? String == "Salmon Bowl" })
        food[index]["calories"] = 700.0
        file["food"] = food
        let edited = try DataImporter.decode(try JSONSerialization.data(withJSONObject: file))

        let plan = try DataImporter.plan(for: edited, context: store)
        #expect(plan.totalNew == 0)
        #expect(plan.counts[.food]?.changed == 1)
        #expect(plan.totalChanged == 1)

        try DataImporter.apply(plan, context: store, updateExisting: false, applySettings: false)
        let untouched = try #require(try store.fetch(FetchDescriptor<FoodEntry>()).first { $0.name == "Salmon Bowl" })
        #expect(untouched.calories == 640)

        let outcome = try DataImporter.apply(plan, context: store, updateExisting: true, applySettings: false)
        #expect(outcome.updated == 1)
        #expect(untouched.calories == 700)
        #expect(try store.fetchCount(FetchDescriptor<FoodEntry>()) == 2)
    }

    @Test func anOlderFileWithoutIdsDoesNotDoubleTheDiary() throws {
        let store = try makeContext()
        try fill(store)
        var file = try json(try DataExporter.makeData(context: store, steps: [:]))
        for section in ["food", "training", "bodyMetrics", "fridge", "meals", "shoppingList"] {
            let records = try #require(file[section] as? [[String: Any]])
            file[section] = records.map { record in
                var record = record
                record["id"] = nil
                return record
            }
        }
        let withoutIDs = try DataImporter.decode(try JSONSerialization.data(withJSONObject: file))
        let plan = try DataImporter.plan(for: withoutIDs, context: store)
        #expect(plan.totalNew == 0)
        #expect(plan.totalChanged == 0)
    }

    @Test func aFileMadeByHandAddsOnlyWhatItCarries() throws {
        let store = try makeContext()
        try fill(store)
        let before = try counts(store)
        let handMade = """
        {
          "fridge": [
            {"name": "Cottage Cheese", "calories": 98, "protein": 11, "carbs": 3.4, "fat": 4.3, "portionBasis": "per100g", "category": "dairy"},
            {"name": "Chicken Breast", "calories": 165, "protein": 31}
          ],
          "food": [
            {"day": "2026-12-24", "name": "Oatmeal with Berries", "calories": 350, "protein": 12, "carbs": 58, "fat": 7},
            {"name": 5},
            {"name": "No day at all", "calories": 100}
          ],
          "daySetups": [{"day": "2026-12-24", "mode": "\(DayMode.gym.rawValue)"}]
        }
        """
        let file = try DataImporter.decode(Data(handMade.utf8))
        let plan = try DataImporter.plan(for: file, context: store)
        #expect(plan.counts[.fridge] == DataImporter.Count(new: 1, changed: 0, same: 1, unreadable: 0))
        #expect(plan.counts[.food] == DataImporter.Count(new: 1, changed: 0, same: 0, unreadable: 2))
        #expect(plan.counts[.daySetups]?.new == 1)
        #expect(plan.counts[.meals] == nil)
        #expect(!plan.hasSettings)

        let outcome = try DataImporter.apply(plan, context: store, updateExisting: false, applySettings: false)
        #expect(outcome.added == 3)
        let after = try counts(store)
        #expect(after[0] == before[0] + 1)
        #expect(after[3] == before[3] + 1)
        #expect(after[4] == before[4] + 1)
        #expect(after[5] == before[5])

        let oatmeal = try #require(try store.fetch(FetchDescriptor<FoodEntry>()).first { $0.name == "Oatmeal with Berries" })
        #expect(DateFormatter.yyyyMMdd.string(from: oatmeal.date) == "2026-12-24")
        #expect(EntryDay.isStamp(oatmeal.date))
        let setup = try #require(try store.fetch(FetchDescriptor<DailySetup>()).first { $0.dateID == "2026-12-24" })
        #expect(setup.mode == DayMode.gym.rawValue)
    }

    @Test func somethingElseIsRefused() throws {
        #expect(throws: DataImporter.ImportError.self) {
            try DataImporter.decode(Data(#"{"hello": "world"}"#.utf8))
        }
        #expect(throws: DataImporter.ImportError.self) {
            try DataImporter.decode(Data("not json".utf8))
        }
    }
}
