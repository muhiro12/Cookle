import CookleLibrary
import Foundation
import SwiftData
import WidgetKit

struct RecipeProvider: AppIntentTimelineProvider {
    private enum RefreshInterval {
        static let timelineRefreshHours = 6
    }

    func placeholder(in _: Context) -> RecipeEntry {
        .init(
            date: .now,
            titleText: String(localized: "Recipe"),
            image: nil,
            deepLinkURL: CookleDeepLinkURLBuilder.preferredRecipeURL()
        )
    }

    func snapshot(for configuration: RecipeConfigurationAppIntent, in context: Context) -> RecipeEntry {
        do {
            let modelContext = try ModelContainerFactory.sharedContext()
            return try makeEntry(
                date: .now,
                context: modelContext,
                family: context.family,
                selection: configuration.selection,
                selectedRecipeID: configuration.recipe?.id
            )
        } catch {
            return makeErrorEntry(date: .now)
        }
    }

    func timeline(for configuration: RecipeConfigurationAppIntent, in context: Context) -> Timeline<RecipeEntry> {
        let now = Date.now
        let entry: RecipeEntry = {
            do {
                let modelContext = try ModelContainerFactory.sharedContext()
                return try makeEntry(
                    date: now,
                    context: modelContext,
                    family: context.family,
                    selection: configuration.selection,
                    selectedRecipeID: configuration.recipe?.id
                )
            } catch {
                return makeErrorEntry(date: now)
            }
        }()

        guard let nextRefreshDate = Calendar.current.date(
            byAdding: .hour,
            value: RefreshInterval.timelineRefreshHours,
            to: now
        ) else {
            return .init(entries: [entry], policy: .atEnd)
        }
        return .init(entries: [entry], policy: .after(nextRefreshDate))
    }
}

private extension RecipeProvider {
    func makeEntry(date: Date,
                   context: ModelContext,
                   family: WidgetFamily,
                   selection: RecipeWidgetSelection,
                   selectedRecipeID: String?) throws -> RecipeEntry {
        if let recipe = try recipe(for: selection, selectedRecipeID: selectedRecipeID, context: context) {
            let image = recipe.primaryPhotoData.flatMap { data in
                RecipeWidgetImageLoader.makeImage(from: data, family: family)
            }
            let deepLinkURL: URL = {
                if let recipeID = RecipeStableIdentifierCodec.encodeIfPossible(
                    recipe.id
                ) {
                    return CookleDeepLinkURLBuilder.preferredRecipeDetailURL(
                        for: recipeID
                    )
                }
                return CookleDeepLinkURLBuilder.preferredRecipeURL()
            }()
            return .init(
                date: date,
                titleText: recipe.name,
                image: image,
                deepLinkURL: deepLinkURL
            )
        }
        return .init(
            date: date,
            titleText: emptyTitle(for: selection, selectedRecipeID: selectedRecipeID),
            image: nil,
            deepLinkURL: CookleDeepLinkURLBuilder.preferredRecipeURL()
        )
    }

    func recipe(
        for selection: RecipeWidgetSelection,
        selectedRecipeID: String?,
        context: ModelContext
    ) throws -> Recipe? {
        switch selection {
        case .selected:
            guard let selectedRecipeID else {
                return nil
            }
            return try RecipeStableIdentifierCodec.recipe(from: selectedRecipeID, context: context)
        case .latest:
            return try RecipeOperations.latestRecipe(context: context)
        case .lastOpened:
            return try RecipeOperations.lastOpenedRecipe(context: context)
        case .random:
            return try RecipeOperations.randomRecipe(context: context)
        }
    }

    func emptyTitle(for selection: RecipeWidgetSelection, selectedRecipeID: String?) -> String {
        switch selection {
        case .selected:
            return selectedRecipeID == nil
                ? String(localized: "Choose a Recipe")
                : String(localized: "Recipe Unavailable")
        case .lastOpened:
            return String(localized: "Not Found")
        case .latest,
             .random:
            return String(localized: "No Recipes")
        }
    }

    func makeErrorEntry(date: Date) -> RecipeEntry {
        .init(
            date: date,
            titleText: String(localized: "Error"),
            image: nil,
            deepLinkURL: CookleDeepLinkURLBuilder.preferredRecipeURL()
        )
    }
}
