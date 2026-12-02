@testable import CookleLibrary
import Testing

@MainActor
struct RecipeInferenceOperationsTests {
    @Test(
        arguments: [
            "2〜3人分",
            "２～３人前",
            "2-3 servings",
            "Serves 2–3",
            "Serves: 2—3 people",
            "Servings: 2–3",
            "人数: 2〜3"
        ]
    )
    func grounding_preserves_ambiguous_serving_ranges(
        servingRange: String
    ) {
        let inference = inference(servingSize: 2)

        let result = RecipeInferenceOperations.groundedInference(
            inference,
            sourceText: "Soup\n\(servingRange)\nIngredients\nOnion"
        )

        #expect(result.servingSize == 0)
        #expect(result.note == servingRange)
    }

    @Test
    func grounding_recovers_the_reported_japanese_serving_range_fixture() {
        // The exact free-form input reported in #126, where the model returned
        // servingSize 2 for a 2〜3 range. The ingredient line also contains a
        // range (1〜2本), which must not be mistaken for a serving count.
        let sourceText = """
        きゅうりのあえ物
        2〜3人分
        材料
        きゅうり 1〜2本
        塩 少々
        手順
        きゅうりを薄切りにする。
        塩をまぶしてあえる。
        """

        let result = RecipeInferenceOperations.groundedInference(
            inference(servingSize: 2),
            sourceText: sourceText
        )

        #expect(result.servingSize == .zero)
        #expect(result.note.contains("2〜3人分"))
    }

    @Test
    func grounding_does_not_duplicate_a_retained_serving_range() {
        let servingRange = "2〜3人分"
        let inference = inference(
            servingSize: 2,
            note: "Keep refrigerated.\n\n\(servingRange)"
        )

        let result = RecipeInferenceOperations.groundedInference(
            inference,
            sourceText: "Soup\n\(servingRange)"
        )

        #expect(result.servingSize == 0)
        #expect(result.note == "Keep refrigerated. \(servingRange)")
    }

    @Test
    func grounding_keeps_an_explicit_single_serving_count() {
        let inference = inference(servingSize: 2)

        let result = RecipeInferenceOperations.groundedInference(
            inference,
            sourceText: "Soup\n2 servings"
        )

        #expect(result.servingSize == 2)
        #expect(result.note.isEmpty)
    }

    @Test(
        arguments: [
            "Cook time: 20-30 minutes",
            "Cooking time 20 to 30 min",
            "調理時間 20〜30分",
            "調理時間：約２０～３０分"
        ]
    )
    func grounding_preserves_ambiguous_cooking_time_ranges(
        cookingTimeRange: String
    ) {
        let result = RecipeInferenceOperations.groundedInference(
            inference(cookingTime: 20),
            sourceText: "Soup\n\(cookingTimeRange)\nIngredients\nOnion"
        )

        #expect(result.cookingTime == .zero)
        #expect(result.note == cookingTimeRange)
    }

    @Test
    func grounding_keeps_a_single_cooking_time_and_ignores_step_ranges() {
        // A range inside a step times that step only; the labeled single
        // cooking time is still the recipe's.
        let result = RecipeInferenceOperations.groundedInference(
            inference(cookingTime: 45),
            sourceText: """
            Soup
            Cook time: 45 minutes
            Steps
            Simmer 10-15 minutes.
            """
        )

        #expect(result.cookingTime == 45)
        #expect(result.note.isEmpty)
    }

    @Test
    func grounding_removes_promoted_step_time_and_recovers_omitted_attribution() {
        let result = RecipeInferenceOperations.groundedInference(
            inference(cookingTime: 8),
            sourceText: "Soup\nSteps:\nSimmer for 8 minutes.\n出典: https://example.com/soup"
        )

        #expect(result.cookingTime == .zero)
        #expect(result.note == "https://example.com/soup")
    }

