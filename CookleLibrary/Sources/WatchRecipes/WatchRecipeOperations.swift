import Foundation
import SwiftData

/// Prepares recipe content for the paired Watch.
@preconcurrency
@MainActor
public enum WatchRecipeOperations {
    /// Builds the recent recipe catalog from stored identifiers, most recent
    /// first, and returns the identifiers that still resolve to recipes.
    ///
    /// Deleted recipes drop out of the history; recipes without readable content stay in
    /// the history but are omitted from the catalog.
    public static func recentRecipeCatalog(
        history: RecentRecipeHistory,
        context: ModelContext,
        generatedAt: Date = .now
    ) throws -> (catalog: RecentRecipeCatalog, history: RecentRecipeHistory) {
        var candidates = [RecentRecipe]()
        var availableRecipeIDs = Set<String>()
        for recipeID in history.recipeIDs {
            guard let recipe = try RecipeStableIdentifierCodec.recipe(
                from: recipeID,
                context: context
            ) else {
                continue
            }
            availableRecipeIDs.insert(recipeID)
            candidates.append(
                recentRecipe(
                    for: recipe,
                    recipeID: recipeID
                )
            )
        }
        var updatedHistory = history
        updatedHistory.retainOnly(availableRecipeIDs)
        return (
            RecentRecipeCatalog.bounded(
                candidates,
                generatedAt: generatedAt
            ),
            updatedHistory
        )
    }

    /// Returns the stable identifier the companion uses for a recipe.
    public static func recentRecipeID(
        for recipe: Recipe
    ) -> String {
        RecipeStableIdentifierCodec.stableIdentifier(for: recipe)
    }
}

private extension WatchRecipeOperations {
    static func recentRecipe(
        for recipe: Recipe,
        recipeID: String
    ) -> RecentRecipe {
        .init(
            recipeID: recipeID,
            title: recipe.name,
            steps: recipe.steps,
            updatedAt: recipe.modifiedTimestamp,
            ingredients: (recipe.ingredientObjects ?? []).sorted().compactMap { object in
                let values = [object.ingredient?.value ?? "", object.amount].filter { !$0.isEmpty }
                return values.isEmpty ? nil : values.joined(separator: "  ")
            },
            note: recipe.note
        )
    }
}
