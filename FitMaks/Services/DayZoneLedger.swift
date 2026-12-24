import Foundation

/// Which time zone each calendar day was lived in, so a past day's steps are read from Apple Health with the
/// boundaries that day really had. Without it a trip re-cuts every earlier day by the new zone's midnight: fly
/// east and each evening's steps move to the next day, which rewrites step wins and the streak.
///
/// Stored as change points. Every day before the first change belongs to `baseZone`, the zone the phone was in
/// when this first ran. A day runs from the midnight that ended the day before (in that day's zone) to its own
/// midnight (in its own zone), so days never overlap and never leave a gap; a travel day is simply shorter or
/// longer than 24 hours.
struct DayZoneLedger: Codable, Equatable {
    struct Change: Codable, Equatable {
        /// First day lived in `zone`, "yyyy-MM-dd".
        var fromDay: String
        /// Time zone identifier, e.g. "Asia/Bangkok".
        var zone: String
    }

    var baseZone: String
    /// Sorted by day; neighbours never repeat a zone.
    var changes: [Change] = []

    func zoneID(for day: String) -> String {
        changes.last(where: { $0.fromDay <= day })?.zone ?? baseZone
    }

    /// Records that `day` is being lived in `zone` right now. The zone seen last on a day is the one whose
    /// midnight ends it, so a layover earlier the same day leaves no trace. Returns whether anything changed.
    @discardableResult
    mutating func note(day: String, zone: String) -> Bool {
        let before = changes
        // Anything recorded for this day or later is stale: the clock can only have gone back.
        changes.removeAll { $0.fromDay >= day }
        if zoneID(for: day) != zone {
            changes.append(Change(fromDay: day, zone: zone))
        }
        return changes != before
    }

    /// True when the day has the plain midnight-to-midnight boundaries of `zone`.
    func isRegular(day: String, zone: String) -> Bool {
        guard let previous = Self.shift(day, by: -1) else { return true }
        return zoneID(for: previous) == zone && zoneID(for: day) == zone
    }

    /// When `day` started and ended for the person. `nil` for a string that is not a day.
    func interval(for day: String) -> DateInterval? {
        guard
            let previous = Self.shift(day, by: -1),
            let next = Self.shift(day, by: 1),
            let start = Self.midnight(day, zone: zoneID(for: previous)),
            let end = Self.midnight(next, zone: zoneID(for: day)),
            end > start
        else { return nil }
        return DateInterval(start: start, end: end)
    }

    /// The day a moment belonged to: the one whose boundaries, as the person lived them, hold it.
    func day(containing moment: Date) -> String {
        let home = TimeZone(identifier: baseZone) ?? .current
        guard !changes.isEmpty else { return Self.dayID(for: moment, in: home) }
        // no zone is more than a day away from the base zone's calendar
        let guess = Self.dayID(for: moment, in: home)
        for offset in [0, -1, 1] {
            guard let day = Self.shift(guess, by: offset), let interval = interval(for: day) else { continue }
            if moment >= interval.start && moment < interval.end { return day }
        }
        return guess
    }

    // MARK: - Day strings

    static func dayID(for date: Date, in timeZone: TimeZone) -> String {
        let parts = calendar(timeZone).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func midnight(_ day: String, zone: String) -> Date? {
        guard let timeZone = TimeZone(identifier: zone), let parts = components(day) else { return nil }
        return calendar(timeZone).date(from: parts)
    }

    static func shift(_ day: String, by days: Int) -> String? {
        guard let utc = TimeZone(identifier: "UTC"), let parts = components(day) else { return nil }
        let calendar = calendar(utc)
        guard
            let date = calendar.date(from: parts),
            let moved = calendar.date(byAdding: .day, value: days, to: date)
        else { return nil }
        return dayID(for: moved, in: utc)
    }

    private static func components(_ day: String) -> DateComponents? {
        let parts = day.split(separator: "-").map { Int($0) }
        guard parts.count == 3, let year = parts[0], let month = parts[1], let dayNumber = parts[2] else { return nil }
        return DateComponents(year: year, month: month, day: dayNumber)
    }

    private static func calendar(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

/// The ledger kept on this phone. Local on purpose: it is the phone that travels.
enum DayZoneStore {
    static let key = "dayZoneLedgerV1"
    private static let lock = NSLock()

    /// The ledger with today noted in the phone's current zone. The very first call makes that zone the base
    /// for everything logged before, which is why the first run should happen at home.
    static func current(
        now: Date = Date(),
        timeZone: TimeZone = .current,
        defaults: UserDefaults = .standard
    ) -> DayZoneLedger {
        lock.withLock {
            let stored = load(from: defaults)
            var ledger = stored ?? DayZoneLedger(baseZone: timeZone.identifier)
            let changed = ledger.note(day: DayZoneLedger.dayID(for: now, in: timeZone), zone: timeZone.identifier)
            if stored == nil || changed { save(ledger, to: defaults) }
            return ledger
        }
    }

    static func load(from defaults: UserDefaults = .standard) -> DayZoneLedger? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(DayZoneLedger.self, from: data)
    }

    static func save(_ ledger: DayZoneLedger, to defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(ledger) else { return }
        defaults.set(data, forKey: key)
    }
}
