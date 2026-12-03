import Foundation
import SwiftData

/// Prepares recipe content for the paired Watch.
@preconcurrency
@MainActor
public enum WatchRecipeOperations {
    private static let historyDays: TimeInterval = 30
    private static let secondsPerDay: TimeInterval = 86_400

    /// Builds the Watch catalog from recipes viewed in the preceding 30 days.
    public static func recentRecipeCatalog(
        context: ModelContext,
        generatedAt: Date = .now
    ) throws -> RecentRecipeCatalog {
        let cutoff = generatedAt.addingTimeInterval(-historyDays * secondsPerDay)
        let descriptor = FetchDescriptor<Recipe>(
            predicate: #Predicate { recipe in
                recipe.viewCount > 0
                    && recipe.lastViewedTimestamp >= cutoff
                    && recipe.lastViewedTimestamp <= generatedAt
            },
            sortBy: [.init(\.lastViewedTimestamp, order: .reverse), .init(\.name)]
        )
        let recipes = try context.fetch(descriptor)
        return RecentRecipeCatalog.bounded(
            recipes.lazy.map { recipe in
                recentRecipe(for: recipe, recipeID: RecipeStableIdentifierCodec.stableIdentifier(for: recipe))
            },
            generatedAt: generatedAt
        )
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
