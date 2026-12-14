import CookleLibrary
import Foundation

/// Row identity is presentation-only; recipe validation and persistence remain
/// in RecipeFormOperations, as in the ordinary editor.
struct SharedRecipeDraft {
    struct IngredientRow: Identifiable {
        let id = UUID()
        var ingredient: String
        var amount: String
    }

    struct TextRow: Identifiable {
        let id = UUID()
        var text: String
    }

    var name = ""
    var servingSize = ""
    var cookingTime = ""
    var ingredients: [IngredientRow] = []
    var steps: [TextRow] = []
    var categories: [TextRow] = []
    var note = ""

    var input: RecipeFormInput {
        .init(
            name: name,
            photos: [],
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: ingredients.map { .init(ingredient: $0.ingredient, amount: $0.amount) },
            steps: steps.map(\.text),
            categories: categories.map(\.text),
            note: note
        )
    }

    mutating func apply(_ inference: RecipeInferenceResult) {
        let result = RecipeFormOperations.applyInference(inference, sourceURL: nil, to: input).appliedInput
        name = result.name
        servingSize = result.servingSize
        cookingTime = result.cookingTime
        ingredients = result.ingredients.map { .init(ingredient: $0.ingredient, amount: $0.amount) }
        steps = result.steps.map { .init(text: $0) }
        categories = result.categories.map { .init(text: $0) }
        note = result.note
    }
}
