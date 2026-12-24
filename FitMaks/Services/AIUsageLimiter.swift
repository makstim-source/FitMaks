import Foundation

@MainActor enum AIUsageLimiter {
    private static let scanCountKey = "fitmaks_free_scan_count"
    private static let scanDateKey = "fitmaks_free_scan_date"
    static let dailyFreeLimit = 2

    static var scansUsedToday: Int {
        resetIfNewDay()
        return UserDefaults.standard.integer(forKey: scanCountKey)
    }

    static var scansRemaining: Int {
        max(dailyFreeLimit - scansUsedToday, 0)
    }

    static var canScan: Bool {
        SubscriptionManager.shared.isPro || scansRemaining > 0
    }

    static func canConsume(_ count: Int) -> Bool {
        SubscriptionManager.shared.isPro || scansRemaining >= count
    }

    static func recordScan() {
        guard !SubscriptionManager.shared.isPro else { return }
        resetIfNewDay()
        let count = UserDefaults.standard.integer(forKey: scanCountKey)
        UserDefaults.standard.set(count + 1, forKey: scanCountKey)
    }

    static func recordScans(_ count: Int) {
        guard !SubscriptionManager.shared.isPro else { return }
        resetIfNewDay()
        let current = UserDefaults.standard.integer(forKey: scanCountKey)
        UserDefaults.standard.set(current + count, forKey: scanCountKey)
    }

    /// A scan the person did not allow never went out, so it is not used up.
    static func refundScans(_ count: Int) {
        guard !SubscriptionManager.shared.isPro else { return }
        resetIfNewDay()
        let current = UserDefaults.standard.integer(forKey: scanCountKey)
        UserDefaults.standard.set(max(current - count, 0), forKey: scanCountKey)
    }

    private static func resetIfNewDay() {
        let today = DateFormatter.yyyyMMdd.string(from: Date())
        let stored = UserDefaults.standard.string(forKey: scanDateKey) ?? ""
        if stored != today {
            UserDefaults.standard.set(today, forKey: scanDateKey)
            UserDefaults.standard.set(0, forKey: scanCountKey)
        }
    }
}
