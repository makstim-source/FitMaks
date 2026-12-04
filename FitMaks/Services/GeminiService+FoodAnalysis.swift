import Foundation
import UIKit

// MARK: - Food Schema

/// Response schemas for food answers. Gemini must return exactly this shape, so the app
/// no longer depends on the model following a JSON example in the prompt.
enum FoodSchema {
    static let fridgeCategories = ["proteins", "healthy_carbs", "fruit_veg", "dairy", "drinks", "snacks", "sauces_extras", "other"]
    static let mealCategories = ["main_dish", "sides", "salads_starters", "breakfast", "desserts", "snacks", "other"]

    static var ingredient: [String: Any] {
        let fields = ["name", "grams", "kcal", "protein", "carbs", "fat"]
        return [
            "type": "OBJECT",
            "properties": [
                "name": ["type": "STRING"],
                "grams": ["type": "NUMBER"],
                "kcal": ["type": "NUMBER"],
                "protein": ["type": "NUMBER"],
                "carbs": ["type": "NUMBER"],
                "fat": ["type": "NUMBER"]
            ],
            "required": fields,
            "propertyOrdering": fields
        ]
    }

    static func food(withPhotoNumber: Bool) -> [String: Any] {
        var properties: [String: Any] = [
            "food_name": ["type": "STRING"],
            "emoji": ["type": "STRING"],
            "ingredients": ["type": "ARRAY", "items": ingredient],
            "fridge_category": ["type": "STRING", "enum": fridgeCategories],
            "meal_category": ["type": "STRING", "enum": mealCategories],
            "ai_response_text": ["type": "STRING"]
        ]
        var order = ["food_name", "emoji", "ingredients", "fridge_category", "meal_category", "ai_response_text"]
        if withPhotoNumber {
            properties["source_photo_number"] = ["type": "INTEGER"]
            order.insert("source_photo_number", at: 2)
        }
        return [
            "type": "OBJECT",
            "properties": properties,
            "required": order,
            "propertyOrdering": order
        ]
    }

    static var single: [String: Any] { food(withPhotoNumber: false) }

    static var items: [String: Any] {
        [
            "type": "OBJECT",
            "properties": ["items": ["type": "ARRAY", "items": food(withPhotoNumber: true)]],
            "required": ["items"]
        ]
    }
}

// MARK: - Food Prompts

extension GeminiService {
    /// The language of the person's phone, in English ("Russian", "Finnish"), for answers to photos.
    static var answerLanguageName: String {
        let code = Locale.preferredLanguages.first
            .flatMap { Locale(identifier: $0).language.languageCode?.identifier } ?? "en"
        return Locale(identifier: "en_US").localizedString(forLanguageCode: code) ?? "English"
    }

    /// How to estimate a plate. Chosen on the Nutrition5k bench: it lists fats and sauces
    /// separately and anchors portion sizes on plate, bowl, fork and hand sizes.
    var portionEstimationSteps: String {
        """
        Work in this order:
        1. Identify every distinct edible component that is visible: proteins, starches, vegetables, fruit, sauces, dressings, cooking oil or butter, toppings, drinks. List oil, butter, dressing and sauce as their own rows whenever they are visible or clearly used (glossy surface, fried food, dressed salad): they are the calories most often missed.
        2. Estimate the served weight of each component in grams. Use scale cues: a dinner plate is about 26-27 cm across, a side plate about 20 cm, a cereal bowl about 15 cm, a fork about 19 cm, a hand about 18 cm long. Judge both the area a food covers and its height.
        3. For each component use standard nutrition values per 100 g of the cooked or served form (USDA-style) and compute kcal, protein, carbs and fat for its weight.
        4. Never list a whole dish together with its own ingredients.

        If a packaged product or a nutrition label is visible, use the label values for the visible amount. If you can identify a packaged product but cannot read its nutrition values, search for its official nutrition data online.
        When unsure between two portion sizes, pick the more likely one; do not lean low or high on purpose.
        """
    }

    func namingRules(language: String) -> String {
        """
        food_name: 2-4 words, generic and appetizing, never a brand (good: "Grilled Salmon Bowl"; bad: "Risella Basmati Rice"). Ingredient names are generic too ("Chicken breast", not a brand).
        Write food_name, ingredient names and ai_response_text in \(language).
        """
    }

    func singlePhotoPrompt(language: String) -> String {
        """
        You estimate nutrition for a food diary from a photo. Accuracy of the calorie total matters most.

        \(portionEstimationSteps)

        \(namingRules(language: language))
        ai_response_text: one short friendly sentence about the meal, with no numbers.

        \(categoryPromptBlock)
        """
    }

