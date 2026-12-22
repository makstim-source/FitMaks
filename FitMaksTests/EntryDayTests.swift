import Foundation
import SwiftData
import Testing
import UIKit
@testable import FitMaks

/// 1.6 (27): a diary entry keeps its day wherever the phone travels, the diary opens on today after a night in
/// the background, and older months can be loaded.
@MainActor
struct EntryDayTests {
    private func zone(_ id: String) throws -> TimeZone {
        try #require(TimeZone(identifier: id))
    }

    private func day(of date: Date, in zone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private func moment(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, in zone: TimeZone) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)))
    }

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self, DailySetup.self,
                 BodyMetricEntry.self, SavedRecipe.self, ShoppingItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    @Test func lateDinnerKeepsItsDayInEveryZoneTheStampCovers() throws {
        let helsinki = try zone("Europe/Helsinki")
        // 23:40 in Helsinki is already the next day in Bangkok and still the previous evening in New York
        let dinner = try moment(2026, 12, 20, 23, 40, in: helsinki)
        let stamp = EntryDay.stamp(for: dinner, in: helsinki)

        for id in ["Europe/Helsinki", "Asia/Bangkok", "Asia/Makassar", "Atlantic/Canary", "America/New_York",
                   "America/Los_Angeles", "Pacific/Honolulu", "Asia/Tokyo", "Australia/Sydney", "Pacific/Auckland"] {
            #expect(day(of: stamp, in: try zone(id)) == "2026-12-20", "moved in \(id)")
        }
        #expect(day(of: dinner, in: try zone("Asia/Bangkok")) == "2026-12-21")
    }

    @Test func summerAndMidnightEntriesKeepTheirDay() throws {
        let helsinki = try zone("Europe/Helsinki")
        let midnight = try moment(2026, 7, 4, 0, 0, in: helsinki)
        let lastMinute = try moment(2026, 7, 4, 23, 59, in: helsinki)
        for original in [midnight, lastMinute] {
            let stamp = EntryDay.stamp(for: original, in: helsinki)
            #expect(day(of: stamp, in: helsinki) == "2026-07-04")
            #expect(day(of: stamp, in: try zone("Atlantic/Canary")) == "2026-07-04")
            #expect(day(of: stamp, in: try zone("Asia/Bangkok")) == "2026-07-04")
        }
        // every entry of a day shares one stored instant
        #expect(EntryDay.stamp(for: midnight, in: helsinki) == EntryDay.stamp(for: lastMinute, in: helsinki))
    }

    @Test func stampIsStableAndRecognisesItself() throws {
        let bangkok = try zone("Asia/Bangkok")
        let lunch = try moment(2027, 1, 14, 13, 5, in: bangkok)
        let stamp = EntryDay.stamp(for: lunch, in: bangkok)
        #expect(EntryDay.stamp(for: stamp, in: bangkok) == stamp)
        #expect(EntryDay.isStamp(stamp, in: bangkok))
        #expect(!EntryDay.isStamp(lunch, in: bangkok))
        // read back at home, the Bangkok lunch is still on the 14th
        #expect(EntryDay.stamp(for: stamp, in: try zone("Europe/Helsinki")) == stamp)
    }

    @Test func zonesOutsideTheUniversalWindowFallBackToLocalNoon() throws {
        for id in ["Pacific/Pago_Pago", "Pacific/Kiritimati"] {
            let local = try zone(id)
            let breakfast = try moment(2026, 12, 20, 8, 0, in: local)
            let stamp = EntryDay.stamp(for: breakfast, in: local)
            #expect(day(of: stamp, in: local) == "2026-12-20")
            #expect(EntryDay.isStamp(stamp, in: local))
        }
    }

    @Test func anchoringKeepsTheLoggedTime() throws {
        let helsinki = try zone("Europe/Helsinki")
        let logged = try moment(2026, 12, 20, 23, 40, in: helsinki)
        let earlier = try moment(2026, 12, 20, 9, 0, in: helsinki)

        let withoutTime = try #require(EntryDay.anchored(date: logged, createdAt: nil, in: helsinki))
        #expect(withoutTime.createdAt == logged)
        #expect(day(of: withoutTime.date, in: helsinki) == "2026-12-20")

        let withTime = try #require(EntryDay.anchored(date: logged, createdAt: earlier, in: helsinki))
        #expect(withTime.createdAt == earlier)

        #expect(EntryDay.anchored(date: withoutTime.date, createdAt: logged, in: helsinki) == nil)
    }

    @Test func newEntriesAreStoredAtTheirDayStamp() throws {
        let now = Date()
        let food = FoodEntry(image: UIImage(), name: "Soup", calories: 300, protein: 20, ingredients: "", date: now)
        let workout = TrainingEntry(image: nil, name: "Padel", caloriesBurned: 500, duration: "1h", date: now)
        #expect(EntryDay.isStamp(food.date))
        #expect(EntryDay.isStamp(workout.date))
        #expect(Calendar.current.isDate(food.date, inSameDayAs: now))
        #expect(food.date == workout.date)
    }

    @Test func oldDiaryMovesToStampsOnceAndKeepsEveryDay() async throws {
        let context = try makeContext()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var expected: [UUID: String] = [:]

        // entries the way older builds stored them: at the moment they were logged, or at midnight
        for back in 1...40 {
            let dayStart = try #require(calendar.date(byAdding: .day, value: -back, to: today))
            for (hour, minute) in [(0, 0), (8, 15), (23, 50)] {
                let logged = try #require(calendar.date(bySettingHour: hour, minute: minute, second: 0, of: dayStart))
                let entry = FoodEntry(image: UIImage(), name: "Meal \(back)-\(hour)", calories: 400, protein: 30, ingredients: "", date: logged)
                entry.date = logged
                entry.createdAt = hour == 8 ? nil : logged
                context.insert(entry)
                expected[entry.id] = DateFormatter.yyyyMMdd.string(from: logged)
            }
            let logged = try #require(calendar.date(bySettingHour: 23, minute: 30, second: 0, of: dayStart))
            let workout = TrainingEntry(image: nil, name: "Gym \(back)", caloriesBurned: 300, duration: "50 min", date: logged)
            workout.date = logged
            workout.createdAt = nil
            context.insert(workout)
            expected[workout.id] = DateFormatter.yyyyMMdd.string(from: logged)
        }
        try context.save()

        let key = "hasAnchoredEntryDaysV1"
        let before = UserDefaults.standard.object(forKey: key)
        UserDefaults.standard.removeObject(forKey: key)
        defer { UserDefaults.standard.set(before, forKey: key) }

        await DataMigrator.anchorEntryDaysIfNeeded(modelContext: context)
        #expect(UserDefaults.standard.bool(forKey: key))

        let food = try context.fetch(FetchDescriptor<FoodEntry>())
        let training = try context.fetch(FetchDescriptor<TrainingEntry>())
        #expect(food.count == 120)
        #expect(training.count == 40)
        for entry in food {
            #expect(DateFormatter.yyyyMMdd.string(from: entry.date) == expected[entry.id])
            #expect(EntryDay.isStamp(entry.date))
            #expect(entry.createdAt != nil)
        }
        for entry in training {
            #expect(DateFormatter.yyyyMMdd.string(from: entry.date) == expected[entry.id])
            #expect(EntryDay.isStamp(entry.date))
            #expect(entry.createdAt != nil)
        }

        // a second run finds nothing to do
        #expect(DataMigrator.anchorLoadedEntryDays(food: food, training: training) == 0)
    }

    @Test func diaryOpensOnTodayAfterANightInTheBackground() throws {
        let viewModel = HomeViewModel()
        let calendar = Calendar.current
        let yesterdayEvening = viewModel.selectedDate
        let nextMorning = try #require(calendar.date(byAdding: .day, value: 1, to: yesterdayEvening))

        // nothing moves unless the app really was in the background
        #expect(!viewModel.handleBecameActive(now: nextMorning))
        #expect(viewModel.selectedDate == yesterdayEvening)

        viewModel.noteEnteredBackground()
        #expect(viewModel.handleBecameActive(now: nextMorning))
        #expect(calendar.isDate(viewModel.selectedDate, inSameDayAs: nextMorning))
    }

    @Test func aDayPickedOnPurposeStaysWhileItIsStillTheSameDay() throws {
        let viewModel = HomeViewModel()
        let calendar = Calendar.current
        let now = Date()
        let lastWeek = try #require(calendar.date(byAdding: .day, value: -7, to: now))
        viewModel.selectedDate = lastWeek

        viewModel.noteEnteredBackground()
        #expect(viewModel.handleBecameActive(now: now))
        #expect(viewModel.selectedDate == lastWeek)
    }

    @Test func historyWindowGrowsToTheMonthAsked() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try zone("Europe/Helsinki")
        let now = try moment(2026, 12, 23, 10, 0, in: calendar.timeZone)

        let start = DiaryHistoryWindow.defaultStart(now: now, calendar: calendar)
        #expect(day(of: start, in: calendar.timeZone) == "2026-08-25")

        let april = try moment(2026, 4, 17, 12, 0, in: calendar.timeZone)
        let wanted = DiaryHistoryWindow.start(covering: april, calendar: calendar)
        #expect(day(of: wanted, in: calendar.timeZone) == "2026-03-18")
        #expect(wanted < start)
    }
}
