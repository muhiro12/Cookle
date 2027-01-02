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

    @available(iOS 26.0, macOS 26.0, *)
    func draftName(from generatedName: String) throws -> String {
        guard let marked = generatedName.wholeMatch(of: /\[\[([^\[\]\r\n]*)\]\]/) else {
            return generatedName
        }
        let title = marked.1.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            throw RecipeModelInferenceError.retry
        }
        return title
    }
}
