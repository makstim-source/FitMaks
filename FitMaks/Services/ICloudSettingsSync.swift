import Foundation

enum ICloudSettingsSync {
    private static let kvStore = NSUbiquitousKeyValueStore.default
    private static let queue = DispatchQueue(label: "com.fitmaks.icloud-sync")

    static let syncKeys = [
        "userGender", "userAge", "userWeight", "userHeight",
        "userGoal", "userActivity", "useCustomGoals",
        "customCalories", "customProtein",
        "macroRestriction", "customFat", "customCarbs",
        "useAdaptiveCalories", "adaptiveBaseCalories", "adaptiveWeekID",
        "hasCompletedOnboarding",
        "lastKnownBaseCaloriesGoal", "lastKnownBaseProteinGoal",
        "appleUserName", "appleUserEmail"
    ]

    static func pushToICloud() {
        queue.async {
            for key in syncKeys {
                if let value = UserDefaults.standard.object(forKey: key) {
                    kvStore.set(value, forKey: key)
                }
            }
            kvStore.synchronize()
        }
    }

    static func pullFromICloud() {
        queue.async {
            kvStore.synchronize()

            for key in syncKeys {
                guard let cloudValue = kvStore.object(forKey: key) else { continue }
                let localValue = UserDefaults.standard.object(forKey: key)

                if localValue == nil || isDefault(key: key, value: localValue) {
                    UserDefaults.standard.set(cloudValue, forKey: key)
                }
            }
        }
    }

    /// Part of deleting all data: the copies of the profile and goals in iCloud.
    static func removeFromICloud() {
        queue.async {
            for key in syncKeys { kvStore.removeObject(forKey: key) }
            kvStore.synchronize()
        }
    }

    static func startObserving() {
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: kvStore,
            queue: .main
        ) { _ in
            pullFromICloud()
        }
        kvStore.synchronize()
    }

    private static func isDefault(key: String, value: Any?) -> Bool {
        switch key {
        case "userAge":
            return (value as? Int) == 30
        case "userWeight":
            return (value as? Double) == 80.0
        case "userHeight":
            return (value as? Double) == 180.0
        case "userGender":
            return (value as? String) == "Male"
        case "userGoal":
            return (value as? String) == "Lose Weight"
        case "userActivity":
            return (value as? String) == "Moderate"
        case "hasCompletedOnboarding":
            return (value as? Bool) == false
        case "useCustomGoals", "useAdaptiveCalories":
            return (value as? Bool) == false
        case "adaptiveWeekID":
            return (value as? String) == ""
        case "customCalories", "customProtein", "customFat", "customCarbs", "adaptiveBaseCalories":
            return (value as? Double) == 0.0
        case "macroRestriction":
            return (value as? String) == "none"
        default:
            return false
        }
    }
}
