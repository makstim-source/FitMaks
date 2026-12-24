import Foundation
import SwiftData
import UserNotifications

/// Deletes everything ShapeForge keeps about a person. There is no account on a server: the diary lives on the
/// devices and in the person's own iCloud, the profile and goals in the iCloud key-value store, the name and e-mail
/// from Sign in with Apple in the app's settings.
///
/// The diary screens hold the very records being deleted, so the app first puts up a screen of its own
/// (`isErasing`) and only then deletes; afterwards it starts from the first screen again.
@MainActor @Observable
final class DataEraser {
    static let shared = DataEraser()

    struct Summary: Equatable {
        var meals = 0
        var workouts = 0
        var weighIns = 0
        var days = 0
        var library = 0
        var shopping = 0

        var total: Int { meals + workouts + weighIns + days + library + shopping }

        /// "1,204 meals", "96 workouts": only what there is
        var lines: [String] {
            [(meals, "meal", "meals"), (workouts, "workout", "workouts"), (weighIns, "weigh-in", "weigh-ins"),
             (days, "day plan", "day plans"), (library, "Fridge and Meals item", "Fridge and Meals items"),
             (shopping, "shopping list item", "shopping list items")]
                .filter { $0.0 > 0 }
                .map { "\($0.0.formatted()) \($0.0 == 1 ? $0.1 : $0.2)" }
        }
    }

    private(set) var isErasing = false
    private(set) var failure: String?

    /// Settings that go away with the diary. The free scans of the day and the number the AI server counts requests
    /// by stay: deleting data is not a way around the daily limit. The theme says nothing about the person.
    static let settingsKeys: [String] = ICloudSettingsSync.syncKeys + [
        "hasSeenSignIn", "seenAchievementUnlockIDs", "lastViewedWeeklyReportID",
        AIConsent.decisionKey, AIConsent.dateKey, DayZoneStore.key
    ]

    static func summary(context: ModelContext) throws -> Summary {
        Summary(
            meals: try context.fetchCount(FetchDescriptor<FoodEntry>()),
            workouts: try context.fetchCount(FetchDescriptor<TrainingEntry>()),
            weighIns: try context.fetchCount(FetchDescriptor<BodyMetricEntry>()),
            days: try context.fetchCount(FetchDescriptor<DailySetup>()),
            library: try context.fetchCount(FetchDescriptor<FavoriteFood>())
                + (try context.fetchCount(FetchDescriptor<SavedRecipe>())),
            shopping: try context.fetchCount(FetchDescriptor<ShoppingItem>())
        )
    }

    /// Takes the diary off the screen; `ErasingDataView` then does the work.
    func begin() {
        failure = nil
        isErasing = true
    }

    func eraseAll(container: ModelContainer) async {
        guard isErasing else { return }
        do {
            // the closing screens let go of their records first
            try await Task.sleep(nanoseconds: 600_000_000)
            let context = ModelContext(container)
            context.autosaveEnabled = false
            try await Self.deleteRecords(in: context)
            Self.deleteSettings()
            isErasing = false
        } catch {
            failure = "Some data could not be deleted: \(error.localizedDescription)"
        }
    }

    func giveUp() {
        failure = nil
        isErasing = false
    }

    /// Record by record, because a bulk delete does not reach the other devices through iCloud.
    static func deleteRecords(in context: ModelContext) async throws {
        try await deleteAll(FoodEntry.self, in: context)
        try await deleteAll(TrainingEntry.self, in: context)
        try await deleteAll(BodyMetricEntry.self, in: context)
        try await deleteAll(DailySetup.self, in: context)
        try await deleteAll(FavoriteFood.self, in: context)
        try await deleteAll(SavedRecipe.self, in: context)
        try await deleteAll(ShoppingItem.self, in: context)
    }

    private static func deleteAll<Model: PersistentModel>(
        _ type: Model.Type,
        in context: ModelContext,
        page: Int = 100
    ) async throws {
        while true {
            var descriptor = FetchDescriptor<Model>()
            descriptor.fetchLimit = page
            let records = try context.fetch(descriptor)
            guard !records.isEmpty else { return }
            for record in records { context.delete(record) }
            try context.save()
            await Task.yield()
        }
    }

    static func deleteSettings(defaults: UserDefaults = .standard, now: Date = Date()) {
        AIConsent.shared.forget()
        AuthService.shared.signOut()
        for key in settingsKeys { defaults.removeObject(forKey: key) }
        // weigh-ins stay in Apple Health; without this the next launch would bring the last 60 days back
        defaults.set(now, forKey: "lastHealthWeightSyncDate")
        ICloudSettingsSync.removeFromICloud()
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}
