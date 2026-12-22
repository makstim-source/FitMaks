import Foundation

/// The moment a diary entry is stored at.
///
/// A meal or a workout belongs to a calendar day, not to a moment. If it were stored at the moment it was logged,
/// the day would be worked out again from that moment in whatever time zone the phone is in, and a late dinner
/// logged in Helsinki would show up on the next day in Bangkok. So every entry of one day is stored at the same
/// instant, 10:30 UTC of that day. That instant falls on the same calendar day everywhere from Hawaii (00:30)
/// to New Zealand in summer (23:30), so the day read back with the phone's own calendar never moves.
/// The time an entry was really logged is its `createdAt`.
enum EntryDay {
    static let utcHour = 10
    static let utcMinute = 30

    private static let utcCalendar = gregorian(in: TimeZone(secondsFromGMT: 0) ?? .gmt)

    private static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    /// The stored instant for the calendar day `date` falls on in `timeZone`.
    static func stamp(for date: Date, in timeZone: TimeZone = .current) -> Date {
        let local = gregorian(in: timeZone)
        var components = local.dateComponents([.year, .month, .day], from: date)
        components.hour = utcHour
        components.minute = utcMinute
        if let universal = utcCalendar.date(from: components), local.isDate(universal, inSameDayAs: date) {
            return universal
        }
        // further out than UTC−10:30…+13:30 (American Samoa, Kiritimati): local noon keeps the day right at home
        return local.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
    }

    static func isStamp(_ date: Date, in timeZone: TimeZone = .current) -> Bool {
        stamp(for: date, in: timeZone) == date
    }

    /// What an entry stored at the moment it was logged becomes: its day's stamp, with that moment kept as the
    /// logged time when none was recorded. Nil when the entry is already at its day's stamp.
    static func anchored(date: Date, createdAt: Date?, in timeZone: TimeZone = .current) -> (date: Date, createdAt: Date)? {
        let stamp = stamp(for: date, in: timeZone)
        guard stamp != date else { return nil }
        return (stamp, createdAt ?? date)
    }
}
