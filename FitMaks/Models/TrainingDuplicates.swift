import Foundation

/// Catches the same workout logged twice, as happens when one screenshot is uploaded again on another day:
/// the burn matches to the calorie, and the duration (or, without one, the name) matches too.
enum TrainingDuplicateDetector {
    static let windowDays = 14
    static let calorieTolerance: Double = 1

    struct Workout {
        let name: String
        let calories: Double
        let duration: String
        let date: Date
    }

    static func isDuplicate(_ new: Workout, of existing: Workout, calendar: Calendar = .current) -> Bool {
        guard new.calories > 0, existing.calories > 0,
              abs(new.calories - existing.calories) <= calorieTolerance else { return false }

        let newDay = calendar.startOfDay(for: new.date)
        let existingDay = calendar.startOfDay(for: existing.date)
        let days = abs(calendar.dateComponents([.day], from: existingDay, to: newDay).day ?? Int.max)
        guard days <= windowDays else { return false }

        let newDuration = normalized(new.duration)
        let existingDuration = normalized(existing.duration)
        if !newDuration.isEmpty || !existingDuration.isEmpty {
            return newDuration == existingDuration
        }
        return normalized(new.name) == normalized(existing.name)
    }

    static func firstMatch(for new: Workout, among existing: [Workout], calendar: Calendar = .current) -> Workout? {
        existing
            .filter { isDuplicate(new, of: $0, calendar: calendar) }
            .min { abs($0.date.timeIntervalSince(new.date)) < abs($1.date.timeIntervalSince(new.date)) }
    }

    private static func normalized(_ text: String) -> String {
        text.lowercased().filter { !$0.isWhitespace }
    }
}

extension TrainingEntry {
    var duplicateCheckWorkout: TrainingDuplicateDetector.Workout {
        TrainingDuplicateDetector.Workout(name: name, calories: caloriesBurned, duration: duration, date: date)
    }
}

/// A workout that looks like one already logged, waiting for "Add anyway" or "Skip".
struct DuplicateTrainingPrompt: Identifiable {
    let id = UUID()
    let entry: TrainingEntry
    let result: TrainingResult
    let date: Date
    let existing: TrainingDuplicateDetector.Workout
}
