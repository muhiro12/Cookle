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
    func clearly_labeled_japanese_dishes_remain_selectable_when_the_model_omits_markers() {
        var conversation = MealPlanningConversation()
        conversation.append(
            question: "今日の献立は？",
            reply: """
            **主菜：豆腐の照り焼き**
            副菜は「キャベツの酢和え」です。
            副菜：[[キャベツの酢和え]]
            副菜はどうしますか？
            【提案】例えば、【きゅうりの酢の物】はどうかな？
            """
        )
        #expect(conversation.turns.last?.dishes == ["豆腐の照り焼き", "キャベツの酢和え", "きゅうりの酢の物"])
    }

    @Test
    func echoed_format_examples_do_not_offer_a_recipe_draft() {
        var conversation = MealPlanningConversation()
        conversation.append(question: "Any ideas?", reply: "[[Dish Name]] or [[料理名]]")
        #expect(conversation.turns.last?.dishes.isEmpty == true)
        #expect(conversation.turns.last?.draftSuggestions.isEmpty == true)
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