    func multiPhotoPrompt(language: String) -> String {
        """
        You estimate nutrition for a food diary from photos. Accuracy of the calorie totals matters most.

        The upload may contain:
        - One dish or product photographed from several angles.
        - Several different dishes or products.
        - A product photo plus a nutrition label photo of the same product.

        GROUPING RULES:
        - Return one item per distinct edible dish or product.
        - If two or more photos show the same physical item, merge them into ONE item.
        - If one photo is a nutrition label of another visible product, use the label data for that same item.
        - Do not split a single dish into separate items: its components go into its ingredients.
        - For every item set source_photo_number to the 1-based number of the photo that best shows it (the front of a product, not its label).

        For each item:
        \(portionEstimationSteps)

        \(namingRules(language: language))
        ai_response_text: one short friendly sentence about the item, with no numbers.

        \(categoryPromptBlock)
        """
    }

    func textPrompt(_ text: String) -> String {
        """
        You estimate nutrition for a food diary. The user ate: '\(text)'.
        If the user gives no portion size, use a realistic standard serving, not an extreme.
        Break the food into its real components with their weights in grams, including cooking oil, butter, sauces and dressings when the dish normally has them. Never list a whole dish together with its own ingredients.
        For each component use standard nutrition values per 100 g of the cooked or served form (USDA-style) and compute kcal, protein, carbs and fat for its weight.
        If the user names a specific brand or product, search for its official nutrition data online, but use a generic dish name.
        food_name: 2-4 words, generic and appetizing, never a brand.
        LANGUAGE RULE: Detect the language the user wrote in. Write food_name, ingredient names and ai_response_text in that same language.
        ai_response_text: one short friendly sentence about the meal, with no numbers.

        \(categoryPromptBlock)
        """
    }

    func refinePrompt(currentData: FoodResult, command: String, userName: String?) -> String {
        let nameInstruction = userName.map { "The user's name is \($0). Address them by first name in ai_response_text." } ?? ""
        return """
        ACT AS NUTRITIONIST. \(nameInstruction)
        CURRENT DATA: \(currentData.food_name), \(currentData.calories) kcal, \(currentData.protein) g protein, \(currentData.carbs) g carbs, \(currentData.fat) g fat.
        CURRENT INGREDIENTS (Item;Weight;Kcal;Protein;Carbs;Fat):
        \(currentData.ingredients_breakdown)
        USER COMMAND: "\(command)".

        Return the updated food: apply the user command to the ingredient list (change, add or remove rows, and recompute each changed row's kcal, protein, carbs and fat for its weight). Keep rows the command does not touch exactly as they are.
        If the user only asks a question, keep every ingredient unchanged and answer in ai_response_text.
        Explain the changes or answer the question in ai_response_text. If you mention totals there, they must equal the sum of the ingredient rows.
        If you need accurate nutrition data for a product, search the internet.
        LANGUAGE RULE: Detect the language of USER COMMAND. Write food_name, ingredient names and ai_response_text in that same language.

        \(categoryPromptBlock)
        """
    }
}

// MARK: - Food Analysis

extension GeminiService {
    func analyzeImages(images: [UIImage], ignoreCache: Bool = false, completion: @escaping (FoodResult?, String?) -> Void) {
        let cacheKey = foodImageCacheKey(images: images)

        if !ignoreCache, let cacheKey, let cached = cachedFoodImageEstimate(for: cacheKey) {
            completion(cached, nil)
            return
        }

        let prompt = singlePhotoPrompt(language: Self.answerLanguageName)
        sendToGemini(images: images, prompt: prompt, responseType: StructuredFood.self, options: .food(schema: FoodSchema.single)) { [weak self] result, error in
            let stabilized = result.map { self?.stabilizedFoodResult($0.foodResult) ?? $0.foodResult }

            if let cacheKey, let stabilized {
                self?.cacheFoodImageEstimate(stabilized, for: cacheKey)
            }

            completion(stabilized, error)
        }
    }

    func analyzeText(text: String, completion: @escaping (FoodResult?, String?) -> Void) {
        let cacheKey = normalizedFoodTextCacheKey(text)

        if let cached = cachedFoodTextEstimate(for: cacheKey) {
            completion(cached, nil)
            return
        }

        sendToGemini(images: [], prompt: textPrompt(text), responseType: StructuredFood.self, options: .food(schema: FoodSchema.single)) { [weak self] result, error in
            let stabilized = result.map { self?.stabilizedFoodResult($0.foodResult) ?? $0.foodResult }

            if let stabilized {
                self?.cacheFoodTextEstimate(stabilized, for: cacheKey)
            }

            completion(stabilized, error)
        }
    }

