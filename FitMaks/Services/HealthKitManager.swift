import Foundation
import HealthKit

struct HealthBodyMetricSnapshot {
    let date: Date
    let weightKg: Double
    let bodyFatPercent: Double?
    let musclePercent: Double?
}

private struct HealthQuantitySnapshot {
    let date: Date
    let value: Double
}

/// Per-day step sums filled in from several Health queries at once.
private final class StepSums: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Double]

    init(_ values: [String: Double]) { self.values = values }

    func set(_ steps: Double, for day: String) {
        lock.withLock { values[day] = steps }
    }

    var all: [String: Double] {
        lock.withLock { values }
    }
}

final class HealthKitManager {
    static let shared = HealthKitManager()

    private let healthStore = HKHealthStore()
    private let authLock = NSLock()
    private var _authorizationRequested = false
    private var authorizationRequested: Bool {
        get { authLock.withLock { _authorizationRequested } }
        set { authLock.withLock { _authorizationRequested = newValue } }
    }

    private var stepCountType: HKQuantityType? {
        HKQuantityType.quantityType(forIdentifier: .stepCount)
    }

    private var bodyMassType: HKQuantityType? {
        HKQuantityType.quantityType(forIdentifier: .bodyMass)
    }

    private var bodyFatType: HKQuantityType? {
        HKQuantityType.quantityType(forIdentifier: .bodyFatPercentage)
    }

    private var leanBodyMassType: HKQuantityType? {
        HKQuantityType.quantityType(forIdentifier: .leanBodyMass)
    }

    private var defaultReadTypes: Set<HKObjectType> {
        [stepCountType, bodyMassType, bodyFatType, leanBodyMassType].compactMap { $0 }.reduce(into: Set<HKObjectType>()) { result, type in
            result.insert(type)
        }
    }

    private init() {}

