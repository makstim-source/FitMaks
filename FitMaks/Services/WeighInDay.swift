import Foundation

/// The day a weigh-in belongs to.
///
/// A weigh-in keeps its moment (Apple Health has it, and it tells two readings of one morning apart), but its day is
/// the one the person was living then. Read with the phone's current zone instead, an evening weigh-in in Helsinki
/// moves to the next day in Bangkok, and a morning one in Bangkok to the day before after coming home.
/// `DayZoneLedger` knows which zone each day was lived in.
enum WeighInDay {
    /// "yyyy-MM-dd"
    static func id(for moment: Date, ledger: DayZoneLedger = DayZoneStore.current()) -> String {
        ledger.day(containing: moment)
    }

    /// The same weigh-in as a date to show and compare with: its own moment when the phone's calendar puts it on the
    /// right day already, otherwise noon of that day.
    static func date(
        for moment: Date,
        ledger: DayZoneLedger = DayZoneStore.current(),
        calendar: Calendar = .current
    ) -> Date {
        let day = ledger.day(containing: moment)
        if day == DayZoneLedger.dayID(for: moment, in: calendar.timeZone) { return moment }
        return noon(of: day, calendar: calendar) ?? moment
    }

    static func noon(of day: String, calendar: Calendar = .current) -> Date? {
        DayZoneLedger.midnight(day, zone: calendar.timeZone.identifier).flatMap {
            calendar.date(bySettingHour: 12, minute: 0, second: 0, of: $0)
        }
    }

    /// Weigh-ins of the days from `start` to `end`, oldest first, the way the AI analyses read them.
    static func entries(
        of metrics: [BodyMetricEntry],
        from start: Date,
        to end: Date,
        ledger: DayZoneLedger = DayZoneStore.current(),
        calendar: Calendar = .current
    ) -> [(date: String, weight: Double)] {
        let first = DayZoneLedger.dayID(for: start, in: calendar.timeZone)
        let last = DayZoneLedger.dayID(for: end, in: calendar.timeZone)
        return metrics
            .filter { $0.weightKg > 0 }
            .sorted { $0.date < $1.date }
            .map { (date: ledger.day(containing: $0.date), weight: $0.weightKg) }
            .filter { $0.date >= first && $0.date <= last }
    }
}

extension BodyMetricEntry {
    /// for labels: a date the phone's own calendar shows as the day of this weigh-in
    var dayDate: Date { WeighInDay.date(for: date) }
}
