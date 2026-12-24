import Foundation

enum NutritionCalculator {
    static func recommendedCalories(
        gender: String,
        age: Int,
        weight: Double,
        height: Double,
        activityLevel: String,
        goal: String
    ) -> Double {
        let raw = maintenanceCalories(
            gender: gender,
            age: age,
            weight: weight,
            height: height,
            activityLevel: activityLevel
        ) + calorieAdjustment(for: goal)
        return max(raw, minimumCalories(gender: gender))
    }

    /// No target the app works out goes below this, whatever the goal takes off.
    static func minimumCalories(gender: String) -> Double {
        gender == "Female" ? 1200 : 1500
    }

    static func maintenanceCalories(
        gender: String,
        age: Int,
        weight: Double,
        height: Double,
        activityLevel: String
    ) -> Double {
        bmr(gender: gender, age: age, weight: weight, height: height) * activityMultiplier(for: activityLevel)
    }

    static func bmr(gender: String, age: Int, weight: Double, height: Double) -> Double {
        (10.0 * weight) + (6.25 * height) - (5.0 * Double(age)) + (gender == "Male" ? 5.0 : -161.0)
    }

    static func activityMultiplier(for activityLevel: String) -> Double {
        switch activityLevel {
        case "Light":
            return 1.35
        case "Moderate":
            return 1.5
        case "Active":
            return 1.6
        default:
            return 1.2
        }
    }

    static func calorieAdjustment(for goal: String) -> Double {
        switch goal {
        case "Lose Weight":
            return -500
        case "Recomp":
            return -200
        case "Build Muscle":
            return 250
        default:
            return 0
        }
    }

    /// Carbs and fat for a calorie and protein target. By default whatever protein leaves is split 55% carbs / 45% fat
    /// by calories. With a fixed fat ("fat") or carb ("carbs") amount from custom goals, that macro stays put and the
    /// other one takes the rest, workout bonus calories included.
    static func macroTargets(
        calories: Double,
        protein: Double,
        restriction: String = "none",
        customFat: Double = 0,
        customCarbs: Double = 0
    ) -> (carbs: Double, fat: Double) {
        let remaining = max(calories - protein * 4, 0)
        switch restriction {
        case "fat" where customFat > 0:
            let fat = min(customFat, remaining / 9)
            return ((remaining - fat * 9) / 4, fat)
        case "carbs" where customCarbs > 0:
            let carbs = min(customCarbs, remaining / 4)
            return (carbs, (remaining - carbs * 4) / 9)
        default:
            return (remaining * 0.55 / 4, remaining * 0.45 / 9)
        }
    }

    static func recommendedProtein(weight: Double, goal: String) -> Double {
        weight * proteinMultiplier(for: goal)
    }

    static func proteinMultiplier(for goal: String) -> Double {
        switch goal {
        case "Lose Weight":
            return 2.0
        case "Recomp":
            return 2.2
        case "Build Muscle":
            return 2.2
        default:
            return 1.8
        }
    }

    static func proteinDetail(for goal: String) -> String {
        "\(String(format: "%.1f", proteinMultiplier(for: goal)))g/kg · \(proteinReason(for: goal))"
    }

    private static func proteinReason(for goal: String) -> String {
        switch goal {
        case "Lose Weight":
            return "higher to protect muscle in a deficit"
        case "Recomp":
            return "high protein for muscle gain while leaning out"
        case "Build Muscle":
            return "aggressive growth target"
        default:
            return "steady target for maintenance"
        }
    }
}