    func fetchSteps(for date: Date, completion: @escaping (Double) -> Void) {
        guard
            HKHealthStore.isHealthDataAvailable(),
            let stepType = stepCountType
        else {
            completion(0)
            return
        }

        ensureAuthorization { success in
            guard success else {
                DispatchQueue.main.async { completion(0) }
                return
            }

            let interval = Self.dayInterval(for: date, ledger: DayZoneStore.current())
            let predicate = HKQuery.predicateForSamples(
                withStart: interval.start,
                end: interval.end,
                options: .strictStartDate
            )

            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, _ in
                let steps = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                DispatchQueue.main.async { completion(steps) }
            }

            self.healthStore.execute(query)
        }
    }

    func fetchWeeklySteps(completion: @escaping ([String: Double]) -> Void) {
        guard
            HKHealthStore.isHealthDataAvailable(),
            let stepType = stepCountType
        else {
            completion([:])
            return
        }

        ensureAuthorization { success in
            guard success else {
                DispatchQueue.main.async { completion([:]) }
                return
            }

            let calendar = Calendar.current
            let end = calendar.startOfDay(for: Date()).addingTimeInterval(86400)
            let start = calendar.date(byAdding: .day, value: -30, to: end) ?? end
            let predicate = HKQuery.predicateForSamples(
                withStart: start,
                end: end,
                options: .strictStartDate
            )

            let query = HKStatisticsCollectionQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: start,
                intervalComponents: DateComponents(day: 1)
            )

            query.initialResultsHandler = { _, results, _ in
                var stepsByDay: [String: Double] = [:]

                results?.enumerateStatistics(from: start, to: end) { stat, _ in
                    stepsByDay[DateFormatter.yyyyMMdd.string(from: stat.startDate)] =
                        stat.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                }

                self.correctingTravelDays(stepsByDay, stepType: stepType, completion: completion)
            }

            self.healthStore.execute(query)
        }
    }

    func fetchSteps(from startDate: Date, to endDate: Date, completion: @escaping ([String: Double]) -> Void) {
        guard
            HKHealthStore.isHealthDataAvailable(),
            let stepType = stepCountType
        else {
            completion([:])
            return
        }

        ensureAuthorization { success in
            guard success else {
                DispatchQueue.main.async { completion([:]) }
                return
            }

            let calendar = Calendar.current
            let start = calendar.startOfDay(for: startDate)
            let endStart = calendar.startOfDay(for: endDate)
            let end = calendar.date(byAdding: .day, value: 1, to: endStart) ?? endStart
            let predicate = HKQuery.predicateForSamples(
                withStart: start,
                end: end,
                options: .strictStartDate
            )

            let query = HKStatisticsCollectionQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: start,
                intervalComponents: DateComponents(day: 1)
            )

            query.initialResultsHandler = { _, results, _ in
                var stepsByDay: [String: Double] = [:]

                results?.enumerateStatistics(from: start, to: end) { stat, _ in
                    stepsByDay[DateFormatter.yyyyMMdd.string(from: stat.startDate)] =
                        stat.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                }

                self.correctingTravelDays(stepsByDay, stepType: stepType, completion: completion)
            }

            self.healthStore.execute(query)
        }
    }

    /// The moments a day starts and ends for step counting. At home it is the plain local day; a day lived in
    /// another time zone, or on the way between two, keeps the boundaries it had then (see `DayZoneLedger`).
    static func dayInterval(for date: Date, ledger: DayZoneLedger, calendar: Calendar = .current) -> DateInterval {
        let start = calendar.startOfDay(for: date)
        let plain = DateInterval(start: start, end: calendar.date(byAdding: .day, value: 1, to: start) ?? start)
        let day = DayZoneLedger.dayID(for: date, in: calendar.timeZone)
        guard !ledger.isRegular(day: day, zone: calendar.timeZone.identifier) else { return plain }
        return ledger.interval(for: day) ?? plain
    }

    /// The days of a per-day result that were not plain local days, with the boundaries they really had.
    static func travelDays(
        in days: [String],
        ledger: DayZoneLedger,
        zone: String = TimeZone.current.identifier
    ) -> [(day: String, interval: DateInterval)] {
        days.compactMap { day in
            guard !ledger.isRegular(day: day, zone: zone), let interval = ledger.interval(for: day) else { return nil }
            return (day, interval)
        }
    }

    /// Per-day sums come back cut by the phone's current midnight. Days lived elsewhere are summed again over
    /// their own boundaries; at home there are none, and the result goes out as it came.
    private func correctingTravelDays(
        _ stepsByDay: [String: Double],
        stepType: HKQuantityType,
        completion: @escaping ([String: Double]) -> Void
    ) {
        let travelDays = Self.travelDays(in: Array(stepsByDay.keys), ledger: DayZoneStore.current())
        guard !travelDays.isEmpty else {
            DispatchQueue.main.async { completion(stepsByDay) }
            return
        }

        let group = DispatchGroup()
        let corrected = StepSums(stepsByDay)

        for travelDay in travelDays {
            group.enter()
            let predicate = HKQuery.predicateForSamples(
                withStart: travelDay.interval.start,
                end: travelDay.interval.end,
                options: .strictStartDate
            )
            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                // A day without samples is a real zero; any other failure keeps the sum that came with the batch.
                let hasNoSamples = (error as? HKError)?.code == .errorNoData
                if error == nil || hasNoSamples {
                    let steps = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                    corrected.set(steps, for: travelDay.day)
                }
                group.leave()
            }
            healthStore.execute(query)
        }

        group.notify(queue: .main) {
            completion(corrected.all)
        }
    }

    func fetchLatestBodyMetrics(completion: @escaping (HealthBodyMetricSnapshot?) -> Void) {
        let calendar = Calendar.current
        let end = Date()
        let start = calendar.date(byAdding: .year, value: -1, to: end) ?? end

        fetchBodyMetrics(from: start, to: end) { snapshots in
            completion(snapshots.last)
        }
    }

    func fetchBodyMetrics(from startDate: Date, to endDate: Date, completion: @escaping ([HealthBodyMetricSnapshot]) -> Void) {
        guard
            HKHealthStore.isHealthDataAvailable(),
            let bodyMassType = bodyMassType
        else {
            completion([])
            return
        }

        ensureAuthorization { success in
            guard success else {
                DispatchQueue.main.async { completion([]) }
                return
            }

            let bodyFatType = self.bodyFatType
            let leanBodyMassType = self.leanBodyMassType
            let ledger = DayZoneStore.current()
            let group = DispatchGroup()
            var weightSamples: [HealthQuantitySnapshot] = []
            var bodyFatByDay: [String: HealthQuantitySnapshot] = [:]
            var leanMassByDay: [String: HealthQuantitySnapshot] = [:]

            group.enter()
            self.fetchQuantitySamples(for: bodyMassType, unit: .gramUnit(with: .kilo), from: startDate, to: endDate) { samples in
                weightSamples = samples
                group.leave()
            }

            if let bodyFatType {
                group.enter()
                self.fetchQuantitySamples(for: bodyFatType, unit: .percent(), from: startDate, to: endDate) { samples in
                    bodyFatByDay = self.latestSamplesByDay(samples, ledger: ledger)
                    group.leave()
                }
            }

            if let leanBodyMassType {
                group.enter()
                self.fetchQuantitySamples(for: leanBodyMassType, unit: .gramUnit(with: .kilo), from: startDate, to: endDate) { samples in
                    leanMassByDay = self.latestSamplesByDay(samples, ledger: ledger)
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                let latestWeightByDay = self.latestSamplesByDay(weightSamples, ledger: ledger)
                let snapshots = latestWeightByDay.values
                    .sorted { $0.date < $1.date }
                    .map { weightSample in
                        let dayID = ledger.day(containing: weightSample.date)
                        let bodyFatPercent = bodyFatByDay[dayID].map { $0.value * 100 }
                        let musclePercent = leanMassByDay[dayID].flatMap { leanSample -> Double? in
                            guard weightSample.value > 0 else {
                                return nil
                            }

                            return (leanSample.value / weightSample.value) * 100
                        }

                        return HealthBodyMetricSnapshot(
                            date: weightSample.date,
                            weightKg: weightSample.value,
                            bodyFatPercent: bodyFatPercent,
                            musclePercent: musclePercent
                        )
                    }

                completion(snapshots)
            }
        }
    }

    private func ensureAuthorization(completion: @escaping (Bool) -> Void) {
        if authorizationRequested {
            completion(true)
            return
        }

        let readTypes = defaultReadTypes
        guard HKHealthStore.isHealthDataAvailable(), !readTypes.isEmpty else {
            completion(false)
            return
        }

        healthStore.requestAuthorization(toShare: nil, read: readTypes) { [weak self] success, _ in
            if success { self?.authorizationRequested = true }
            completion(success)
        }
    }

    private func fetchLatestQuantity(
        for type: HKQuantityType,
        unit: HKUnit,
        completion: @escaping ((date: Date, value: Double)?) -> Void
    ) {
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let query = HKSampleQuery(
            sampleType: type,
            predicate: nil,
            limit: 1,
            sortDescriptors: [sort]
        ) { _, samples, _ in
            guard let sample = samples?.first as? HKQuantitySample else {
                DispatchQueue.main.async {
                    completion(nil)
                }
                return
            }

            let value = sample.quantity.doubleValue(for: unit)
            DispatchQueue.main.async {
                completion((sample.endDate, value))
            }
        }

        healthStore.execute(query)
    }

    private func fetchQuantitySamples(
        for type: HKQuantityType,
        unit: HKUnit,
        from startDate: Date,
        to endDate: Date,
        completion: @escaping ([HealthQuantitySnapshot]) -> Void
    ) {
        let predicate = HKQuery.predicateForSamples(
            withStart: startDate,
            end: endDate,
            options: .strictStartDate
        )
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: true)
        let query = HKSampleQuery(
            sampleType: type,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [sort]
        ) { _, samples, _ in
            let snapshots = (samples as? [HKQuantitySample])?.map {
                HealthQuantitySnapshot(date: $0.endDate, value: $0.quantity.doubleValue(for: unit))
            } ?? []

            DispatchQueue.main.async {
                completion(snapshots)
            }
        }

        healthStore.execute(query)
    }

    private func latestSamplesByDay(
        _ samples: [HealthQuantitySnapshot],
        ledger: DayZoneLedger
    ) -> [String: HealthQuantitySnapshot] {
        samples.reduce(into: [:]) { result, sample in
            let dayID = ledger.day(containing: sample.date)

            if let existing = result[dayID], existing.date > sample.date {
                return
            }

            result[dayID] = sample
        }
    }
}
