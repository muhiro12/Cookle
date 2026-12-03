@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct MealPlanningLibraryTests {
    @Test
    func recent_meal_keeps_its_pairing_and_opens_only_matching_records() throws {
        let context = makeTestContext()
        let main = Recipe.create(context: context, content: .init(name: "Ginger tofu", note: "private recipe note"))
        let side = Recipe.create(context: context, content: .init(name: "Cabbage slaw"))
        let future = Recipe.create(context: context, content: .init(name: "Future soup"))
        let calendar = Calendar.current
        let now = Date.now
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: now))
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: now))
        _ = try DiaryOperations.createWithOutcome(
            context: context,
            input: .init(date: yesterday, dinners: [main, side], note: "private diary note")
        )
        _ = try DiaryOperations.createWithOutcome(context: context, input: .init(date: tomorrow, lunches: [future]))
        _ = RecipeOperations.recordLastOpenedRecipeWithOutcome(main)
        try context.save()
        let library = try MealPlanningLibrary(
            recipes: [main], context: context, question: "Yesterday's dinner?", previousQuestions: "", now: now
        )
        let json = try #require(try library.promptContext())
        let data = try #require(try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        let summaries = try #require(data["savedRecipes"] as? [[String: Any]])
        let summary = try #require(summaries.first)
        #expect(Set(summary.keys) == ["name", "ingredients"])
        #expect(main.viewCount == 1)
        let meals = try #require(data["recentMeals"] as? [[String: Any]])
        #expect(meals.count == 1)
        #expect(meals.first?["daysAgo"] as? Int == 1)
        #expect(meals.first?["meal"] as? String == "dinner")
        #expect(meals.first?["dishes"] as? [String] == ["Ginger tofu", "Cabbage slaw"])
        #expect(!json.contains("private"))
        #expect(!json.contains("Future soup"))
        #expect(library.mentionedRecipes(in: "Try [[Cabbage slaw]] and a new soup.").map(\.id) == [side.id])
        #expect(library.mentionedRecipes(in: "Invented soup").isEmpty)
    }

    @Test
    func a_mixed_menu_keeps_the_saved_main_and_offers_the_suggested_side_for_drafting() throws {
        let context = makeTestContext()
        let main = Recipe.create(context: context, content: .init(name: "Ginger tofu"))
        try context.save()
        let library = try MealPlanningLibrary(recipes: [main], context: context, question: "", previousQuestions: "")
        let reply = "Keep [[Ginger Tofu]] and pair it with [[Sesame cabbage]]."
        var conversation = MealPlanningConversation()
        conversation.append(question: "One new side?", reply: reply, library: library)
        let turn = try #require(conversation.turns.last)
        #expect(turn.savedRecipes.map(\.id) == [main.id])
        #expect(turn.draftSuggestions == ["Sesame cabbage"])
    }

    @Test
    func keeping_a_saved_dish_works_when_later_context_selects_other_recipes() throws {
        let context = makeTestContext()
        let recipes = (0..<10).map { Recipe.create(context: context, content: .init(name: "Dish \($0)")) }
        try context.save()
        var conversation = MealPlanningConversation()
        let first = try MealPlanningLibrary(
            recipes: recipes, context: context, question: "Dish 9", previousQuestions: ""
        )
        conversation.append(question: "Pick a main", reply: "[[Dish 9]]", library: first)
        let next = try MealPlanningLibrary(
            recipes: recipes, context: context, question: "New side?", previousQuestions: ""
        )
        #expect(try next.promptContext()?.contains("Dish 9") == false)
        conversation.append(question: "New side?", reply: "[[Dish 9]] with [[Apple slaw]]", library: next)
        let turn = try #require(conversation.turns.last)
        #expect(turn.savedRecipes.map(\.id) == [recipes[9].id])
        #expect(turn.draftSuggestions == ["Apple slaw"])
    }

    @Test
    func a_mentioned_recipe_outside_the_recent_choices_is_included() throws {
        let context = makeTestContext()
        let recipes = (0..<10).map { index in
            Recipe.create(context: context, content: .init(name: "Dish \(index)"))
        }
        try context.save()
        let library = try MealPlanningLibrary(
            recipes: recipes, context: context, question: "What goes with Dish 9?", previousQuestions: ""
        )
        let json = try #require(try library.promptContext())
        #expect(json.contains("Dish 9"))
        #expect(!json.contains("Dish 8"))
        #expect(library.mentionedRecipes(in: "Dish 9").map(\.id) == [recipes[9].id])
    }

    @Test
    func similar_and_ambiguous_recipe_names_do_not_open_unrelated_records() throws {
        let context = makeTestContext()
        let recipes = ["カレー", "カレーうどん", "Rice", "Soup", "Soup"].map { name in
            Recipe.create(context: context, content: .init(name: name))
        }
        try context.save()
        let library = try MealPlanningLibrary(recipes: recipes, context: context, question: "", previousQuestions: "")
        #expect(library.mentionedRecipes(in: "[[カレーうどん]]もいいね。").map(\.id) == [recipes[1].id])
        #expect(library.mentionedRecipes(in: "今日はカレーうどんかな。").map(\.id) == [recipes[1].id])
        #expect(library.mentionedRecipes(in: "今日は焼きカレーがおすすめ。").isEmpty)
        #expect(library.mentionedRecipes(in: "カレーパンもいいね。").isEmpty)
        #expect(library.mentionedRecipes(in: "カレーもちがおすすめ。").isEmpty)
        #expect(library.mentionedRecipes(in: "【焼きカレー】はどうかな？").isEmpty)
        #expect(library.mentionedRecipes(in: "副菜：焼きカレー").isEmpty)
        #expect(library.mentionedRecipes(in: "カレーの翌日は【焼きカレー】はどうかな？").map(\.id) == [recipes[0].id])
        #expect(library.mentionedRecipes(in: "Check the price of [[Soup]].").isEmpty)
        var conversation = MealPlanningConversation()
        conversation.append(question: "A menu?", reply: "[[Soup]] and [[Apple slaw]]", library: library)
        #expect(conversation.turns.last?.savedRecipes.isEmpty == true)
        #expect(conversation.turns.last?.draftSuggestions == ["Apple slaw"])
    }

    @Test
    func a_particle_inside_an_unmarked_dish_does_not_link_a_shorter_saved_recipe() throws {
        let context = makeTestContext()
        let recipe = Recipe.create(context: context, content: .init(name: "ねぎ"))
        try context.save()
        let library = try MealPlanningLibrary(recipes: [recipe], context: context, question: "", previousQuestions: "")
        #expect(library.mentionedRecipes(in: "ねぎもいいね。").map(\.id) == [recipe.id])
        #expect(library.mentionedRecipes(in: "ねぎとろ丼もいいね。").isEmpty)
    }
}