    func analyzeFoodItems(images: [UIImage], ignoreCache: Bool = false, completion: @escaping ([FoodResult]?, String?) -> Void) {
        let cacheKey = foodImageCacheKey(images: images)

        if !ignoreCache, let cacheKey, let cached = cachedFoodImageItems(for: cacheKey) {
            completion(cached, nil)
            return
        }

        let prompt = multiPhotoPrompt(language: Self.answerLanguageName)
        sendToGemini(images: images, prompt: prompt, responseType: StructuredFoodItems.self, options: .food(schema: FoodSchema.items)) { [weak self] result, error in
            let stabilized = result?.items.map { self?.stabilizedFoodResult($0.foodResult) ?? $0.foodResult }

            if let cacheKey, let stabilized {
                self?.cacheFoodImageItems(stabilized, for: cacheKey)
            }

            completion(stabilized, error)
        }
    }

    func refineAnalysis(image: UIImage?, currentData: FoodResult, userComment: String, userName: String? = nil, completion: @escaping (FoodResult?, String?) -> Void) {
        refineAnalysis(images: image.map { [$0] } ?? [], currentData: currentData, userComment: userComment, userName: userName, completion: completion)
    }

    func refineAnalysis(images: [UIImage], currentData: FoodResult, userComment: String, userName: String? = nil, completion: @escaping (FoodResult?, String?) -> Void) {
        let comment = userComment.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveCommand = comment.isEmpty && !images.isEmpty
            ? "Read the attached nutrition label / package and update the data with exact values from it."
            : comment

        let prompt = refinePrompt(currentData: currentData, command: effectiveCommand, userName: userName)
        sendToGemini(images: images, prompt: prompt, responseType: StructuredFood.self, options: .food(schema: FoodSchema.single)) { [weak self] result, error in
            if let result {
                completion(self?.stabilizedFoodResult(result.foodResult) ?? result.foodResult, nil)
            } else {
                let responseText: String
                if let error, error.hasPrefix("AI_TEXT:") {
                    let text = String(error.dropFirst("AI_TEXT:".count))
                    responseText = text.isEmpty ? "I couldn't process that. Try rephrasing." : text
                } else {
                    responseText = "I couldn't process that request. Try rephrasing or send a different photo."
                }
                let fallback = FoodResult(
                    food_name: currentData.food_name,
                    emoji: currentData.emoji,
                    calories: currentData.calories,
                    protein: currentData.protein,
                    carbs: currentData.carbs,
                    fat: currentData.fat,
                    ingredients_breakdown: currentData.ingredients_breakdown,
                    fridge_category: currentData.fridge_category,
                    meal_category: currentData.meal_category,
                    ai_response_text: responseText
                )
                completion(fallback, nil)
            }
        }
    }

    func invalidateFoodImageCache(for image: UIImage?) {
        guard let image, let key = foodImageCacheKey(images: [image]) else {
            return
        }

        foodCacheQueue.async {
            self.foodImageEstimateCache.removeValue(forKey: key)
            self.foodImageEstimateKeys.removeAll { $0 == key }
            self.foodImageItemsCache.removeValue(forKey: key)
            self.foodImageItemsKeys.removeAll { $0 == key }
        }
    }
}

// MARK: - Food Result Stabilization

extension GeminiService {
    func stabilizedFoodResult(_ result: FoodResult) -> FoodResult {
        let paddedBreakdown = padIngredientRows(result.ingredients_breakdown)
        let rowTotals = nutritionTotals(from: paddedBreakdown)

        guard let rowTotals else {
            return roundedFoodResult(FoodResult(
                food_name: result.food_name,
                emoji: result.emoji,
                source_photo_number: result.source_photo_number,
                calories: result.calories,
                protein: result.protein,
                carbs: result.carbs,
                fat: result.fat,
                ingredients_breakdown: paddedBreakdown,
                fridge_category: result.fridge_category,
                meal_category: result.meal_category,
                ai_response_text: result.ai_response_text
            ))
        }

        let breakdownIncomplete = result.calories > 0 && rowTotals.calories < result.calories * 0.55

        let calories: Double
        let protein: Double
        let carbs: Double
        let fat: Double

        if breakdownIncomplete {
            calories = result.calories
            protein = result.protein
            carbs = result.carbs
            fat = result.fat
        } else {
            let calorieDifference = abs(rowTotals.calories - result.calories)
            let proteinDifference = abs(rowTotals.protein - result.protein)
            let carbsDifference = abs(rowTotals.carbs - result.carbs)
            let fatDifference = abs(rowTotals.fat - result.fat)
            calories = calorieDifference > max(50, result.calories * 0.12) ? rowTotals.calories : result.calories
            protein = proteinDifference > max(5, result.protein * 0.15) ? rowTotals.protein : result.protein
            carbs = carbsDifference > max(8, max(result.carbs, 20) * 0.18) ? rowTotals.carbs : result.carbs
            fat = fatDifference > max(4, max(result.fat, 10) * 0.18) ? rowTotals.fat : result.fat
        }

        let rounded = roundedFoodResult(
            FoodResult(
                food_name: result.food_name,
                emoji: result.emoji,
                source_photo_number: result.source_photo_number,
                calories: calories,
                protein: protein,
                carbs: carbs,
                fat: fat,
                ingredients_breakdown: paddedBreakdown,
                fridge_category: result.fridge_category,
                meal_category: result.meal_category,
                ai_response_text: result.ai_response_text
            )
        )

        let correctedText = correctResponseTextNutrition(
            result.ai_response_text,
            original: (result.calories, result.protein, result.carbs, result.fat),
            corrected: (rounded.calories, rounded.protein, rounded.carbs, rounded.fat)
        )

        return FoodResult(
            food_name: rounded.food_name,
            emoji: rounded.emoji,
            source_photo_number: rounded.source_photo_number,
            calories: rounded.calories,
            protein: rounded.protein,
            carbs: rounded.carbs,
            fat: rounded.fat,
            ingredients_breakdown: rounded.ingredients_breakdown,
            fridge_category: rounded.fridge_category,
            meal_category: rounded.meal_category,
            ai_response_text: correctedText
        )
    }

