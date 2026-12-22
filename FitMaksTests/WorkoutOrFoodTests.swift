import Foundation
import Testing
@testable import FitMaks

/// 1.6 (27): a photo of dinner never becomes a workout, and a weigh-in typed by hand replaces the day's value.
struct WorkoutOrFoodTests {
    private func food(_ name: String, calories: Double = 520, protein: Double = 35, ingredients: String = "Chicken;150g;250;40;0;8", comment: String = "") -> FoodResult {
        FoodResult(food_name: name, emoji: nil, calories: calories, protein: protein, ingredients_breakdown: ingredients, ai_response_text: comment)
    }

    private func workout(_ json: String) throws -> TrainingResult {
        try JSONDecoder().decode(TrainingResult.self, from: Data(json.utf8))
    }

    @Test func wordsInsideOtherWordsAreNotWorkoutWords() {
        #expect(!AIFallbackLogic.containsWorkoutWord("Crunchy Chicken Wrap"))
        #expect(!AIFallbackLogic.containsWorkoutWord("Sunday Brunch Plate"))
        #expect(!AIFallbackLogic.containsWorkoutWord("Strained Yogurt with Berries"))
        #expect(AIFallbackLogic.containsWorkoutWord("Morning Run"))
        #expect(AIFallbackLogic.containsWorkoutWord("Padel session, 1h 20m"))
        #expect(AIFallbackLogic.containsWorkoutWord("Силовая тренировка"))
    }

    @Test func aRealMealIsNeverSuspectedBecauseOfTheComment() {
        let meal = food("Crunchy Chicken Wrap", comment: "A great meal after training, solid protein for your gym day.")
        #expect(!AIFallbackLogic.looksLikeWorkoutMisclassified(meal))
        #expect(!AIFallbackLogic.shouldRunTrainingFallback(foodResults: [meal], error: nil))
    }

    @Test func anAnswerWithNoFoodInItIsWorthTheWorkoutQuestion() {
        let screenshot = food("Activity Summary", calories: 0, protein: 0, ingredients: "", comment: "This looks like a workout summary.")
        #expect(AIFallbackLogic.looksLikeWorkoutMisclassified(screenshot))
        let typed = food("Padel", calories: 0, protein: 0, ingredients: "")
        #expect(AIFallbackLogic.shouldRunTrainingFallback(foodResults: [typed], error: nil))
        #expect(AIFallbackLogic.shouldRunTrainingFallback(foodResults: nil, error: "The request timed out."))
    }

    @Test func foodIsReplacedOnlyByAConfirmedWorkout() throws {
        let confirmed = try workout(#"{"is_workout": true, "activity_name": "Padel", "calories_burned": 640, "duration": "1h 30m", "ai_summary": "Avg HR 141"}"#)
        let notWorkout = try workout(#"{"is_workout": false, "activity_name": "", "calories_burned": 0, "duration": "", "ai_summary": ""}"#)
        let silent = try workout(#"{"activity_name": "Workout", "calories_burned": 300, "duration": "40 min", "ai_summary": ""}"#)
        let asText = try workout(#"{"is_workout": "false", "calories_burned": 0}"#)

        #expect(AIFallbackLogic.isConfirmedWorkout(confirmed))
        #expect(!AIFallbackLogic.isConfirmedWorkout(notWorkout))
        #expect(!AIFallbackLogic.isConfirmedWorkout(silent))

        // through the workout door only an explicit "this is food" sends the input to the food analysis
        #expect(AIFallbackLogic.isFoodNotWorkout(notWorkout))
        #expect(AIFallbackLogic.isFoodNotWorkout(asText))
        #expect(!AIFallbackLogic.isFoodNotWorkout(confirmed))
        #expect(!AIFallbackLogic.isFoodNotWorkout(silent))
    }

    @Test func aWeighInTypedByHandAlwaysReplacesTheDaysValue() {
        // corrected upward: 80.1 was a typo for 81.0
        #expect(BodyMetricDailyBest.newInputReplaces(existingSource: "Manual", candidateSource: "Manual", lowerOrRicher: false))
        #expect(BodyMetricDailyBest.newInputReplaces(existingSource: "Apple Health", candidateSource: "Manual", lowerOrRicher: false))
        #expect(BodyMetricDailyBest.newInputReplaces(existingSource: "Apple Health", candidateSource: "AI scan", lowerOrRicher: false))
    }

    @Test func healthNeverOverridesWhatWasTypedAndKeepsItsOwnLowest() {
        #expect(!BodyMetricDailyBest.newInputReplaces(existingSource: "Manual", candidateSource: "Apple Health", lowerOrRicher: true))
        #expect(BodyMetricDailyBest.newInputReplaces(existingSource: "Apple Health", candidateSource: "Apple Health", lowerOrRicher: true))
        #expect(!BodyMetricDailyBest.newInputReplaces(existingSource: "Apple Health", candidateSource: "Apple Health", lowerOrRicher: false))

        let typed = BodyMetricEntry(weightKg: 81.0, source: "Manual")
        let fromHealth = BodyMetricEntry(weightKg: 80.4, source: "Apple Health")
        #expect(BodyMetricDailyBest.shouldReplace(existing: fromHealth, candidate: typed))
        #expect(!BodyMetricDailyBest.shouldReplace(existing: typed, candidate: fromHealth))
        #expect(BodyMetricDailyBest.keepsStored(typed, over: fromHealth))
        #expect(!BodyMetricDailyBest.keepsStored(fromHealth, over: typed))
    }
}
