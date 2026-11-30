import CookleLibrary
import Testing

struct MealPlanningConversationTests {
    @Test
    func dish_choices_keep_their_order_and_only_include_complete_distinct_names() {
        var conversation = MealPlanningConversation()
        conversation.append(
            question: "A main and a side?",
            reply: "**Menu:** [[Tofu]] and [[Slaw]]. Try [[Tofu]]. [[unfinished"
        )
        #expect(conversation.turns.last?.dishes == ["Tofu", "Slaw"])
        #expect(conversation.turns.last?.displayReply == "Menu: Tofu and Slaw. Try Tofu. [[unfinished")
    }

    @Test
    func recipe_context_preserves_questions_referenced_choices_and_later_corrections() {
        var conversation = MealPlanningConversation()
        conversation.append(question: "Two servings, no dairy.", reply: "[[Stew]] or [[Slaw]]? Do you have soy milk?")
        conversation.append(question: "The second, for three.", reply: "Use cabbage for three.")
        let expected = """
        You: Two servings, no dairy.

        Assistant: Stew or Slaw? Do you have soy milk?

        You: The second, for three.

        Assistant: Use cabbage for three.
        """
        #expect(conversation.recipeContext(userLabel: "You", assistantLabel: "Assistant") == expected)
        #expect(conversation.turns.last?.dishes.isEmpty == true)
    }
}