    private func roundedFoodResult(_ result: FoodResult) -> FoodResult {
        FoodResult(
            food_name: result.food_name,
            emoji: result.emoji,
            source_photo_number: result.source_photo_number,
            calories: max(0, (result.calories / 5).rounded() * 5),
            protein: max(0, result.protein.rounded()),
            carbs: max(0, result.carbs.rounded()),
            fat: max(0, result.fat.rounded()),
            ingredients_breakdown: result.ingredients_breakdown,
            fridge_category: result.fridge_category,
            meal_category: result.meal_category,
            ai_response_text: result.ai_response_text
        )
    }

    private func padIngredientRows(_ breakdown: String) -> String {
        breakdown.components(separatedBy: .newlines).map { line in
            let parts = line.components(separatedBy: ";")
            guard parts.count >= 4, parts.count < 6 else { return line }
            var padded = parts
            while padded.count < 6 { padded.append("0") }
            return padded.joined(separator: ";")
        }.joined(separator: "\n")
    }

    private func nutritionTotals(from breakdown: String) -> (calories: Double, protein: Double, carbs: Double, fat: Double)? {
        var calories = 0.0
        var protein = 0.0
        var carbs = 0.0
        var fat = 0.0
        var rowCount = 0

        for line in breakdown.components(separatedBy: .newlines) {
            let parts = line.components(separatedBy: ";")

            guard parts.count >= 4 else {
                continue
            }

            calories += numericValue(from: parts[2])
            protein += numericValue(from: parts[3])
            if parts.count > 4 {
                carbs += numericValue(from: parts[4])
            }
            if parts.count > 5 {
                fat += numericValue(from: parts[5])
            }
            rowCount += 1
        }

        return rowCount > 0 ? (calories, protein, carbs, fat) : nil
    }

    private static let numericAllowedChars = CharacterSet(charactersIn: "0123456789.,-")

    private func numericValue(from string: String) -> Double {
        let cleaned = string
            .unicodeScalars
            .filter { Self.numericAllowedChars.contains($0) }
            .map(String.init)
            .joined()
            .replacingOccurrences(of: ",", with: ".")

        return Double(cleaned) ?? 0
    }

    private func correctResponseTextNutrition(
        _ text: String,
        original: (cal: Double, pro: Double, carbs: Double, fat: Double),
        corrected: (cal: Double, pro: Double, carbs: Double, fat: Double)
    ) -> String {
        guard abs(original.cal - corrected.cal) > 10
                || abs(original.pro - corrected.pro) > 3 else {
            return text
        }

        var result = text

        let replacements: [(Double, Double, String)] = [
            (original.cal, corrected.cal, "kcal"),
            (original.pro, corrected.pro, "g protein"),
            (original.carbs, corrected.carbs, "g carbs"),
            (original.fat, corrected.fat, "g fat"),
        ]

        for (oldVal, newVal, suffix) in replacements where abs(oldVal - newVal) > 1 {
            let oldInts = [String(Int(oldVal.rounded())), String(format: "%.1f", oldVal)]
            for oldStr in oldInts {
                let pattern = oldStr + " " + suffix
                if result.contains(pattern) {
                    result = result.replacingOccurrences(of: pattern, with: "\(Int(newVal.rounded())) \(suffix)")
                }
                let patternNoSpace = oldStr + suffix
                if result.contains(patternNoSpace) {
                    result = result.replacingOccurrences(of: patternNoSpace, with: "\(Int(newVal.rounded()))\(suffix)")
                }
            }
        }

        return result
    }
}
