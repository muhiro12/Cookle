@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct RecentRecipeCatalogTests {
    private static func recipe(
        _ recipeID: String,
        steps: [String] = ["Step"]
    ) -> RecentRecipe {
        .init(
            recipeID: recipeID,
            title: recipeID,
            steps: steps,
            updatedAt: .init(timeIntervalSinceReferenceDate: 1)
        )
    }

    @Test
    func history_moves_reopened_recipes_to_the_front_without_duplicates() {
        var history = RecentRecipeHistory()
        for recipeID in ["a", "b", "c", "a"] {
            history.recordOpened(recipeID)
        }

        #expect(history.recipeIDs == ["a", "c", "b"])

        for index in 0..<20 {
            history.recordOpened("r\(index)")
        }
        #expect(history.recipeIDs.count == RecentRecipeHistory.maximumStoredCount)
    }

    @Test
    func catalog_bounds_count_and_skips_duplicates_and_empty_recipes() {
        let catalog = RecentRecipeCatalog.bounded(
            [
                Self.recipe("a"),
                Self.recipe("a"),
                Self.recipe("empty", steps: []),
                Self.recipe("b"),
                Self.recipe("c"),
                Self.recipe("d"),
                Self.recipe("e"),
                Self.recipe("f")
            ],
            generatedAt: .init(timeIntervalSinceReferenceDate: 2)
        )

        #expect(catalog.recipes.map(\.recipeID) == ["a", "b", "c", "d", "e"])
    }

    @Test
    func oversized_recipe_is_omitted_rather_than_truncated() {
        let hugeStep = String(repeating: "x", count: RecentRecipeCatalog.maximumEncodedByteCount)
        let catalog = RecentRecipeCatalog.bounded(
            [Self.recipe("huge", steps: [hugeStep]), Self.recipe("small")],
            generatedAt: .init(timeIntervalSinceReferenceDate: 2)
        )

        #expect(catalog.recipes.map(\.recipeID) == ["small"])
        #expect((catalog.encodedString()?.utf8.count ?? .max) <= RecentRecipeCatalog.maximumEncodedByteCount)
    }

    @Test
    func malformed_unsupported_and_oversized_payloads_are_rejected() {
        #expect(RecentRecipeCatalog.decoded(from: "nope") == nil)
        #expect(RecentRecipeCatalog.decoded(from: #"{"formatVersion":99,"recipes":[],"generatedAt":0}"#) == nil)
        #expect(RecentRecipeCatalog.decoded(from: String(repeating: " ", count: 30_000)) == nil)

        let empty = RecentRecipeCatalog(recipes: [], generatedAt: .init(timeIntervalSinceReferenceDate: 0))
        #expect(RecentRecipeCatalog.decoded(from: empty.encodedString() ?? "") == empty)
    }

    @Test
    func catalog_reflects_edits_and_drops_deleted_recipes() throws {
        let context = makeTestContext()
        let salt = try IngredientObject.create(context: context, ingredient: "Salt", amount: "1 tsp", order: 2)
        let water = try IngredientObject.create(context: context, ingredient: "Water", amount: "1 cup", order: 1)
        let kept = Recipe.create(
            context: context,
            content: .init(name: "Kept", ingredients: [salt, water], steps: ["Boil"], note: "Rest")
        )
        let deleted = Recipe.create(
            context: context,
            content: .init(name: "Deleted", steps: ["Fry"])
        )
        let stepless = Recipe.create(
            context: context,
            content: .init(name: "Stepless", steps: [])
        )
        try context.save()
        var history = RecentRecipeHistory()
        for recipe in [kept, deleted, stepless] {
            history.recordOpened(WatchRecipeOperations.recentRecipeID(for: recipe))
        }

        context.delete(deleted)
        try context.save()
        let result = try WatchRecipeOperations.recentRecipeCatalog(
            history: history,
            context: context
        )

        #expect(result.catalog.recipes.map(\.title) == ["Kept"])
        #expect(result.catalog.recipes.first?.ingredients == ["Water  1 cup", "Salt  1 tsp"])
        #expect(result.catalog.recipes.first?.note == "Rest")
        #expect(result.history.recipeIDs.count == 2)
    }

    @Test
    func previouslyCachedStepsAndNotesOnlyRecipesAreReadable() throws {
        let old = #"""
            {"formatVersion":1,"generatedAt":0,
            "recipes":[{"recipeID":"b","title":"Empty","steps":[" "],"updatedAt":0},
            {"recipeID":"a","title":"A","steps":[" ","Mix","\n"],"updatedAt":0}]}
        """#
        let legacy = try #require(RecentRecipeCatalog.decoded(from: old)?.recipes.first)
        #expect(legacy.steps == ["Mix"])
        #expect(legacy.ingredients.isEmpty)
        let recipe = RecentRecipe(recipeID: "b", title: "B", steps: [], updatedAt: .now, note: "Chill")
        let catalog = RecentRecipeCatalog.bounded([recipe], generatedAt: .now)
        #expect(RecentRecipeCatalog.decoded(from: try #require(catalog.encodedString()))?.recipes == [recipe])
    }

    @Test
    func blankRowsDoNotCreatePagesAndReadableRowsKeepTheirOrder() {
        let recipe = RecentRecipe(
            recipeID: "a",
            title: "Soup",
            steps: [" ", "Mix", "\n", "Serve"],
            updatedAt: .now,
            ingredients: ["Water", " ", "Salt"],
            note: " \n"
        )
        #expect(recipe.ingredients == ["Water", "Salt"])
        #expect(recipe.steps == ["Mix", "Serve"])
        #expect(recipe.note.isEmpty)
    }

    @Test
    func received_duplicate_identifiers_and_empty_recipes_are_rejected() throws {
        let recipe = RecentRecipe(recipeID: "one", title: "Soup", steps: ["Cook"], updatedAt: .now)
        let duplicate = RecentRecipeCatalog(recipes: [recipe, recipe], generatedAt: .now)
        #expect(RecentRecipeCatalog.decoded(from: try #require(duplicate.encodedString())) == nil)
        let empty = RecentRecipeCatalog(recipes: [.init(recipeID: "two", title: "Soup", steps: [], updatedAt: .now)],
                                        generatedAt: .now)
        #expect(RecentRecipeCatalog.decoded(from: try #require(empty.encodedString())) == nil)
    }
}
