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
        try context.save()
        let library = try MealPlanningLibrary(
            recipes: [main], context: context, question: "Yesterday's dinner?", previousQuestions: "", now: now
        )
        let json = try #require(try library.promptContext())
        let data = try #require(try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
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
        #expect(library.mentionedRecipes(in: "Check the price of [[Soup]].").isEmpty)
    }
}
