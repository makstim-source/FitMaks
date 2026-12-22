import Foundation
import Testing
@testable import FitMaks

/// Steps of a past day must be counted over the boundaries that day had where it was lived.
struct DayZoneLedgerTests {
    private let helsinki = "Europe/Helsinki"
    private let bangkok = "Asia/Bangkok"
    private let doha = "Asia/Qatar"

    private func moment(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    private func hours(_ interval: DateInterval?) -> Double {
        (interval?.duration ?? 0) / 3600
    }

    @Test func aDayAtHomeIsThePlainLocalDay() {
        let ledger = DayZoneLedger(baseZone: helsinki)

        #expect(ledger.isRegular(day: "2026-12-20", zone: helsinki))
        // Helsinki is UTC+2 in winter
        #expect(ledger.interval(for: "2026-12-20") == DateInterval(
            start: moment("2026-12-19T22:00:00Z"), end: moment("2026-12-20T22:00:00Z")
        ))
        // clocks go forward on 28 March 2027 and back on 31 October 2027
        #expect(hours(ledger.interval(for: "2027-03-28")) == 23)
        #expect(hours(ledger.interval(for: "2027-10-31")) == 25)
    }

    @Test func flyingEastKeepsEveryDayBeforeTheTripAsItWas() {
        var ledger = DayZoneLedger(baseZone: helsinki)
        let before = ledger.interval(for: "2027-01-11")
        let lastDayAtHome = ledger.interval(for: "2027-01-12")

        let changed = ledger.note(day: "2027-01-13", zone: bangkok)
        #expect(changed)

        #expect(ledger.interval(for: "2027-01-11") == before)
        #expect(ledger.interval(for: "2027-01-12") == lastDayAtHome)
        // the evening of the 12th in Helsinki (19:00-24:00) is after midnight in Bangkok, yet stays on the 12th
        let evening = moment("2027-01-12T20:30:00Z")   // 22:30 in Helsinki, 03:30 on the 13th in Bangkok
        #expect(ledger.interval(for: "2027-01-12")?.contains(evening) == true)

        // the first day away starts when the last day at home ended and ends at Bangkok midnight: 19 hours
        #expect(ledger.interval(for: "2027-01-13") == DateInterval(
            start: moment("2027-01-12T22:00:00Z"), end: moment("2027-01-13T17:00:00Z")
        ))
        #expect(hours(ledger.interval(for: "2027-01-14")) == 24)
        #expect(ledger.isRegular(day: "2027-01-14", zone: bangkok))
        #expect(!ledger.isRegular(day: "2027-01-13", zone: bangkok))
        #expect(!ledger.isRegular(day: "2027-01-10", zone: bangkok))
    }

    @Test func flyingBackWestMakesOneLongDay() {
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-13", zone: bangkok)
        ledger.note(day: "2027-02-10", zone: helsinki)

        #expect(hours(ledger.interval(for: "2027-02-09")) == 24)
        #expect(hours(ledger.interval(for: "2027-02-10")) == 29)
        #expect(hours(ledger.interval(for: "2027-02-11")) == 24)
        #expect(ledger.isRegular(day: "2027-02-11", zone: helsinki))
        // the days in Thailand keep Bangkok boundaries after coming home
        #expect(ledger.interval(for: "2027-01-20") == DateInterval(
            start: moment("2027-01-19T17:00:00Z"), end: moment("2027-01-20T17:00:00Z")
        ))
        #expect(!ledger.isRegular(day: "2027-01-20", zone: helsinki))
    }

    @Test func daysNeverOverlapAndNeverLeaveAGap() {
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-12", zone: doha)
        ledger.note(day: "2027-01-13", zone: bangkok)
        ledger.note(day: "2027-02-10", zone: helsinki)

        var day = "2027-01-08"
        var total = 0.0
        while day < "2027-02-14" {
            let next = DayZoneLedger.shift(day, by: 1)!
            #expect(ledger.interval(for: day)?.end == ledger.interval(for: next)?.start)
            total += hours(ledger.interval(for: day))
            day = next
        }
        // 37 days, all in winter time at home at both ends
        #expect(total == 37 * 24)
    }

    @Test func theZoneSeenLastOnADayWins() {
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-13", zone: doha)       // layover
        ledger.note(day: "2027-01-13", zone: bangkok)    // landed the same day

        #expect(ledger.changes == [.init(fromDay: "2027-01-13", zone: bangkok)])
        // seeing the same day in the same zone again changes nothing
        let sameDayAgain = ledger.note(day: "2027-01-13", zone: bangkok)
        let laterDay = ledger.note(day: "2027-01-15", zone: bangkok)
        #expect(!sameDayAgain)
        #expect(!laterDay)
        #expect(ledger.changes.count == 1)
    }

    @Test func goingBackToTheOldZoneTheSameDayLeavesNoTrace() {
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-13", zone: bangkok)
        ledger.note(day: "2027-01-13", zone: helsinki)

        #expect(ledger.changes.isEmpty)
        #expect(ledger.isRegular(day: "2027-01-13", zone: helsinki))
    }

    @Test func aClockSetBackDropsWhatWasRecordedLater() {
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-13", zone: bangkok)
        ledger.note(day: "2027-01-10", zone: helsinki)

        #expect(ledger.changes.isEmpty)
    }

    @Test func aStringThatIsNotADayHasNoInterval() {
        let ledger = DayZoneLedger(baseZone: helsinki)
        #expect(ledger.interval(for: "") == nil)
        #expect(ledger.interval(for: "yesterday") == nil)
        #expect(DayZoneLedger(baseZone: "Nowhere/Nothing").interval(for: "2027-01-13") == nil)
    }

    @Test func theStoreRemembersWhereTheFirstRunWas() throws {
        let suite = "DayZoneLedgerTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let home = try #require(TimeZone(identifier: helsinki))
        let away = try #require(TimeZone(identifier: bangkok))

        let first = DayZoneStore.current(now: moment("2027-01-10T09:00:00Z"), timeZone: home, defaults: defaults)
        #expect(first == DayZoneLedger(baseZone: helsinki))
        #expect(DayZoneStore.load(from: defaults) == first)

        // 02:00 on the 13th in Bangkok
        let landed = DayZoneStore.current(now: moment("2027-01-12T19:00:00Z"), timeZone: away, defaults: defaults)
        #expect(landed.changes == [.init(fromDay: "2027-01-13", zone: bangkok)])
        #expect(DayZoneStore.load(from: defaults) == landed)
    }

    @Test func stepBoundariesAreUnchangedAtHomeAndFollowTheLedgerAway() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: bangkok))
        var ledger = DayZoneLedger(baseZone: helsinki)
        ledger.note(day: "2027-01-13", zone: bangkok)

        // an ordinary day in Thailand: the plain local day
        let inThailand = moment("2027-01-20T05:00:00Z")
        #expect(HealthKitManager.dayInterval(for: inThailand, ledger: ledger, calendar: calendar) == DateInterval(
            start: moment("2027-01-19T17:00:00Z"), end: moment("2027-01-20T17:00:00Z")
        ))
        // a day before the trip, looked at from Thailand: still cut by Helsinki midnight
        let atHome = moment("2027-01-05T05:00:00Z")
        #expect(HealthKitManager.dayInterval(for: atHome, ledger: ledger, calendar: calendar) == DateInterval(
            start: moment("2027-01-04T22:00:00Z"), end: moment("2027-01-05T22:00:00Z")
        ))

        let days = ["2027-01-05", "2027-01-12", "2027-01-13", "2027-01-14", "2027-01-20"]
        let travel = HealthKitManager.travelDays(in: days, ledger: ledger, zone: bangkok).map(\.day)
        #expect(travel == ["2027-01-05", "2027-01-12", "2027-01-13"])
        // someone who never left gets no extra work at all
        #expect(HealthKitManager.travelDays(in: days, ledger: DayZoneLedger(baseZone: helsinki), zone: helsinki).isEmpty)
    }
}
