import Foundation

struct MealPlanningRecipeRequest: Hashable {
    let text: String
    let languageSample: String
    let method: RecipeProcessingMethod

    init(dish: String, conversation: MealPlanningConversation, method: RecipeProcessingMethod) {
        let context = conversation.recipeContext(
            userLabel: String(localized: "You"),
            assistantLabel: String(localized: "Assistant")
        )
        let direction = String(
            localized: """
            Follow my latest changes. Treat the assistant’s suggestions as ideas, not confirmed ingredients.
            """
        )
        let selection = String(localized: "Create only this dish: \(dish)")
        text = [context, direction, selection].joined(separator: "\n\n")
        languageSample = conversation.turns.map(\.question).joined(separator: "\n")
        self.method = method
    }
}
