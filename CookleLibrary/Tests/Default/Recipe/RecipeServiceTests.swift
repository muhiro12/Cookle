@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
@Suite(.serialized)
struct RecipeServiceTests {
    let context: ModelContext = makeTestContext()

    @Test
    func randomRecipe_returns_any_existing_recipe() throws {
        let pancake = Recipe.create(
            context: context,
            content: .init(
                name: "Pancakes",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
        _ = Recipe.create(
            context: context,
            content: .init(
                name: "Spaghetti",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )

        let result = try RecipeService.randomRecipe(context: context)
        #expect(result != nil)
        #expect(result === pancake || result?.name == "Spaghetti")
    }

    @Test
    func latestRecipe_prefers_recently_updated_recipe_over_newer_created_recipe() throws {
        let firstRecipe = Recipe.create(
            context: context,
            content: .init(
                name: "First",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
        Thread.sleep(forTimeInterval: 0.001)
        let secondRecipe = Recipe.create(
            context: context,
            content: .init(
                name: "Second",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
        firstRecipe.update(
            content: .init(
                name: firstRecipe.name,
                photos: [],
                servingSize: firstRecipe.servingSize,
                cookingTime: firstRecipe.cookingTime,
                ingredients: [],
                steps: firstRecipe.steps,
                categories: [],
                note: firstRecipe.note
            )
        )

        let result = try RecipeService.latestRecipe(context: context)
        #expect(result === firstRecipe)
        #expect(result !== secondRecipe)
    }

    @Test
    func latestRecipe_prefers_newer_created_when_not_updated() throws {
        let firstRecipe = Recipe.create(
            context: context,
            content: .init(
                name: "First",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
        Thread.sleep(forTimeInterval: 0.001)
        let secondRecipe = Recipe.create(
            context: context,
            content: .init(
                name: "Second",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )

        let result = try RecipeService.latestRecipe(context: context)
        #expect(result === secondRecipe)
        #expect(result !== firstRecipe)
    }
}

extension RecipeServiceTests {
    @Test
    func lastOpenedRecipe_follows_views_and_falls_back_after_deletion() throws {
        let soup = Recipe.create(context: context, content: .init(name: "Soup"))
        let toast = Recipe.create(context: context, content: .init(name: "Toast"))
        #expect(try RecipeOperations.lastOpenedRecipe(context: context) == nil)
        soup.recordView(at: .distantPast)
        _ = RecipeOperations.recordLastOpenedRecipeWithOutcome(toast)
        try context.save()
        #expect(try RecipeOperations.lastOpenedRecipe(context: context) === toast)

        context.delete(toast)
        try context.save()
        #expect(try RecipeOperations.lastOpenedRecipe(context: context) === soup)
    }

    @available(iOS 26.0, *)
    @Test
    func fallbackInference_extracts_ingredients_and_steps_from_common_sections() {
        let inference = RecipeService.fallbackInference(
            from: """
            Curry Rice
            Ingredients:
            - Onion
            - Carrot
            Steps:
            1. Chop onion
            2. Simmer curry
            """
        )

        #expect(inference.name == "Curry Rice")
        #expect(inference.ingredients.map(\.ingredient) == ["Onion", "Carrot"])
        #expect(inference.steps == ["Chop onion", "Simmer curry"])
    }
}
