@testable import CookleLibrary
import Foundation
import Testing

@MainActor
struct RecipeInferenceBoundaryTests {
    @Test(arguments: [
        "1/2 cup lentils", "½ cup lentils", "１／２ cup lentils", ".5 cup lentils",
        "1/2 minced onion", "½ mint sprig"
    ])
    func an_ingredient_fraction_on_the_next_line_does_not_obscure_servings(ingredient: String) {
        let source = "Soup for 2\n\(ingredient)"
        let result = RecipeInferenceOperations.groundedInference(
            RecipeInferenceOperations.fallbackInference(from: source),
            sourceText: source
        )

        #expect(result.servingSize == 2)
    }

    @Test(arguments: ["1/\n2", "1\n/2", "1.\n5"])
    func a_wrapped_fractional_serving_count_is_not_truncated(quantity: String) {
        let result = RecipeInferenceOperations.fallbackInference(from: "Soup for \(quantity)")

        #expect(result.servingSize == .zero)
    }

    @Test(
        arguments: [
            ("5分から10分煮る", nil),
            ("Cocer durante 1 minuto y medio", nil),
            ("５分炒めて、玉ねぎ２分の１個を加える。", 5),
            ("玉ねぎ２分の１個を加えて5分炒める。", 5),
            ("玉ねぎ2分 の 1個を加える。", nil),
            ("2分の1分待つ。", nil),
            ("5分半待つ。", nil)
        ] as [(String, Int?)]
    )
    func whole_minute_duration_reads_only_the_duration_phrase(
        text: String,
        minutes: Int?
    ) {
        let normalized = text.folding(options: .widthInsensitive, locale: nil)

        #expect(CookingDurationText.wholeMinutes(in: normalized) == minutes)
    }

    @Test(arguments: [
        "Tiempo de cocción: 1 minuto y medio",
        "調理時間: 5分から10分"
    ])
    func fallback_import_keeps_unsupported_cooking_time_in_the_note(statement: String) {
        let source = "Soup\n\(statement)\nNotes:\nServe warm."
        let fallback = RecipeInferenceOperations.fallbackInference(from: source)
        let result = RecipeInferenceOperations.groundedInference(fallback, sourceText: source)

        #expect(fallback.cookingTime == .zero)
        #expect(result.cookingTime == .zero)
        #expect(result.note == "Serve warm.\n\n\(statement)")
    }
}
