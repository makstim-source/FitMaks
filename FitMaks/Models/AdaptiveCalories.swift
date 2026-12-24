import Foundation

/// Adaptive calorie target. A formula only guesses what a body spends; the diary and the scale show it.
/// Over the last four weeks: what was logged on fully logged days, and how weight actually moved.
/// Weight that went up means the logged food was above the real spend, by 7700 kcal per kg.
///
///     spend          = average logged intake − (weight change per day × 7700)
///     suggested base = spend − average workout bonus + goal adjustment (−500 cut, −200 recomp, +250 build)
///
/// The workout bonus is taken off because the day target adds it back on training days, so on average
/// base + bonus lands on spend + goal adjustment. The applied base moves at most 200 kcal a week toward the
/// suggestion, so a noisy weigh-in never swings the target.
enum AdaptiveCalories {
    static let windowDays = 28
    static let minWeighIns = 4
    static let minWeighInSpanDays = 10
    static let minLoggedDays = 14
    /// a day counts as fully logged when at least this share of its base target was logged
    static let loggedDayRatio = 0.5
    static let kcalPerKg: Double = 7700
    static let maxWeeklyStep: Double = 200
    /// with no weigh-in for this many days the app reminds to step on the scale
    static let weighInReminderGapDays = 3

    struct DayInput {
        let date: Date
        let intake: Double
        let baseCalories: Double
        let calorieBonus: Double
    }

    struct WeighIn {
        let date: Date
        let kg: Double
    }

    enum Status: Equatable {
        case ready
        case needsWeighIns(have: Int)
        case needsLongerSpan(days: Int)
        case needsLoggedDays(have: Int)
    }

    struct Estimate: Equatable {
        let status: Status
        let weighInDays: Int
        let weighInSpanDays: Int
        let loggedDays: Int
        let averageIntake: Double
        let averageBonus: Double
        let weeklyWeightChangeKg: Double
        let dailySpend: Double
        let suggestedBase: Double

        var isReady: Bool { status == .ready }
    }

    /// `today` is the day the estimate is made on. Food is read from the 28 days before it; weigh-ins from the same
    /// days plus today's, since a morning weigh-in shows what the days before it did.
    static func estimate(
        days: [DayInput],
        weighIns: [WeighIn],
        goal: String,
        gender: String,
        today: Date,
        calendar: Calendar = .current
    ) -> Estimate {
        let todayStart = calendar.startOfDay(for: today)
        let windowStart = calendar.date(byAdding: .day, value: -windowDays, to: todayStart) ?? todayStart
        let weighInEnd = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? today

        let loggedDays = days.filter { day in
            let start = calendar.startOfDay(for: day.date)
            return start >= windowStart && start < todayStart
                && day.intake > 0
                && day.intake >= day.baseCalories * loggedDayRatio
        }

        var weightsByDay: [Date: [Double]] = [:]
        for weighIn in weighIns where weighIn.kg > 0 {
            let start = calendar.startOfDay(for: weighIn.date)
            guard start >= windowStart, start < weighInEnd else { continue }
            weightsByDay[start, default: []].append(weighIn.kg)
        }
        let points: [(x: Double, y: Double)] = weightsByDay
            .map { day, values in
                let offset = Double(calendar.dateComponents([.day], from: windowStart, to: day).day ?? 0)
                return (offset, values.reduce(0, +) / Double(values.count))
            }
            .sorted { $0.x < $1.x }

        let span = Int((points.last?.x ?? 0) - (points.first?.x ?? 0))
        let averageIntake = loggedDays.isEmpty ? 0 : loggedDays.reduce(0) { $0 + $1.intake } / Double(loggedDays.count)
        let averageBonus = loggedDays.isEmpty ? 0 : loggedDays.reduce(0) { $0 + $1.calorieBonus } / Double(loggedDays.count)
        let slopePerDay = slope(points)
        let dailySpend = averageIntake - slopePerDay * kcalPerKg
        let floor = NutritionCalculator.minimumCalories(gender: gender)
        let rawSuggestion = dailySpend - averageBonus + NutritionCalculator.calorieAdjustment(for: goal)
        let suggestedBase = max((rawSuggestion / 10).rounded() * 10, floor)

        let status: Status
        if points.count < minWeighIns {
            status = .needsWeighIns(have: points.count)
        } else if span < minWeighInSpanDays {
            status = .needsLongerSpan(days: span)
        } else if loggedDays.count < minLoggedDays {
            status = .needsLoggedDays(have: loggedDays.count)
        } else {
            status = .ready
        }

        return Estimate(
            status: status,
            weighInDays: points.count,
            weighInSpanDays: span,
            loggedDays: loggedDays.count,
            averageIntake: averageIntake,
            averageBonus: averageBonus,
            weeklyWeightChangeKg: slopePerDay * 7,
            dailySpend: dailySpend,
            suggestedBase: suggestedBase
        )
    }

    /// One weekly step from the current base toward the suggestion.
    static func nextBase(current: Double, suggested: Double) -> Double {
        let step = min(max(suggested - current, -maxWeeklyStep), maxWeeklyStep)
        return ((current + step) / 10).rounded() * 10
    }

    static func weekID(for date: Date) -> String {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = Calendar.current.timeZone
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return String(format: "%04d-W%02d", components.yearForWeekOfYear ?? 0, components.weekOfYear ?? 0)
    }

    /// Least-squares slope of weight against day number, in kg per day.
    static func slope(_ points: [(x: Double, y: Double)]) -> Double {
        guard points.count >= 2 else { return 0 }
        let n = Double(points.count)
        let meanX = points.reduce(0) { $0 + $1.x } / n
        let meanY = points.reduce(0) { $0 + $1.y } / n
        let covariance = points.reduce(0) { $0 + ($1.x - meanX) * ($1.y - meanY) }
        let variance = points.reduce(0) { $0 + ($1.x - meanX) * ($1.x - meanX) }
        guard variance > 0 else { return 0 }
        return covariance / variance
    }
}
