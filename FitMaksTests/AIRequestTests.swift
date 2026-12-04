import Foundation
import Testing
import UIKit
@testable import FitMaks

/// Version 1.3: AI calls go through the ShapeForge proxy, food answers follow a strict schema.
struct AIRequestTests {

    private func body(of request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func samplePhoto() -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 1600, height: 1200), format: format).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1600, height: 1200))
        }
    }

    @Test func foodRequestGoesToProxyWithoutGeminiKey() throws {
        let request = try #require(GeminiService.shared.makeGeminiRequest(
            images: [samplePhoto()],
            prompt: "test",
            options: .food(schema: FoodSchema.single)
        ))

        let url = try #require(request.url)
        #expect(url.absoluteString == "https://ai.shapeforge-app.workers.dev/v1/models/food:generateContent")
        #expect(url.query == nil)
        #expect(!url.absoluteString.contains("googleapis"))
        #expect(request.value(forHTTPHeaderField: "X-App-Token")?.isEmpty == false)
        #expect(request.value(forHTTPHeaderField: "X-Device-Id")?.isEmpty == false)
        #expect(request.value(forHTTPHeaderField: "x-goog-api-key") == nil)
    }

    @Test func foodRequestUsesSchemaShortThinkingAndSearch() throws {
        let request = try #require(GeminiService.shared.makeGeminiRequest(
            images: [samplePhoto()],
            prompt: "test",
            options: .food(schema: FoodSchema.single)
        ))
        let json = try body(of: request)
        let config = try #require(json["generationConfig"] as? [String: Any])

        #expect(config["responseMimeType"] as? String == "application/json")
        #expect(config["responseSchema"] is [String: Any])
        #expect((config["thinkingConfig"] as? [String: Any])?["thinkingLevel"] as? String == "low")
        #expect(config["temperature"] == nil)
        let tools = try #require(json["tools"] as? [[String: Any]])
        #expect(tools.first?["google_search"] != nil)
    }

    @Test func foodPhotosAreSentSharperThanBefore() throws {
        let request = try #require(GeminiService.shared.makeGeminiRequest(
            images: [samplePhoto()],
            prompt: "test",
            options: .food(schema: FoodSchema.single)
        ))
        let json = try body(of: request)
        let contents = try #require(json["contents"] as? [[String: Any]])
        let parts = try #require(contents.first?["parts"] as? [[String: Any]])
        let inline = try #require(parts.last?["inline_data"] as? [String: Any])
        let base64 = try #require(inline["data"] as? String)
        let jpeg = try #require(Data(base64Encoded: base64))
        let image = try #require(UIImage(data: jpeg))

        #expect(max(image.size.width, image.size.height) == 1280)
    }

    @Test func generalRequestKeepsItsOldSettings() throws {
        let options = AIRequestOptions(route: .general, temperature: 0.1, topP: 0.3, topK: 1)
        let request = try #require(GeminiService.shared.makeGeminiRequest(images: [], prompt: "test", options: options))
        let json = try body(of: request)
        let config = try #require(json["generationConfig"] as? [String: Any])

        #expect(request.url?.absoluteString.hasSuffix("/v1/models/general:generateContent") == true)
        #expect(config["temperature"] as? Double == 0.1)
        #expect(config["topK"] as? Int == 1)
        #expect(config["responseMimeType"] as? String == "application/json")
        #expect(config["thinkingConfig"] == nil)
        #expect(json["tools"] == nil)
    }

    @Test func answerTextJoinsPartsAndSkipsThoughts() {
        let parts: [[String: Any]] = [
            ["text": "thinking about it", "thought": true],
            ["text": "{\"food_name\": "],
            ["text": "\"Rice\"}"]
        ]
        #expect(GeminiService.answerText(from: parts) == "{\"food_name\": \"Rice\"}")
    }

    @Test func structuredFoodBecomesBreakdownWithMatchingTotals() throws {
        let json = """
        {"food_name": "Salmon Rice Bowl", "emoji": "🍣", "ingredients": [
          {"name": "Salmon; grilled", "grams": 120.4, "kcal": 250, "protein": 25.04, "carbs": 0, "fat": 16.5},
          {"name": "White rice", "grams": 150, "kcal": 195, "protein": 4, "carbs": 42.3, "fat": 0.4},
          {"name": "Olive oil", "grams": 5, "kcal": 44, "protein": 0, "carbs": 0, "fat": 5}
        ], "fridge_category": "proteins", "meal_category": "main_dish", "ai_response_text": "A balanced bowl."}
        """
        let decoded = try JSONDecoder().decode(StructuredFood.self, from: Data(json.utf8))
        let result = decoded.foodResult

        #expect(result.calories == 489)
        #expect(abs(result.protein - 29.04) < 0.001)
        #expect(abs(result.fat - 21.9) < 0.001)
        #expect(result.ingredients_breakdown == "Salmon, grilled;120g;250;25;0;16.5\nWhite rice;150g;195;4;42.3;0.4\nOlive oil;5g;44;0;0;5")

        let stabilized = GeminiService.shared.stabilizedFoodResult(result)
        #expect(stabilized.calories == 490)
        #expect(stabilized.protein == 29)
        #expect(stabilized.carbs == 42)
        #expect(stabilized.fat == 22)
        #expect(stabilized.fridge_category == "proteins")
    }

    @Test func multiItemAnswerKeepsPhotoNumbers() throws {
        let json = """
        {"items": [
          {"food_name": "Greek Yogurt", "emoji": "🥣", "source_photo_number": 2, "ingredients": [
            {"name": "Greek yogurt", "grams": 150, "kcal": "146", "protein": "15", "carbs": 6, "fat": 7}
          ], "fridge_category": "dairy", "meal_category": "breakfast", "ai_response_text": "Nice."}
        ]}
        """
        let decoded = try JSONDecoder().decode(StructuredFoodItems.self, from: Data(json.utf8))
        let item = try #require(decoded.items.first?.foodResult)

        #expect(item.source_photo_number == 2)
        #expect(item.calories == 146)
        #expect(item.protein == 15)
    }

    @Test func schemaCategoriesMatchPromptCategories() {
        let service = GeminiService.shared
        #expect(FoodSchema.fridgeCategories.joined(separator: ", ") == service.fridgeCategoryKeys)
        #expect(FoodSchema.mealCategories.joined(separator: ", ") == service.mealCategoryKeys)
    }

    @Test func photoPromptAsksForThePhoneLanguage() {
        let prompt = GeminiService.shared.singlePhotoPrompt(language: "Russian")
        #expect(prompt.contains("in Russian"))
        #expect(!GeminiService.answerLanguageName.isEmpty)
    }
}