    @Test(arguments: [
        "**Cooking Time:** 12 minutes",
        "Cook time: 12 minutes. 2 hours of chilling are optional.",
        "Cooking Time (minutes): 12",
        "調理時間（分）: １２",
        "Tiempo de cocción: 12 minutos",
        "Temps de cuisson: 12 minutes"
    ])
    func explicit_cooking_minutes_are_grounded_in_the_source(statement: String) {
        let result = RecipeInferenceOperations.groundedInference(
            inference(cookingTime: 99),
            sourceText: "Soup\n\(statement)\nSteps:\nSimmer for 3 minutes."
        )

        #expect(result.cookingTime == 12)
    }

    @Test(arguments: [
        "Cook time: 1.5 minutes",
        "Tiempo de cocción: entre 5 y 10 minutos",
        "Tiempo de cocción: 1 minuto y medio",
        "調理時間：１．５分",
        "調理時間: 5分から10分",
        "調理時間: 30秒〜1分",
        "Cook time: 1 hr. 30 min",
        "調理時間: 1時間30分",
        "Cook time: 1 hour and 30 minutes",
        "Cook time: 1h30min",
        "Temps de cuisson: 1 heure et 30 minutes",
        "烹饪时间: １小时３０分钟"
    ])
    func unsupported_explicit_times_stay_available_as_notes(statement: String) {
        let fallback = RecipeInferenceOperations.fallbackInference(from: "Soup\n\(statement)")
        #expect(fallback.cookingTime == .zero)
        let result = RecipeInferenceOperations.groundedInference(
            inference(cookingTime: 30),
            sourceText: "Soup\n\(statement)"
        )

        #expect(result.cookingTime == .zero)
        #expect(result.note.contains(statement))
    }

    @Test
    func bold_headings_do_not_create_phantom_ingredients_or_steps() {
        let source = "Soup\n**Ingredients:**\n- Water: 200 ml\n**Steps:**\n1. Stir.\n**Notes:**\nServe warm."
        let result = RecipeInferenceOperations.fallbackInference(from: source)

        #expect(result.ingredients == [.init(ingredient: "Water", amount: "200 ml")])
        #expect(result.steps == ["Stir."])
        #expect(result.note == "Serve warm.")
    }

    @Test
    func sanitizing_moves_ingredient_groups_to_the_note() {
        let result = RecipeInferenceOperations.sanitizedInference(
            inference(
                ingredients: [
                    .init(ingredient: "A 醤油", amount: "大さじ1"),
                    .init(ingredient: "[A] 砂糖", amount: "小さじ1"),
                    .init(ingredient: "【B】マヨネーズ", amount: "大さじ2"),
                    .init(ingredient: "（Ｂ） 七味", amount: "少々")
                ],
                categories: ["A", "[B]", "Dinner"]
            )
        )

        #expect(result.ingredients.map(\.ingredient) == ["醤油", "砂糖", "マヨネーズ", "七味"])
        #expect(result.note == "A: 醤油, 砂糖\nB: マヨネーズ, 七味")
        #expect(result.categories == ["Dinner"])
    }

    @Test
    func sanitizing_moves_preparation_qualifiers_to_the_amount() {
        let result = RecipeInferenceOperations.sanitizedInference(
            inference(
                ingredients: [
                    .init(ingredient: "人参（角切り）", amount: "1/2個"),
                    .init(ingredient: "玉ねぎ (薄切り)", amount: "1個"),
                    .init(ingredient: "ねぎ（小口切り）", amount: "")
                ]
            )
        )

        #expect(result.ingredients == [
            .init(ingredient: "人参", amount: "1/2個（角切り）"),
            .init(ingredient: "玉ねぎ", amount: "1個(薄切り)"),
            .init(ingredient: "ねぎ", amount: "（小口切り）")
        ])
    }
}

private extension RecipeInferenceOperationsTests {
    func inference(
        servingSize: Int = 2,
        cookingTime: Int = 0,
        note: String = "",
        ingredients: [RecipeInferenceIngredient] = [
            .init(ingredient: "Onion", amount: "1")
        ],
        categories: [String] = []
    ) -> RecipeInferenceResult {
        .init(
            name: "Soup",
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: ingredients,
            steps: ["Cook."],
            categories: categories,
            note: note
        )
    }
}
